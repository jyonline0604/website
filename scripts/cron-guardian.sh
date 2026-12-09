#!/bin/bash
# ============================================================
# cron-guardian.sh — OpenClaw Cron 自動守護（自癒機制）
# 建立日期：2026-08-08
# 功能：
#   1. 檢查 7 個關鍵 OpenClaw cron jobs 是否存在且 enabled
#   2. 檢查 system crontab 關鍵任務是否存在
#   3. 發現缺失 → 自動 re-register（不需人類介入）
#   4. 寫日誌；有修復動作時才通知
# 執行方式：由 system crontab 每日 09:30 / 21:30 執行
# ============================================================

# 2026-10-01: gateway 已改用 nvm node24 安裝；舊 ~/.npm-global CLI（schema15）讀唔到 schema17 數據庫，唔可以排先
# 2026-10-31: 唔好硬編碼 nvm node 路徑（升級後舊 install 會殘留，令版本檢查報錯版本）
# 動態搵「有 openclaw 安裝」嘅最新 node 目錄
_OC_NODE_BIN=""
for _d in $(ls -d /home/openclaw/.nvm/versions/node/v*/ 2>/dev/null | sort -V -r); do
  if [ -x "${_d}bin/openclaw" ]; then _OC_NODE_BIN="${_d}bin"; break; fi
done
export PATH="${_OC_NODE_BIN:-/home/openclaw/.nvm/versions/node/v24.22.2/bin}:/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin"
export LC_ALL=C.UTF-8

WORKSPACE="/home/openclaw/.openclaw/workspace"
LOG="$WORKSPACE/logs/cron-guardian.log"
TELEGRAM_TO="5344443732"
# 2026-11-12 修正：每條 fallback 必須綁同 provider 配對嘅 account（@openrouter:default），
# 否則 fallback 切去 openrouter 會觸發「Automation candidate is incompatible with its recorded
# inference account and route」hard-fail（2026-11-12 08:15 早上簡報就係咁死咗，errs=1、delivery=unknown）。
# 教訓：fallback 值一定要帶 @profile 綁定，唔可以淨係寫 provider/model。
# 2026-11-11 修正：原本呢度寫 --fallbacks \"minimax/MiniMax-M3.1-Flash@minimax:cn\"（自我指向 = 等於冇 fallback），
# 令 12:55 中午簡報喺 429 限流時重試 9 次後放棄、靜靜冇送達。
# 而家改用 agents.defaults.model.fallbacks 同一條鏈（全部 openrouter free、Auth: yes、喺 modelPolicy allow 清單入面）。
FALLBACKS="openrouter/nvidia/nemotron-3-ultra-550b-a55b:free@openrouter:default,openrouter/recursive/flint-v1.0:free@openrouter:default"
# 2026-11-17 修正：agentTurn job 一定要有 send + message 喺 toolsAllow。
# 原因：每次 turn 嘅 runtime context 都會注入「Message tool: `send`: `target` + `message`」，
# 模型會跟住呼叫 send 工具；如果 toolsAllow 冇 send，就會出現「⚠️ Send blocked」→
# 整個 agent run 判定失敗（2026-11-17 12:55 中午簡報就係咁：errs=1、delivery=not-delivered、
# 12:55 完全冇送出）。cron add 唔帶 --tools 會得返 n=1 嘅預設清單，所以每個 agentTurn 分支都要顯式帶 --tools。
TOOLS="read,edit,write,exec,process,cron,image_generate,music_generate,video_generate,get_goal,create_goal,update_goal,skill_workshop,update_plan,sessions_list,sessions_history,sessions_send,sessions_spawn,sessions_yield,subagents,session_status,web_search,web_fetch,view_image,memory_search,memory_get,send,message"

mkdir -p "$WORKSPACE/logs"

log() { echo "[$(date '+%F %T')] $*" >> "$LOG"; }

send_telegram() {
    # 用 openclaw CLI 發送通知（透過 gateway session）
    local msg="$1"
    openclaw cron list >/dev/null 2>&1  # 確保 gateway 可用
    # 透過 send-briefing 的機制唔適合，直接寫 log + 由簡報報告
    # 有需要時可以用 telegram bot（如果 scripts 有現成工具）
    log "NOTIFY: $msg"
}

log "=== cron-guardian 開始 ==="

# ------------------------------------------------------------
# Part 1: 檢查 OpenClaw cron jobs
# ------------------------------------------------------------
CURRENT_JOBS=$(openclaw cron list --json 2>/dev/null)
if [ -z "$CURRENT_JOBS" ]; then
    log "ERROR: openclaw cron list 失敗（gateway 唔通？）"
    # 2026-12-05 新增：閘道 service 停咗 → 守衛自己拉起（自癒層數 1）。
    # 背景：11-28 16:23 → 12-05 15:34 期間 openclaw-gateway 嘅 systemd user unit 完全冇起過
    #（unit 有 RestartPreventExitStatus=78 → 閘道一旦以 exit 78 離開，systemd 唔會重啟佢），
    # 結果 7 日內所有 agent cron job 全部停擺、零 Telegram 交付、零記憶日誌。
    # system crontab 本身一直行得到（本次空窗就係靠 guardian 09:30 發現 job 缺失），
    # 所以補返呢層：service 唔 active 就 systemctl --user restart，再重試一次。
    export XDG_RUNTIME_DIR="/run/user/$(id -u)"
    export DBUS_SESSION_BUS_ADDRESS="unix:path=$XDG_RUNTIME_DIR/bus"
    if command -v systemctl >/dev/null 2>&1 && ! systemctl --user is-active --quiet openclaw-gateway 2>/dev/null; then
        log "⚠️ 閘道 service 唔喺 active → 嘗試 systemctl --user restart openclaw-gateway"
        systemctl --user restart openclaw-gateway >/dev/null 2>&1 || log "❌ 閘道 restart 失敗"
        for _i in 1 2 3 4 5 6 7 8 9 10; do
            sleep 6
            systemctl --user is-active --quiet openclaw-gateway 2>/dev/null && break
        done
        if systemctl --user is-active --quiet openclaw-gateway 2>/dev/null; then
            log "✅ 閘道已重新拉起，等 25 秒後重試 cron list"
            sleep 25
            CURRENT_JOBS=$(openclaw cron list --json 2>/dev/null)
        fi
    fi
    if [ -z "$CURRENT_JOBS" ]; then
        log "ERROR: 閘道重試後仍然連唔到，無法修復 cron job（閘道本身可能有問題，需人手介入）"
        # 2026-12-05 新增：診斷 state DB 完整性（11-28→12-05 嘅 7 日停擺就係 DB 損壞造成）。
        # 只讀檢查，唔會動 DB；只係令 log 講清楚下一步點做。
        _DB="/home/openclaw/.openclaw/state/openclaw.sqlite"
        if [ -f "$_DB" ]; then
            _IC=$(python3 -c "
import sqlite3
try:
    con=sqlite3.connect('file:$_DB?mode=ro', uri=True)
    print(con.execute('PRAGMA integrity_check').fetchone()[0])
except Exception as e:
    print('ERR:'+str(e)[:80])
" 2>/dev/null)
            case "$_IC" in
                ok) log "ℹ️ state DB integrity_check = ok（唔係 DB 問題，係閘道本身起唔到，需人手睇 journald）" ;;
                *) log "❌ state DB 損壞（integrity_check=$_IC）→ 閘道每次起都會 exit 78；需要人手隔離重建：mv $_DB $_DB.corrupt-\$(date +%Y%m%d-%H%M%S) 後再 systemctl --user restart openclaw-gateway" ;;
            esac
        fi
        exit 1
    fi
    log "✅ 閘道恢復，成功取得 cron job 清單，繼續巡檢"
fi

# 檢查函數：job 名稱存在 + enabled
check_job() {
    local name="$1"
    echo "$CURRENT_JOBS" | python3 -c "
import json,sys
data=json.load(sys.stdin)
jobs=data if isinstance(data,list) else data.get('jobs',[])
name='$name'
for j in jobs:
    if j.get('name')==name and j.get('enabled'):
        print('OK'); sys.exit(0)
print('MISSING')
" 2>/dev/null
}

# 需要重建時用嘅 add 指令（與現有 job 設定一致）
# 注意：payload message 用 $(cat <<'EOF' ... EOF) 方式傳遞

rebuild_job() {
    local name="$1"
    log "修復: $name 缺失，自動重建..."
    case "$name" in
        "早上簡報 08:15")
            openclaw cron add --name "早上簡報 08:15" --cron "15 8 * * *" --tz "Asia/Hong_Kong" \
                --description "model: openrouter free primary + 3 層同 provider fallback（2026-12-06 改用 scripts/briefing_collect.sh，禁止貼 raw JSON；移除 apply_patch）" \
                --agent main --session isolated --announce --channel telegram --to "$TELEGRAM_TO" \
                --fallbacks "$FALLBACKS" \ \
                --model "openrouter/nvidia/nemotron-3-nano-omni-30b-a3b-reasoning:free@openrouter:default" \
                --timeout-seconds 3600 \
                --tools "$TOOLS" \
                --message "$(cat <<'EOF'
【早上簡報 08:15】

📰 天氣/交通 digest（必須包含）：先用 1 次 exec 執行
`python3 /home/openclaw/.openclaw/workspace/scripts/generate-briefing-full-v5.py`
（約 6 秒，stdout 就係完整「📰 香港簡報」digest），將輸出原樣貼喺報告**最前面**
（【天氣】【天氣警告】【預報】【展望】【特別交通消息】【港鐵列車到站】【娛樂】【科技】【財經】）。
若加埋下面內容會超過 3600 字，digest 只保留【天氣】【天氣警告】【預報】【特別交通消息】【港鐵列車到站】五段。

📋 執行步驟（**只做 1-2 次 exec**，所有外部指令加 `timeout 20` 保護）：
1. 一次 exec 執行 `bash scripts/briefing_collect.sh` → stdout 係**已解析好嘅可讀摘要**
   （網站 HTTP／磁碟／記憶體／uptime／cron 一行一 job 摘要／system cron 行數／
   Dropbox V5/V6/V8 最後批次／三倉 git／線上 vs 本地章節數）。約 8 秒，輸出 < 3KB。
2. 從上面輸出整理成報告 —— **只准寫可讀文字，唔准貼任何 raw 輸出**（見下面禁令）。
3. 如需額外細節，最多再讀 1-2 個檔案。
4. 檢查 Dropbox state：.dropbox-sync/volume5_state.json、volume6_state.json、volume8_state.json vs assets/chapters-data.json 章節數。分歧 → 自動修復並 git commit。
5. 有 consecutiveErrors>0 → 報告根因；可用 openclaw cron edit 調整（timeout-seconds 或精簡 message）。
6. git 未推送 commit → 自動 git push。

按以下順序執行並報告：

1. 網站狀態：檢查 https://kofhk.com 是否正常回傳 200
2. 系統健康：磁碟用量、記憶體、運行時間
3. Dropbox 同步狀態：Volume 5/6/8 最後執行結果（Volume 4 已於 2026-10-02 退役、Volume 7 已於 2026-12-09 完成，**唔准**執行任何 V4／V7 腳本；state 分歧只處理 V5/V6/V8）
4. 今日 cron 排程一覽
5. 已知問題追蹤

⚠️ 自動修復：檢測到 state 分歧、cron 異常、缺失檔案等問題時，直接修復，不需等人類指示。
- 若其他 cron 顯示 error，只須在報告中列出，**絕不可因此令本簡報標記為失敗**
- 本簡報無論如何都必須完整輸出報告並完成送達

📊 報告末尾強制輸出評估：
[LOOP_STATUS: OK|WARN|FAIL]
[LOOP_DAILY: 簡報✅/⚠️, 網站✅/⚠️, Dropbox✅/⚠️, 系統✅/⚠️]
- OK = 全部正常
- WARN = 有非嚴重問題（例如其他 cron 有 error，但本簡報仍正常送達）
- FAIL = 僅當網站掛掉、磁碟快滿等嚴重問題

🚫 **絕對唔可以貼 raw 輸出落報告（2026-12-06 修正）**
2026-12-06 17:55 傍晚簡報出咗事：agent 跑完 `openclaw cron list --json` 之後冇解析，
就直接將 **39KB / 771 行 raw JSON** 原文貼咗入報告 → 用戶 Telegram 收到一屏 JSON。
**規則**：報告只准包含你自己整理嘅可讀文字。
- ❌ 唔准貼 `openclaw cron list --json` / `crontab -l` / 任何指令嘅原始輸出
- ❌ 報告入面唔准出現 `{`、`"jobs"`、`"id"`、任何 JSON 片段
- ✅ cron 狀態只可以寫成一行一句，例如「中午簡報 12:55 — 55 12 * * * — errs=1 ⚠️」
**正確做法**：用 `scripts/briefing_collect.sh`（已內建解析），輸出 < 3KB、全部係可讀摘要。

⚠️ 檢查 cron 狀態必須用 exec 執行 `openclaw cron list --json` 或 `crontab -l`，**絕對唔好用 cron tool**（isolated session 有 scoping，會誤判其他 jobs 消失）。
⚠️ 以下係 system cron（crontab -l），唔會出現喺 OpenClaw cron list：記憶備份 08:00/20:00、Volume 5/6 Dropbox 11:00、Volume 8 12:00（V7 已完成、V4 已退役）、財經 10:00/16:00、AQHI 10:00/16:00、新聞備份 10:10/16:10、cron-guardian 09:30/21:30、Dropbox token 續期每 3 小時、OpenClaw 版本檢查 11:00、自動記憶 23:00 —— 見到佢哋喺 crontab 就係正常，**唔係消失**！
- 2026-11-01 起 system cron 簡報（send-briefing.sh）已退役，天氣 digest 併入早上/傍晚簡報；**唔好再報告「雙軌簡報」問題**

⚠️ 執行方式（2026-11-11 修正）：code mode 入面只有直接注入嘅全域，exec 要寫 exec({command: ...}) 或用 shell 腳本；**唔好寫 tools.exec(...)**（會 ReferenceError，令成個 run 白撞到 LLM idle timeout）。
⚠️ 收集資料嗰條 exec **唔好用嵌套引號**（`python3 -c '...'` 內含雙引號會 syntax error）：改用 heredoc `python3 - <<'PY' ... PY`，或直接行 `bash scripts/briefing_collect.sh`。

🚫 **交付禁令（2026-11-26 修正）**：最終回覆**唔准**係 `NO_REPLY`／`HEARTBEAT_OK`／空白／只有狀態字串。
runtime 會把呢啲當成「silent」直接 suppress 派送：cron 顯示 status=ok、errs=0，但用戶完全收唔到簡報。
即使全部項目正常、冇需要用戶動作，都**必須**輸出完整報告正文（最少一行 `[LOOP_STATUS: OK|WARN|FAIL]` + 摘要）。
heartbeat 嘅 `HEARTBEAT_OK` 慣例**唔適用**喺簡報 job —— 簡報就係要交貨。
EOF
)" 2>>"$LOG" && log "✅ 早上簡報已重建" || log "❌ 早上簡報重建失敗"
            ;;
        "中午簡報 12:55")
            openclaw cron add --name "中午簡報 12:55" --cron "55 12 * * *" --tz "Asia/Hong_Kong" \
                --description "model: openrouter free primary + 3 層同 provider fallback（2026-12-06 改用 scripts/briefing_collect.sh，禁止貼 raw JSON；移除 apply_patch）" \
                --agent main --session isolated --announce --channel telegram --to "$TELEGRAM_TO" \
                --fallbacks "$FALLBACKS" \ \
                --model "openrouter/nvidia/nemotron-3-nano-omni-30b-a3b-reasoning:free@openrouter:default" \
                --timeout-seconds 3600 \
                --tools "$TOOLS" \
                --message "$(cat <<'EOF'
【中午簡報 12:55】

📰 天氣/交通 digest（必須包含）：先用 1 次 exec 執行
`python3 /home/openclaw/.openclaw/workspace/scripts/generate-briefing-full-v5.py`
（約 6 秒，stdout 就係完整「📰 香港簡報」digest），將輸出原樣貼喺報告**最前面**
（【天氣】【天氣警告】【預報】【展望】【特別交通消息】【港鐵列車到站】【娛樂】【科技】【財經】）。
若加埋下面內容會超過 3600 字，digest 只保留【天氣】【天氣警告】【預報】【特別交通消息】【港鐵列車到站】五段。

📋 執行步驟（**只做 1-2 次 exec**，所有外部指令加 `timeout 20` 保護）：
1. 一次 exec 執行 `bash scripts/briefing_collect.sh` → stdout 係**已解析好嘅可讀摘要**
   （網站 HTTP／磁碟／記憶體／uptime／cron 一行一 job 摘要／system cron 行數／
   Dropbox V5/V6/V8 最後批次／三倉 git／線上 vs 本地章節數）。約 8 秒，輸出 < 3KB。
2. 從上面輸出整理成報告 —— **只准寫可讀文字，唔准貼任何 raw 輸出**（見下面禁令）。
3. 如需額外細節，最多再讀 1-2 個檔案。
4. 檢查 Dropbox state：.dropbox-sync/volume5_state.json、volume6_state.json、volume8_state.json vs assets/chapters-data.json 章節數。分歧 → 自動修復並 git commit。
5. 有 consecutiveErrors>0 → 報告根因；可用 openclaw cron edit 調整（timeout-seconds 或精簡 message）。
6. git 未推送 commit → 自動 git push。

報告內容：
1. 網站狀態（HTTP）
2. 系統健康（磁碟／記憶體／uptime）
3. 今日 OpenClaw cron 排程一覽（**一行一句，唔准貼 JSON**）
4. Dropbox V5/V6/8 最後批次（V4 已退役、V7 已完成，唔准執行）
5. 三倉 git 狀態
6. 已知問題

📊 報告末尾強制輸出評估：
[LOOP_STATUS: OK|WARN|FAIL]
[LOOP_DAILY: 簡報✅/⚠️, 網站✅/⚠️, Dropbox✅/⚠️, 系統✅/⚠️]
- OK = 全部正常
- WARN = 有非嚴重問題（例如其他 cron 有 error，但本簡報仍正常送達）
- FAIL = 僅當網站掛掉、磁碟快滿等嚴重問題

🚫 **絕對唔可以貼 raw 輸出落報告（2026-12-06 修正）**
2026-12-06 17:55 傍晚簡報出咗事：agent 跑完 `openclaw cron list --json` 之後冇解析，
就直接將 **39KB / 771 行 raw JSON** 原文貼咗入報告 → 用戶 Telegram 收到一屏 JSON。
**規則**：報告只准包含你自己整理嘅可讀文字。
- ❌ 唔准貼 `openclaw cron list --json` / `crontab -l` / 任何指令嘅原始輸出
- ❌ 報告入面唔准出現 `{`、`"jobs"`、`"id"`、任何 JSON 片段
- ✅ cron 狀態只可以寫成一行一句，例如「中午簡報 12:55 — 55 12 * * * — errs=1 ⚠️」
**正確做法**：用 `scripts/briefing_collect.sh`（已內建解析），輸出 < 3KB、全部係可讀摘要。

⚠️ 檢查 cron 狀態必須用 exec 執行 `openclaw cron list --json` 或 `crontab -l`，**絕對唔好用 cron tool**（isolated session 有 scoping，會誤判其他 jobs 消失）。
⚠️ 以下係 system cron（crontab -l），唔會出現喺 OpenClaw cron list：記憶備份 08:00/20:00、Volume 5/6 Dropbox 11:00、Volume 8 12:00（V7 已完成、V4 已退役）、財經 10:00/16:00、AQHI 10:00/16:00、新聞備份 10:10/16:10、cron-guardian 09:30/21:30、Dropbox token 續期每 3 小時、OpenClaw 版本檢查 11:00、自動記憶 23:00 —— 見到佢哋喺 crontab 就係正常，**唔係消失**！
- 2026-11-01 起 system cron 簡報（send-briefing.sh）已退役，天氣 digest 併入早上/傍晚簡報；**唔好再報告「雙軌簡報」問題**

⚠️ 執行方式（2026-11-11 修正）：code mode 入面只有直接注入嘅全域，exec 要寫 exec({command: ...}) 或用 shell 腳本；**唔好寫 tools.exec(...)**（會 ReferenceError，令成個 run 白撞到 LLM idle timeout）。
⚠️ 收集資料嗰條 exec **唔好用嵌套引號**（`python3 -c '...'` 內含雙引號會 syntax error）：改用 heredoc `python3 - <<'PY' ... PY`，或直接行 `bash scripts/briefing_collect.sh`。

🚫 **交付禁令（2026-11-26 修正）**：最終回覆**唔准**係 `NO_REPLY`／`HEARTBEAT_OK`／空白／只有狀態字串。
runtime 會把呢啲當成「silent」直接 suppress 派送：cron 顯示 status=ok、errs=0，但用戶完全收唔到簡報。
即使全部項目正常、冇需要用戶動作，都**必須**輸出完整報告正文（最少一行 `[LOOP_STATUS: OK|WARN|FAIL]` + 摘要）。
heartbeat 嘅 `HEARTBEAT_OK` 慣例**唔適用**喺簡報 job —— 簡報就係要交貨。
EOF
)" 2>>"$LOG" && log "✅ 中午簡報已重建" || log "❌ 中午簡報重建失敗"
            ;;
        "傍晚簡報 17:55 — 日結")
            openclaw cron add --name "傍晚簡報 17:55 — 日結" --cron "55 17 * * *" --tz "Asia/Hong_Kong" \
                --description "model: openrouter free primary + 3 層同 provider fallback（2026-12-06 改用 scripts/briefing_collect.sh，禁止貼 raw JSON；移除 apply_patch）" \
                --agent main --session isolated --announce --channel telegram --to "$TELEGRAM_TO" \
                --fallbacks "$FALLBACKS" \ \
                --model "openrouter/nvidia/nemotron-3-nano-omni-30b-a3b-reasoning:free@openrouter:default" \
                --timeout-seconds 3600 \
                --tools "$TOOLS" \
                --message "$(cat <<'EOF'
【傍晚簡報 17:55 — 日結】

📰 天氣/交通 digest（必須包含）：先用 1 次 exec 執行
`python3 /home/openclaw/.openclaw/workspace/scripts/generate-briefing-full-v5.py`
（約 6 秒，stdout 就係完整「📰 香港簡報」digest），將輸出原樣貼喺報告**最前面**
（【天氣】【天氣警告】【預報】【展望】【特別交通消息】【港鐵列車到站】【娛樂】【科技】【財經】）。
若加埋下面內容會超過 3600 字，digest 只保留【天氣】【天氣警告】【預報】【特別交通消息】【港鐵列車到站】五段。

📋 執行步驟（**只做 1-2 次 exec**，所有外部指令加 `timeout 20` 保護）：
1. 一次 exec 執行 `bash scripts/briefing_collect.sh` → stdout 係**已解析好嘅可讀摘要**
   （網站 HTTP／磁碟／記憶體／uptime／cron 一行一 job 摘要／system cron 行數／
   Dropbox V5/V6/V8 最後批次／三倉 git／線上 vs 本地章節數）。約 8 秒，輸出 < 3KB。
2. 從上面輸出整理成報告 —— **只准寫可讀文字，唔准貼任何 raw 輸出**（見下面禁令）。
3. 如需額外細節，最多再讀 1-2 個檔案。
4. 檢查 Dropbox state：.dropbox-sync/volume5_state.json、volume6_state.json、volume8_state.json vs assets/chapters-data.json 章節數。分歧 → 自動修復並 git commit。
5. 有 consecutiveErrors>0 → 報告根因；可用 openclaw cron edit 調整（timeout-seconds 或精簡 message）。
6. git 未推送 commit → 自動 git push。

報告內容（**日結**，重點係今日做咗咩、仲有咩問題）：
1. 今日總結：今日完成嘅更新（章節／新聞／市場數據／CI 狀態）
2. 網站狀態（HTTP）
3. 系統健康（磁碟／記憶體／uptime）
4. Dropbox V5/V6/8 今日批次
5. 三倉 git 狀態
6. 今日已知問題 + 明日待辦

📊 報告末尾強制輸出評估：
[LOOP_STATUS: OK|WARN|FAIL]
[LOOP_DAILY: 簡報✅/⚠️, 網站✅/⚠️, Dropbox✅/⚠️, 系統✅/⚠️]
- OK = 全部正常
- WARN = 有非嚴重問題（例如其他 cron 有 error，但本簡報仍正常送達）
- FAIL = 僅當網站掛掉、磁碟快滿等嚴重問題

🚫 **絕對唔可以貼 raw 輸出落報告（2026-12-06 修正）**
2026-12-06 17:55 傍晚簡報出咗事：agent 跑完 `openclaw cron list --json` 之後冇解析，
就直接將 **39KB / 771 行 raw JSON** 原文貼咗入報告 → 用戶 Telegram 收到一屏 JSON。
**規則**：報告只准包含你自己整理嘅可讀文字。
- ❌ 唔准貼 `openclaw cron list --json` / `crontab -l` / 任何指令嘅原始輸出
- ❌ 報告入面唔准出現 `{`、`"jobs"`、`"id"`、任何 JSON 片段
- ✅ cron 狀態只可以寫成一行一句，例如「中午簡報 12:55 — 55 12 * * * — errs=1 ⚠️」
**正確做法**：用 `scripts/briefing_collect.sh`（已內建解析），輸出 < 3KB、全部係可讀摘要。

⚠️ 檢查 cron 狀態必須用 exec 執行 `openclaw cron list --json` 或 `crontab -l`，**絕對唔好用 cron tool**（isolated session 有 scoping，會誤判其他 jobs 消失）。
⚠️ 以下係 system cron（crontab -l），唔會出現喺 OpenClaw cron list：記憶備份 08:00/20:00、Volume 5/6 Dropbox 11:00、Volume 8 12:00（V7 已完成、V4 已退役）、財經 10:00/16:00、AQHI 10:00/16:00、新聞備份 10:10/16:10、cron-guardian 09:30/21:30、Dropbox token 續期每 3 小時、OpenClaw 版本檢查 11:00、自動記憶 23:00 —— 見到佢哋喺 crontab 就係正常，**唔係消失**！
- 2026-11-01 起 system cron 簡報（send-briefing.sh）已退役，天氣 digest 併入早上/傍晚簡報；**唔好再報告「雙軌簡報」問題**

⚠️ 執行方式（2026-11-11 修正）：code mode 入面只有直接注入嘅全域，exec 要寫 exec({command: ...}) 或用 shell 腳本；**唔好寫 tools.exec(...)**（會 ReferenceError，令成個 run 白撞到 LLM idle timeout）。
⚠️ 收集資料嗰條 exec **唔好用嵌套引號**（`python3 -c '...'` 內含雙引號會 syntax error）：改用 heredoc `python3 - <<'PY' ... PY`，或直接行 `bash scripts/briefing_collect.sh`。

🚫 **交付禁令（2026-11-26 修正）**：最終回覆**唔准**係 `NO_REPLY`／`HEARTBEAT_OK`／空白／只有狀態字串。
runtime 會把呢啲當成「silent」直接 suppress 派送：cron 顯示 status=ok、errs=0，但用戶完全收唔到簡報。
即使全部項目正常、冇需要用戶動作，都**必須**輸出完整報告正文（最少一行 `[LOOP_STATUS: OK|WARN|FAIL]` + 摘要）。
heartbeat 嘅 `HEARTBEAT_OK` 慣例**唔適用**喺簡報 job —— 簡報就係要交貨。
EOF
)" 2>>"$LOG" && log "✅ 傍晚簡報已重建" || log "❌ 傍晚簡報重建失敗"
            ;;
        "每日健康報告 22:00")
            # 2026-11-14 修正：呢個 job 改成 **command payload**（報告完全唔經模型）。
            # 背景：22:00 舊設計係「exec 跑腳本 → 模型整理成健康報告 → 交付」，
            # 弱模型（openrouter nemotron）會捏造數字（寫 MEMORY.md 1234 行／章節 56／
            # cron 錯誤 0 個／[LOOP_STATUS: OK]，實際 513 行／1878 章／errs 2／FAIL）→ 假綠。
            # 改成 agentTurn + --deliver 都唔夠：交付仍然要模型逐字貼 stdout，
            # 2026-11-13 23:43 同 23:52 兩次都係模型 timeout → 完全冇交付。
            # 而家直接用 command payload：腳本 stdout 就係交付內容，冇模型就冇捏造、冇 timeout。
            openclaw cron add --name "每日健康報告 22:00" --cron "0 22 * * *" --tz "Asia/Hong_Kong" \
                --description "command payload：腳本 stdout 直接交付，完全唔經模型（2026-11-14 修正：舊 agentTurn 設計會捏造數字 + 交付 timeout；舊 description 錯寫 minimax primary）" \
                --agent main --session isolated --announce --channel telegram --to "$TELEGRAM_TO" \
                --command "bash $WORKSPACE/scripts/health_report.sh --deliver" \
                --timeout-seconds 3600 \
                2>>"$LOG" && log "✅ 健康報告已重建" || log "❌ 健康報告重建失敗"
            ;;
        "每日 Audio Sync 10:00")
            openclaw cron add --name "每日 Audio Sync 10:00" --cron "0 10 * * *" --tz "Asia/Hong_Kong" \
                --description "model: openrouter free primary + 3 層同 provider fallback（2026-11-13 provider 單一化；timeout 1800s）" \
                --agent main --session isolated --announce --channel telegram --to "$TELEGRAM_TO" \
                --fallbacks "$FALLBACKS" \
                --model "openrouter/nvidia/nemotron-3-nano-omni-30b-a3b-reasoning:free@openrouter:default" \
                --timeout-seconds 1800 \
                --tools "$TOOLS" \
                --message "Run daily audio sync: exec \`cd /home/openclaw/.openclaw/workspace && python3 scripts/audio_sync_pipeline.py\` and report results. ⚠️ 執行方式：code mode 內用 exec({command: ...}) 或 shell 腳本，**唔好寫 tools.exec(...)**（會 ReferenceError）。" \
                2>>"$LOG" && log "✅ Audio Sync 已重建" || log "❌ Audio Sync 重建失敗"
            ;;
        "OpenClaw Version Check")
            openclaw cron add --name "OpenClaw Version Check" --cron "0 11 * * *" \
                --description "model: openrouter free primary（nemotron-3-nano-omni-30b-a3b-reasoning:free@openrouter:default）+ 3 層同 provider fallback（2026-11-13 provider 單一化：fallback 必須同 primary 同一 provider+profile，否則 runtime 拒收）" \
                --agent main --session isolated --announce --channel telegram --to "$TELEGRAM_TO" \
                --fallbacks "$FALLBACKS" \ \
                --model "openrouter/nvidia/nemotron-3-nano-omni-30b-a3b-reasoning:free@openrouter:default" \
                --timeout-seconds 600 \
                --tools "$TOOLS" \
                --message "請執行 /home/openclaw/.openclaw/workspace/scripts/check-openclaw-version.sh 並報告結果 ⚠️ 執行方式：code mode 內用 exec({command: ...}) 或 shell 腳本，**唔好寫 tools.exec(...)**（會 ReferenceError）。" \
                2>>"$LOG" && log "✅ Version Check 已重建" || log "❌ Version Check 重建失敗"
            ;;
        *)
            log "未知 job 名稱: $name"
            ;;
    esac
}

# 關鍵 jobs 清單
FIXED=0
for JOB in "早上簡報 08:15" "中午簡報 12:55" "傍晚簡報 17:55 — 日結" "每日健康報告 22:00" "每日 Audio Sync 10:00" "OpenClaw Version Check"; do
    STATUS=$(check_job "$JOB")
    if [ "$STATUS" = "OK" ]; then
        log "✅ 存在: $JOB"
    else
        log "❌ 缺失: $JOB"
        rebuild_job "$JOB"
        FIXED=$((FIXED+1))
    fi
done

# ------------------------------------------------------------
# Part 2: 檢查 system crontab 關鍵任務
# ------------------------------------------------------------
# ------------------------------------------------------------
# Part 1b: model override policy guard (2026-10-21)
# Root cause: old guardian only checked "job exists + enabled", never the
# payload.model override. Jobs that overrode a model outside
# agents.*.modelPolicy.allow failed every single run while the guardian
# logged "all OK". This block validates each job model/fallbacks against
# the policy allow list and auto-repairs violations.
# ------------------------------------------------------------
if [ -f "$WORKSPACE/scripts/cron_model_guard.py" ]; then
    GUARD_OUT=$(python3 "$WORKSPACE/scripts/cron_model_guard.py" --fix 2>&1)
    while IFS= read -r gline; do log "$gline"; done <<< "$GUARD_OUT"
    GUARD_FIXED=$(printf "%s
" "$GUARD_OUT" | grep -c "^FIXED:" || true)
    if [ "${GUARD_FIXED:-0}" -gt 0 ]; then
        FIXED=$((FIXED + GUARD_FIXED))
    fi
fi
CRONTAB=$(crontab -l 2>/dev/null)
SYSTEM_TASKS=(
    "backup-memory.sh"
    # 2026-11-01 大肥喵指令退休：send-briefing.sh（system cron 簡報）唔喺守護名單 —
    # 天氣 digest 已併入 OpenClaw cron agent 簡報（早上 08:15 / 傍晚 17:55），
    # crontab 已註釋，guardian 唔會加返（照 Volume 4 退役做法）。
    "dropbox-volume5-daily-sync.sh"
    "dropbox-volume6-daily-sync.sh"
    # 2026-12-09 大肥喵指令：第七卷已完成（CH1741-CH2030 全部上網），停止 V7 每日同步排程。
    # dropbox-volume7-daily-sync.sh **唔喺守護名單**：crontab 註釋咗係正確狀態，唔好自動加返。
    # V7 script 保留做完整性審計 / 必要時重跑。
    "dropbox-volume8-daily-sync.sh"
    "update_finance.sh"
    "update_finance_news.sh"
    "update_aqhi.sh"
    "auto-daily-memory-log.sh"
    # 2026-11-05 大肥喵指令：版本檢查收單軌（保留 OpenClaw cron job「OpenClaw Version Check」，
    # 退役 system cron 軌）— 同一腳本兩軌各行一次會令大肥喵每日收兩次同樣 Telegram 通知。
    # check_openclaw_update.py **唔喺守護名單**：crontab 冇佢係正確狀態，唔好自動加返。
)
# 2026-10-23: system cron 條目會喺 crontab 改寫時意外被註釋（2026-10-21 Vol5 已中招一次）。
# 呢度保留完整 cron 行，偵測到「被註釋 = 缺失」就自動加返（append，唔會洗掉其他條目）。
# ⚠️ dropbox-volume4-daily-sync.sh **唔喺守護名單**：Volume 4 已按用戶 2026-10-02 指令退役
#    （SKILL.md v2.9.92），crontab 註釋咗係正確狀態，唔好自動加返。
declare -A DROPBOX_CRON=(
    ["dropbox-volume5-daily-sync.sh"]="0 11 * * * cd /home/openclaw/.openclaw/workspace && bash scripts/dropbox-volume5-daily-sync.sh >> /home/openclaw/.openclaw/workspace/logs/dropbox-volume5-sync.log 2>&1"
    ["dropbox-volume6-daily-sync.sh"]="0 11 * * * cd /home/openclaw/.openclaw/workspace && bash scripts/dropbox-volume6-daily-sync.sh >> /home/openclaw/.openclaw/workspace/logs/dropbox-volume6-sync.log 2>&1"
    ["dropbox-volume8-daily-sync.sh"]="0 12 * * * cd /home/openclaw/.openclaw/workspace && bash scripts/dropbox-volume8-daily-sync.sh >> /home/openclaw/.openclaw/workspace/logs/dropbox-volume8-sync.log 2>&1"
)
for TASK in "${SYSTEM_TASKS[@]}"; do
    # 只睇未註釋嘅行（grep -v '^[[:space:]]*#'），註釋咗嘅等於缺失
    if echo "$CRONTAB" | grep -v '^[[:space:]]*#' | grep -q "$TASK"; then
        log "✅ system cron 存在: $TASK"
    elif [ -n "${DROPBOX_CRON[$TASK]:-}" ]; then
        log "❌ system cron 缺失（自動加回）: $TASK"
        ( crontab -l 2>/dev/null; echo "# 2026-10-23 cron-guardian 自動還原"; echo "${DROPBOX_CRON[$TASK]}" ) | crontab -
        CRONTAB=$(crontab -l 2>/dev/null)
        FIXED=$((FIXED+1))
    else
        log "❌ system cron 缺失: $TASK"
        FIXED=$((FIXED+1))
    fi
done

# ------------------------------------------------------------
# 總結
# ------------------------------------------------------------
if [ "$FIXED" -gt 0 ]; then
    log "⚠️ 本次修復 $FIXED 項，需檢查（system cron 缺失需手動加回）"
else
    log "✅ 全部正常，無需修復"
fi
log "=== cron-guardian 結束 ==="
