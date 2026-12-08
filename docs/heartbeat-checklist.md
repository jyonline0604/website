# 心跳巡檢清單（canonical 版）

> 本檔係**版本控制嘅來源**。真正餵畀 heartbeat lane 嘅係 cron job scratch，
> 改完本檔必須跑 `bash scripts/sync_heartbeat_scratch.sh` 同步過去（script 會自動由本檔寫入
> `openclaw cron scratch 9dc7d6c3-617f-410d-9881-e87453c33037`）。
> 唔好再喺 workspace 根目錄放 `HEARTBEAT.md`——新版 OpenClaw 已改用 cron-owned scratch，
> workspace 根目錄嗰個檔只會令 `openclaw doctor` 一直報 legacy-heartbeat-file warning。

每次心跳（heartbeat-main）按以下順序做，唔好憑記憶重做舊任務：

## 步驟
1. 一次過攞齊現況：`bash scripts/ops-snapshot.sh`
   （gateway 狀態／版本、8 個 agent cron job 嘅 errs 同 fallback 鏈、網站 HTTP、workspace git 未推送同髒檔、MEMORY.md 行數、追蹤中敏感檔、Dropbox token 新鮮度、system cron 行數）
2. 章節 HTML 結構抽查（每日一次）：每個 `chapter-*.html` 只有 1 個 `<html>` 同 1 個 `<h1>`；數量合理。
   ⚠️ **2026-11-22 修正**：模板實際寫 `<html lang="zh-Hant">`，所以**唔可以用 `grep -c '<html>'`**（會數到 0，假警報）。
   正確做法：`grep -c -E '<html[ >]'` 同 `grep -c -E '<h1[ >]'`（同步腳本用 `content.count('<html')` 邏輯係啱嘅，唔使改）。
3. 三倉一致性：workspace / Second-brain / Max-backup 未推送 = 0、髒檔 = 0。
   - 若髒檔只有 `DREAMS.md`（03:00 Memory Dreaming job 產出，唔會自己 commit）：先 `git add DREAMS.md && git commit`，再 `git pull --rebase origin main`，最後 `git push` —— 直接 push 會撞 CI 每日新聞 commit 造成 non-fast-forward。
4. Skill 副本唯一性：`novel-site-standards` 同 `novel-av-generator` 四處 md5 唯一數 = 1（睇 md5，唔係淨睇版本號）。
   - **順手查大小**：`stat -c%s .openclaw/skills/*/SKILL.md` —— loader 硬上限 **256000 bytes**，超過會 `Skipping invalid skill`（成日失效，2026-11-17 13:35→11-18 全日 skip 544 次）。**> 200000 bytes 就要先分檔**去 `SKILL_HISTORY.md`（SKILL.md 同 SKILL_HISTORY.md 四處要一齊同步）。

## 簡報／agentTurn job 交付核對（2026-11-17 教訓）
- **每個 agentTurn job 嘅 `payload.toolsAllow` 必須有 `send` 同 `message`** —— runtime context 每 turn 注入「Message tool: `send`」，模型會跟住呼叫 send；冇 allow 就係 **「⚠️ Send blocked」** → 整個 run 判失敗 → 零交付（2026-11-17 12:55 中午簡報 `66957fcc` 就係咁：errs=1、delivery=not-delivered、journald 完全冇 outbound send ok）。對照 `27d54b55` 有 send+message 就正常。
- **`openclaw cron add` 唔帶 `--tools` 只得返 n=1 預設清單** → `scripts/cron-guardian.sh` 已加 `TOOLS` 變數同 5 個 agentTurn 分支嘅 `--tools "$TOOLS"`，重建唔會再洗走。
- **判斷交付**：以 cron receipt 兩個欄（`status` + `delivery_attempt_state`）+ `delivery_queue_entries`（completed + ack）為準；只睇 cron state 個 delivery 欄會誤判（11-14 poweroff 同 11-17 Send blocked 兩次都係咁）。
- ⚠️ **2026-12-05 20:40 修正**：journald `outbound send ok` 呢個字串喺 OpenClaw 2026.12.3 **已經唔存在**（今日 gateway unit 日誌 1067 行入面 grep = 0 命中），唔可以再當成交付證據，否則會誤判「零交付」。
- ✅ **Telegram 交付真證據（現行口徑）**：`agents/main/agent/openclaw-agent.sqlite` → 表 `session_windows` 用 `session_key='agent:main:telegram:direct:5344443732'` 攞 `session_id` → 表 `session_transcript_fts` 查 `role='assistant'` 嘅出站內容。⚠️ `session_id` 係 UUID、唔含 "telegram" 字串，所以唔可以直接 `LIKE '%telegram%'` 查 FTS，一定要經 `session_windows` join；⚠️ FTS `timestamp` 係 **epoch ms**、唔係日期字串。
- ⚠️ **豁免**：`9dc7d6c3` heartbeat-main 係 `kind=heartbeat`、`delivery=null` → receipt 一定係 `not-started`（心跳唔會派送 Telegram，唔算零交付）。零交付檢查只適用於 **agentTurn 簡報／job**。
- **新模式：`receipt status=ok` 但 `delivery_attempt_state=not-started` → 零交付**（2026-11-19 12:55 中午簡報 `66957fcc`：agent 條 exec 指令 quoting syntax error → 最終回覆係**空字串** → announce 冇嘢可送 → journald 冇 outbound send ok，但 cron state 顯示 `status=ok` + `errs=0`，**淨睇 errs 完全睇唔出**）。**對策**：巡檢逐個 job 對 receipt `delivery_attempt_state` + journald `outbound send ok`；見到 `status=ok` + `delivery=not-started` 即刻 `openclaw cron run <job-id>` 補跑（11-19 實測補跑 → 13:05:40 messageId **23556** 送達，errs 維持 0）。

- **⚠️ 2026-12-06 08:34 新增：主機重開機 → 補跑嘅 job 仍可能零交付**：主機重開機（systemd `system boot`，唔係閘道崩潰）→ 閘道復原會**自動補跑**錯過時段嘅 agentTurn job，但補跑嘅 run 一樣可能撞**工具格式錯誤**（今次係 apply_patch 冇包 `*** Begin Patch` / `*** End Patch`）而 `outcome=error` → receipt `st=error / del=not-started` → **零交付**。**所以「有補跑過」唔代表「已交付」**：補跑後必須核對 receipt `delivery_attempt_state` + Telegram transcript 出站 + `delivery_queue_entries` completed+ack；見到 `st=error` 或 `del=not-started` 就即刻 `openclaw cron run <job-id>` 手動補跑，再核對出站。<!-- project: github.com/jyonline0604/website -->

- **✅ 2026-12-06 13:25 簡報零交付已自動補送機制**：`scripts/briefing_delivery_watchdog.sh` + cron job `Briefing Delivery Watchdog`（`383d2f1f`，每 30 分鐘 `:13`/`:43`）會檢查 08:15／12:55／17:55 三個簡報 job 嘅 receipt —— **finished 但 `delivery_attempt_state` 唔係 `started`/`completed` = 零交付** → 即刻用 `scripts/midday_briefing_fallback.sh`（**唔經模型**：digest + 網站 + 系統 + cron + Dropbox state + 三倉 git + `[LOOP_STATUS: OK]`）補送完整報告去 Telegram；全部正常時靜靜 exit 0（announce 唔會騷擾）。去重靠 `state/briefing_watchdog_state.json`（同一個 run 唔會重複送）。**所以簡報零交付唔再需要人手介入** —— 巡檢見到簡報 job `errs>0` 或 `del=not-started` 唔代表要手動補跑，watchdog 會自動補送（但仍要核實 Telegram 出站）。

## ⏱️ 心跳回合必須短（2026-11-14 教訓）
- heartbeat-main 有 **600 秒硬 timeout**。2026-11-14 14:34 嗰輪就係因為喺心跳回合堆咗太多步驟（ops-snapshot + 逐個 job 查 receipt + 追查 poweroff 根因 + 多輪驗證）撞 timeout → `cron: job execution timed out`、errs=1。
- **做法**：一次 `ops-snapshot.sh` 攞齊現況 → 一次三倉/skill/守衛/網站核驗 → 出結論。**發現需要深挖嘅問題（根因追查、逐欄 payload 比對、歷史 journal 分析）只記低事實，唔好喺心跳回合即場展開**——留返普通 turn 做，唔好再堆工具呼叫。
- skipped 唔算 error，所以 timeout 後下一輪 skipped 已經令 errs 自然清零，唔需要手動 disable/enable 清 running 狀態。

## 回覆規則
- 全部正常 → 淨係回覆單一 token `HEARTBEAT_OK`（唔好加 greeting／emoji／狀態報告／總結）。
- 有真實故障、錯誤、或需要大肥喵出手（充值、改設定、授權指令）先發訊息；之前已講過嘅唔好重複。
- 修復完：更新 `MEMORY.md`、`novel-site-standards/SKILL.md`（版本 +0.0.1 + 更新記錄）、跑 `scripts/sync_skill_copies.sh`、三倉都 push。

## 已知退役（唔好復原）
- system cron `send-briefing.sh`（08:15／17:55）：2026-11-01 大肥喵指令退役，已併入 OpenClaw agent 簡報 job。
- system cron Dropbox Volume 4 同步（CH926-1190）：2026-10-02 大肥喵指令退役，state 檔唔會再更新（唔係 bug，唔好加返）。
  - ⚠️ 2026-11-14 加咗**雙重守衛**：`.dropbox-sync/volume4_RETIRED` marker 存在時，`scripts/dropbox-volume4-daily-sync.sh` 同 `scripts/dropbox_volume4_sync.py` 都會即刻 skip（唔改 state、唔推 Git、唔 source backup-memory.sh）。因為簡報 job 有「自動修復：state 分歧就直接修復」權力，08:16 曾自行執行咗已退役嘅 V4 腳本（改寫 state + 多推一次 commit）。要復活 V4 必須先由大肥喵確認，然後刪走 marker。
- Dropbox Volume 2（CH501-675）／Volume 3（CH676-925）：已全部處理完、無排程。

## 通知大肥喵嘅唯一可靠路徑
`conversations_send` 工具而家有 outputSchema bug（多回傳 `gated` 欄 → 驗證失敗，且 journald 核實**冇實際出站**），
所以**唔可以用佢當成已通知**；要真係通知就用本回合嘅 plain assistant reply。

## 2026-11-20 教訓：provider `malformed_tool_call_arguments` + 心跳 600 秒 timeout
- journald 今日 20:34:15 / 20:34:53 / 20:38:32 / 20:39:00 有 4 次 `[provider-error] code=malformed_tool_call_arguments provider=minimax model=MiniMax-M3.1-Flash`（`repairAttempted=true` 仍失敗）→ 嗰幾個 exec 呼叫被拒（"rejected before it ran"），exec 變成 pending/空 output。
- 結果：`9dc7d6c3` heartbeat-main 20:33:04→20:34:59 同 21:03:04→21:13:04 兩輪 **error**（後者正正 600 秒 = 撞 hard timeout）。
- **對策**：① provider 出 `malformed_tool_call_arguments` 時唔好原封不動重試同一條大 exec —— 縮細、拆細，或者直接換 provider；② 心跳回合保持「一次 ops-snapshot + 一次核驗 + 出結論」，唔好堆多輪 exec；③ 呢類 error 唔使手動 disable/enable job —— 下一輪 skipped（skipped 唔算 error）就會令 `consecutiveErrors` 自然清零。

## 2026-12-05 新增：閘道起唔到 vs 主機關機、state DB 損壞、交付核對口徑
- **閘道「唔起」≠ 主機關機**：判斷前先分開講 **system journald 有活動但 openclaw-gateway unit 冇 log 行**（service 冇跑）同 **system journald 都冇活動**（主機關機）。2026-11-28 16:23 → 12-05 16:07 閘道 unit 完全冇起過（host 一直開住、system cron 照跑，但 7 日零 cron job、零 Telegram 交付）→ 根因係 state/openclaw.sqlite 損壞（database disk image is malformed）令閘道每次起都 **exit 78 (CONFIG)**，而 unit 有 RestartPreventExitStatus=78 → systemd 唔會重試。cron-guardian 現已加「service 唔 active 就 systemctl --user restart」＋「state DB integrity_check 診斷」，見 logs/cron-guardian.log。
- **交付核對口徑（2026.12.3 起）**：核實 telegram 出站以 **Telegram direct session transcript** 為準；delivery_queue_entries 只記 announce/prepared 佇列路徑，用佢計數會誤判零交付。
- **心跳回合必須短**：深度調查（翻多日 journald、逐欄比對 DB、root cause 追查）留返普通 turn 做；心跳回合只做 ops-snapshot + 一次核驗 + 出結論，唔好堆工具呼叫（2026-12-05 三輪 600 秒 timeout 係自己搞出嚟嘅）。

- **⚠️ 2026-12-07 10:40 新增：主機 poweroff（唔係 reboot）→ 簡報時段會「完全冇 receipt row」**：`systemd-logind` 收到 poweroff 指令 → 全機關機（journal `The system will power off now!`）→ 閘道停機 → 該時段嘅 agentTurn job **根本冇跑過** → `cron_run_receipts` 今日完全冇嗰 job 嘅 row → **舊版 watchdog（只捉零交付）會靜靜 skip，簡報無聲消失**。**現版 watchdog 同時捉三種失敗態**：零交付（`del=not-started`）、**時段錯過**（時段過咗 12 分鐘仍然完全冇 receipt row）、卡住未 finish（> 90 分鐘）。判定時段錯過嘅 key = `jid@miss-YYYY-MM-DD`，同零交付嘅 `jid@s_ms` 互唔干擾。<!-- project: github.com/jyonline0604/website -->
- **⚠️ 歸因修正**：見到 journal 有 `unattended-upgrades` **唔代表**係 apt 自動重啟 —— 實測 `Unattended-Upgrade::Automatic-Reboot` 仍係 false、無 `/var/run/reboot-required`、timer/crontab 冇排程 → 真正發起者係 `systemd-logind` 收到嘅 poweroff 指令（poweroff ≠ reboot，會斷晒當日排程）。歸因必須逐項排除先落錘，唔可以靠 keyword。<!-- project: github.com/jyonline0604/website -->

- **⚠️ 2026-12-08 09:20 新增：watchdog「手動跑」唔等於「已派送」**：`scripts/briefing_delivery_watchdog.sh` 手動執行時**照樣寫入** `state/briefing_watchdog_state.json` 去重 key → 真正排程輪會以為「已補送過」而靜默跳過（2026-12-08 08:34 診斷 → 09:04 輪 `del=not-started` 零補送）。**做診斷必須用 `WD_STATE_DB` 指向副本 DB**（避免污染真實去重 state）；若已手動跑過真實 DB，收工前要清走嗰條 key。<!-- project: github.com/jyonline0604/website -->
- **⚠️ 2026-12-08 09:20 新增：零交付新型失敗 `Repetitive output stopped`**：模型輸出被判「重複」而中途攔截 → receipt `st=error / del=not-started`（唔係 tool error、唔係 timeout、唔係主機關機）。**watchdog 會照常補送**（2026-12-08 實測 09:09:27 Telegram 出站確認），結構性備援機制有效。<!-- project: github.com/jyonline0604/website -->
