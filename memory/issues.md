# 已知問題追蹤

## Active Issues

### ⚠️ #10 - 2026-10-23 08:15 部機重啟，兩邊簡報一齊中斷（已補跑）
- **症狀**：system cron `send-briefing.sh`（08:15）log 停喺「發送到 Telegram…」無 ✅ 成功行；OpenClaw job 27d54b55 記 `cron: job interrupted by gateway restart`（跑咗 3691 秒，08:15→09:16）
- **根因**：journal `journalctl --list-boots` 顯示 boot -1 終止於 **2026-10-23 08:15:21**（shutdown.target 乾淨關機），boot 0 開始於 **09:12:41**；重啟唔係任何 cron / timer 觸發（已查 crontab @reboot、systemd timers、workspace scripts），似係人手／外部操作
- **影響**：08:15 早報未送達 → 09:50 由 OpenClaw cron 補跑送出（本次簡報）
- **處理**：確認 gateway 用 `systemctl --user openclaw-gateway.service`（enabled）自動喺開機起返；cron 唔會自動回補，重啟撞正排程要人手補跑
- **2026-10-24 更新**：同日再有一次 — 06:29:55 乾淨 poweroff、07:58:23 重新開機（uptime 17 分鐘）。journal 顯示 shutdown 由 **GNOME 桌面 session（uid 1000 / gnome-shell）** 觸發（gnome-session-shutdown.target → systemd-poweroff），**唔係** cron / systemd timer / unattended-upgrades → 確認係人手操作，無自動重啟機制。07:58 起機後 08:00 記憶備份、08:15 早報、11:00 同步全部正常，無補跑需要。
- **2026-11-05 更新（第五次）**：boot -1 終止於 **2026-11-05 08:07:00**（journal：`gnome-session-shutdown.target` → `systemd-poweroff`，GNOME 桌面人手關機）、boot 0 起於 **08:41:06**、gateway 08:41:12 自動起返；停機 34 分鐘 → 08:15 早上簡報排程撞正停機漏跑。**08:00 記憶備份喺 08:00:12 關機前已完成 ✅**（無需補跑）。OpenClaw scheduler 起機後自動 catch-up，08:44 補跑送達 → 唔使人手補跑。systemctl --failed = 0。開機後 workspace git 落後 origin/main 1 個 CI commit + DREAMS.md、memory/2026-11-04.md 未提交 → 已 commit → pull --rebase → push（1e5b906cd..d02130c42），三倉 0/0。<!-- project: github.com/jyonline0604/website -->
- **2026-10-26 更新（第四次）**：boot -1 終止於 **2026-10-26 06:47:51**（journal：`gnome-session-shutdown.target` → `systemd-poweroff`，GNOME 桌面人手關機）、boot 0 起於 **07:53:15**；停機 1h06m，**今次無漏跑**（08:00 記憶備份、08:15 system cron 簡報都喺起機後正常執行，08:15 簡報成功送出 Message ID 23301）。systemctl --failed = 0。開機後 workspace git 落後 origin/main 2 個 CI commit + DREAMS.md 未提交 → 已 commit → pull --rebase → push，三倉 0/0。<!-- project: github.com/jyonline0604/website -->
- **2026-10-25 更新（第三次）**：boot -1 終止於 **2026-10-25 06:48:58**（journal：`gnome-session-shutdown.target` → `systemd-poweroff`，GNOME 桌面人手關機）、boot 0 起於 **09:35:18**；停機 2h46m 令 **08:00 記憶備份、08:15 system cron 簡報、09:00 Dropbox token 續期** 漏跑。cron 唔會回補 → 已由 09:39 簡報回合手動補跑備份 + token 續期（**冇補跑 send-briefing.sh**，避免同 OpenClaw catch-up 重覆發送）。OpenClaw scheduler 自動 catch-up，08:15 job 於 09:39 補跑送達。`systemctl --failed` 重啟後清零（apport / logrotate 未再 fail）。

### ⚠️ #9 - apport-autoreport.service failed（低影響，2026-10-23 新發現）
- **症狀**：`systemctl --failed` 出現 `apport-autoreport.service loaded failed failed`
- **根因**：ExecStart `/usr/share/apport/whoopsie-upload-all --timeout 20` exit=2（連唔到 Ubuntu crash-report 伺服器）
- **影響**：純裝飾性 crash report 上報，唔影響網站 / cron / 同步
- **狀態**：Active（低影響，唔需要即時處理）

### ✅ #8 - Volume 4 crontab 條目「被註釋」→ 查證係按指令退役，唔係 bug（2026-10-23 早上簡報）
- **現象**：crontab 只見 `# Dropbox Volume 4 同步 - 每天11:00` 註釋行，冇 active 條目；logs/dropbox-volume4-sync.log 停喺 2026-10-22 11:00（嗰次因 token 競態失敗）
- **一度誤判**：自動修復時以為同 2026-10-21 Vol5 條目遺失同類，已加返條目 → 讀 SKILL.md v2.9.92 先發現係**用戶 2026-10-02 指令退役**（Vol4 CH926-1190 已完成）
- **已回滾**：crontab 還原原狀（V4 條目維持註釋），冇留低多餘條目
- **真正修復**：cron-guardian.sh 強化 —「被註釋 = 缺失」檢查（grep -v '^[[:space:]]*#'）+ V5/V6/V7 缺失自動加返（append，唔會洗掉其他條目）+ V4 明確排除並加註解釋
- **教訓**：自動修復前必須先讀 SKILL.md 確認條目係「意外遺失」定「刻意退役」，否則會違反用戶指令

### ✅ #5 - heartbeat-main 連續 29 次 error（system-owned monitor job，2026-10-19 起）— 已於 2026-10-21 18:00 確認恢復
- **症狀**：每 30 分鐘一次 heartbeat 失敗（agent-runner-failure），consecutiveErrors=29
- **根因**：main session 帶 session-level model override -> zai/glm-5.3-flash；journal 顯示 configured fallbacks disabled by user model override -> zai 429 billing -> 無 fallback 兜底
- **修復**：主 session override 已清空（openclaw.json main.model = None，預設 minimax/MiniMax-M3.1-Flash）
- **驗證**：2026-10-21 18:00 檢查，heartbeat-main lastRunStatus=ok、consecutiveErrors=0 ✅
- **2026-10-22 08:15 復檢**：heartbeat-main lastStatus=ok、consecutiveErrors=0、30 分鐘節奏正常 → **確認 Resolved**

### ⚠️ #3 - OpenClaw cron model override 違反 modelPolicy（2026-10-21 已修復，觀察中）
- **2026-10-21 18:00 更新**：8 個 OpenClaw job 嘅 payload.model 已全部改為 minimax/MiniMax-M3.1-Flash，preflight error 已無再出現；但 consecutiveErrors 尚未清零（簡報類 4-5、Audio Sync 6），需下一個排程週期自然歸零
- **症狀**：早上/中午/傍晚簡報 + 每日健康報告 全部 cron-preflight error（minimax/MiniMax-M3 not in modelPolicy.allow）
- **修復**：payload.model -> minimax/MiniMax-M3.1-Flash；新增 scripts/cron_model_guard.py 自動偵測+修復
- **驗證**：cron-guardian.sh 已改用新 model + 跨廠商 fallbacks；2026-10-21 15:40 retry 已成功送達
- **2026-10-22 08:15 確認**：8/8 OpenClaw job 全部 lastStatus=ok、consecutiveErrors=0、lastDelivery=delivered → **實質 healed，可降級為 Resolved**（保留觀察項）

### ✅ #7 - logrotate.service failed（duplicate log entry）— 2026-11-02 確認根因已消失，結案
- **症狀**：`systemctl --failed` 出現 `logrotate.service loaded failed failed`；journal 顯示 `error: cloud-init-base:1 duplicate log entry for /var/log/cloud-init.log`
- **根因**：`/etc/logrotate.d/cloud-init` 同 `/etc/logrotate.d/cloud-init-base` 兩個檔案內容完全一樣（都輪轉 `/var/log/cloud-init*.log`），logrotate 遇到重複 log entry 就會 skip 個檔並 exit 1
- **影響**：只有 `/var/log/cloud-init*.log` 唔會被輪轉，其他 logrotate 規則正常；系統碟用量得 15%，暫時無實質風險
- **自動修復嘗試**：`sudo -n`（無密碼）被拒、`exec elevated` 在 unattended cron session 不可用（tools.elevated.enabled 未開），所以 **無法自動修復**
- **人手修復指令**（大肥喵一次過執行）：
  ```
  sudo mv /etc/logrotate.d/cloud-init-base /etc/logrotate.d/cloud-init-base.disabled
  sudo logrotate -d /etc/logrotate.conf | grep -i error   # 應該冇 duplicate
  sudo systemctl reset-failed logrotate.service
  ```
- **狀態**：Active（低影響，待人手處理）→ **2026-10-23 更新**：已唔再出現喺 `systemctl --failed`（journal 顯示 logrotate 自 10-20 起每日 skipped，ConditionACPower=true 未满足）；重複檔案 /etc/logrotate.d/cloud-init-base 仍在，重啟恢復 AC 供電後仍會再 fail
- **2026-10-29 08:15 更新（復發）**：機器於 2026-10-29 00:04 接上 AC 電 → ConditionACPower=true 終於滿足 → logrotate 真係啟動 → 再次 `error: cloud-init-base:1 duplicate log entry for /var/log/cloud-init.log` → exit 1 → `systemctl --failed` 又見 logrotate.service failed。兩個檔案仍然一模一樣（各 144 bytes，diff 無輸出）。unattended session `sudo -n true` 被拒（需互動認證）→ **仍然無法自動修復**，等大肥喵人手執行：`sudo mv /etc/logrotate.d/cloud-init-base /etc/logrotate.d/cloud-init-base.disabled && sudo logrotate -d /etc/logrotate.conf | grep -i error && sudo systemctl reset-failed logrotate.service`
- **教訓**：logrotate 嘅 ConditionACPower=true 令佢淨係喺接 AC 電時真係行 → journal 見到「skipped, unmet condition」唔代表健康，巡檢要睇 `systemctl --failed`

- **2026-10-30 08:15 更新（續發）**：今日 08:15 `systemctl --failed` 仍然只見 logrotate.service failed（其餘 0 個 failed unit）；AC 供電仍然接住，所以 logrotate 每日真係行 → 同一個 duplicate log entry 錯誤持續。unattended session `sudo -n true` 仍被拒（interactive authentication required）→ **仍然無法自動修復**，繼續等大肥喵人手執行上面三行指令。<!-- project: github.com/jyonline0604/website -->
- **2026-11-02 08:15 更新（✅ 已修復／結案）**：根因檔 `/etc/logrotate.d/cloud-init-base` 已經唔存在（root 已移除），`systemctl --failed` = **0 failed units** → 連續多日嘅 logrotate failed 係真·已修好，唔使再人手執行任何 sudo 指令。<!-- project: github.com/jyonline0604/website -->

### ℹ️ #14 - 線上 chapters-data.json 裸路徑舊快取 → 假「state 分歧」警報（2026-10-30 早上簡報確認，非故障）
- **現象**：直接 curl 裸路徑 https://kofhk.com/assets/chapters-data.json（無 query）回 **1782** 章，但本地同 origin/main 都係 **1788** 章 → 睇落似「線上少咗 6 章」嘅 state 分歧
- **根因**：Cloudflare 邊對裸路徑嗰條 URL 有 ~43.6 小時舊快取（cf-cache-status: HIT、age: 157016、last-modified: 2026-10-28 03:30 UTC）；但頁面 JS 一律用 `assets/chapters-data.json?v=YYYYMMDD` cache-buster → 實測 `?v=20261030` 回 1788 章、age=0
- **實測**：chapter-1783.html ~ chapter-1788.html 線上全部 200；chapter-1788.html title =「第1788章 · 風雨前夕 - 萬古塵埃」
- **結論**：**唔係故障，唔需要 purge**；巡檢判定線上一致性必須加 `?v=`（或隨機 query）再 curl，否則會誤報分歧
- **教訓**：Cloudflare 裸路徑快取 ≠ 用戶見到嘅內容；index.html / home.html / chapters.html 全部帶日期 cache-buster<!-- project: github.com/jyonline0604/website -->

## Resolved Issues

### ✅ #11 - website repo 本地落後 origin/main 1 commit（2026-10-24 早上簡報發現並修復）
- **現象**：`git push` 被拒（tip behind remote）；origin/main 有 `github-actions[bot]` 嘅 2026-10-23 17:39 UTC 新聞/財務/RSS 更新 commit，本地未 pull
- **根因**：GitHub Actions 直接推同一 repo，本地 workspace 唔會自動 fetch；人手 push 前無 pull
- **修復**：`git pull --rebase origin main` → rebase 成功（DREAMS.md 無衝突，CI 冇碰過 DREAMS.md）→ push 成功，分歧歸零（0/0）
- **預防**：同步腳本 `git_commit_and_push()` 本身已內置 `git pull --rebase`（V5/V6/V7 都有），所以 11:00/11:30 同步唔受影響；人手 push 前要記得先 pull



### ✅ #6 - Dropbox Volume 5 system cron 條目遺失（2026-10-21 早上簡報發現並修復）
- **現象**：crontab 冇 Volume 5 條目，最後同步停喺 2026-10-03
- **修復**：append 方式加回 0 11 * * * dropbox-volume5-daily-sync.sh；手動補跑（state 1575->1689，未處理 0）；cron-guardian.sh 權限回復 +x
- **提交**：workspace 8d77ba10c

### ✅ #4 - zai/glm-5.3-flash 餘額不足（billing，2026-10-21 修復）
- **症狀**：每日 Audio Sync 10:00 -> All models failed (2): zai 429 余额不足
- **修復**：job payload 改用 minimax/MiniMax-M3.1-Flash；15:46 手動補跑 audio_sync_pipeline.py（無 pending 章節）



### ✅ #1 - Cron Scheduler Jobs 反覆消失（2026-07-17 發現，2026-08-09 確認已解決）
- **狀態**：Resolved
- **現象**：Gateway cron scheduler jobs 反覆消失
- **解決**：2026-08-09 08:15 檢查，全 7 個 OpenClaw cron jobs 正常運作，連續多日無消失
- **穩定運行**：自 2026-07-29 以來無再現

### ✅ #2 - Dropbox Volume4 TypeError（2026-08-08 發現，已修復）
- **現象**：`TypeError: can only concatenate list (not "set") to list` at line 612
- **根因**：`state['synced_to_site'] = sorted(set(state.get(...) + existing))` 使用 `+` 串接 list+set
- **修復**：改用 `|` (set union): `sorted(set(state.get(...)) | existing)`
- **影響**：2026-08-08 10:00 批次失敗，後續 17:57 自動修復成功（73章，CH1191-1263）

### ✅ #12 - 三份 SKILL.md 版本分叉 + backup 明文 MEMORY.md 過期（2026-10-28 早上簡報發現並修復）
- **症狀**：local SKILL.md v2.9.95（5349 行）vs Second-brain / Max-backup v2.9.106（5534 行，兩份一致）→ local 缺失 v2.9.96-2.9.106 共 185 行（cron-guardian 自癒、Volume 7 建立、開機後巡檢等條目全部唔喺 local）；backup 倉 MEMORY.md 停留 2026-10-22，本地已於 10-26 重寫為精簡版
- **根因**：SKILL.md 三份靠人手 cp 同步，冇一致性檢查 → 單向覆寫會令一份靜靜落後；`backup-memory.sh` 只做加密 tarball（MEMORY.md + memory/*.md 打包再 encrypt，08:00 / 20:00 兩次），明文副本唔會自動更新 → 明文副本靜靜過期
- **修復**：以 backup 較新版（超集）覆寫 local SKILL.md → bump v2.9.107 + 今日新條目 → 三份 md5 一致（5550 行）；用 live 本地 MEMORY.md 覆寫兩份 backup 明文副本 + 補齊 memory/ 日誌檔 → 三倉 commit + push，全部 0/0、工作區乾淨
- **教訓**：三份 SKILL.md 同步前一定要 diff + 對行數，覆寫方向固定「較新 → 較舊」（較新嗰份係超集）；明文 MEMORY.md 過期 ≠ 備份失效，加密 tarball 每日正常產生
- **附帶坑位**：website repo 嘅 `.openclaw/skills/novel-site-standards/SKILL.md` 係以前 force-add 過嘅 tracked 檔（.gitignore 第 62 行有 `.openclaw/`）→ 改完要用 `git add -f`，否則 pull --rebase 會被 unstaged changes 擋住

### ✅ #13 - website repo git 分歧（2026-10-28 早上簡報發現並修復）
- **症狀**：本地落後 origin/main 1 個 CI commit（GitHub Actions 2026-10-27 18:30 UTC 新聞/財務/RSS 更新）+ DREAMS.md 未提交（03:00 Memory Dreaming Promotion 寫入）
- **修復**：先 commit DREAMS.md → `git pull --rebase origin main` → push（c1f29671e..e1c07df1a），三倉 0/0
- **教訓**：pull --rebase 前一定先 commit **所有** 改動（包括被 .gitignore 忽略但已 tracked 嘅 SKILL.md），今日就係第一次只 commit 咗 MEMORY.md、漏咗 SKILL.md，第二次補 `git add -f` 先成功

### ✅ #14 - SKILL.md 版本分叉復發（2026-10-30 22:00 健康報告發現並修復）+ 誤判更正
- **症狀**：real local SKILL.md（v2.9.111）缺失 v2.9.107/108/109 三個區段，而 website repo 入面 force-add 嘅副本（v2.9.110）反而齊；兩份備份倉又係 local 嘅複本 → 四份內容分叉（本地行數反而較少）
- **根因**：同日兩個 session 各自 append 同一個標題「## 2026-10-30 更新」（08:15 簡報寫 git 分歧／線上一致性，cache-buster 修復寫 hourly key），互相覆寫 → 版本號升咗但內容冇合併
- **修復**：逐行 diff 確認 website-repo 副本係「C 底 + 缺失區段」→ 三方合併（C 底 + cache-buster 區段改名保留 + 新診斷法區段）→ version 2.9.112 → 4 份 md5 一致（5620 行）→ 三倉 commit + push
- **教訓**：同日多個 session append 同一份 SKILL.md 一定要用**唔同標題**（或先 diff 再合併），唔可以靠版本號判斷邊份新；「行數較多」≠「版本較新」，兩者要分開驗
- **同時更正**：10-29 / 10-30 報告聲稱「send-briefing.sh（08:15/17:55）+ check_openclaw_update.py（11:00）三條 system cron 冇執行過」係**誤判** → syslog CRON 行 + 腳本內部 LOG_FILE + 實際送達 Msg ID 三路對照證實每日都有跑（教訓 #31）

### ℹ️ #11 復發記錄 — website repo git 分歧第 4 次（2026-11-04 早上簡報發現並修復）
- **症狀**：workspace（= website repo）落後 origin/main 1 個 GitHub Actions commit（b62c22eba..ab1073884，新聞/財務/RSS 自動更新）+ DREAMS.md 未提交（03:00 Memory Dreaming Promotion 產出）
- **修復**：commit DREAMS.md → git pull --rebase origin main → git push origin main（ab1073884..124039b5e）→ 分歧 0/0、工作區乾淨
- **復發次數**：#11（10-24）、#13（10-28）、10-31、今日 = 第 4 次 → 屬高頻問題，根治方向係 03:00 dreaming 直接 commit+push，或加 05:00 拉取推送 system cron<!-- project: github.com/jyonline0604/website -->

### ⚠️ #10 復發記錄 — 2026-11-05 13:15 補跑被重啟斬斷（今日第 6、7 次重啟）
- **症狀**：08:15 簡報 job 連續兩次撞正機房重啟。第一次 08:07:00 關機（boot -2 終止）→ 08:15 排程漏跑；scheduler 08:44 catch-up 起跑，但 08:49:29 boot -1 再被關、08:50:21 boot 0 先起返 → catch-up 被 gateway restart 打斷，記 cron: job interrupted by gateway restart，deliveryStatus=unknown、**未送達**（consecutiveErrors=1）；13:15 scheduler 重試先成功送達。
- **根因**：連環人手關機（journal：gnome-session-shutdown.target → systemd-poweroff），加上 catch-up 排程會喺起機後立刻跑 → 重啟窗口重疊。
- **影響**：11-05 早上簡報只有 13:15 呢一份送達；08:00 記憶備份（08:00:12 關機前完成 ✅）、09:30 guardian、10:00 財務/AQHI/音訊同步、11:00 V5/V6、11:30 V7、12:00 token 續期全部正常。
- **處理**：無需人手補跑；已更正 memory/2026-11-05.md 原本「08:44 補跑送達」嘅錯誤記述。
- **教訓**：核對簡報是否送達，要睇 automations runs 嘅 delivered / deliveryStatus 欄位，唔可以只信 memory 筆記。<!-- project: github.com/jyonline0604/website -->

### ℹ️ #11 復發記錄 — website repo git 分歧第 6 次（2026-11-06 早上簡報發現並修復）
- **症狀**：workspace（= website repo）落後 origin/main 1 個 GitHub Actions commit（新聞/財務/RSS 自動更新）+ DREAMS.md（03:00 Memory Dreaming Promotion 產出）同 memory/2026-11-05.md 未提交
- **修復**：先 commit 全部改動 → git pull --rebase origin main → git push origin main → 三倉 0/0、工作區乾淨
- **復發次數**：#11（10-24）、#13（10-28）、10-31、11-04、11-05、今日 = 第 6 次 → 高頻問題，根治方向係 03:00 dreaming 直接 commit+push，或加 05:00 拉取推送 system cron<!-- project: github.com/jyonline0604/website -->
- **同時新增「線上一致性三來源核對法」**：線上 assets/chapters-data.json?v=YYYYMMDD（裸路徑 /chapters-data.json 係 404）+ 本地 chapter-N.html 實際檔計數 + 各卷 state max；三者相等先算零分歧<!-- project: github.com/jyonline0604/website -->

### ✅ #15 - openclaw-version.json 停更 → 每日簡報錯報「有更新可用」（2026-11-08 早上簡報發現並修復）
- **症狀**：簡報 digest 長期顯示「⚠️ OpenClaw：有更新可用（v2026.10.10）」，但實際 `openclaw --version` = `npm view openclaw version` = 2026.11.1 → 假警報持續近一個月
- **根因**：`scripts/generate-briefing-full-v5.py` 讀 `workspace/openclaw-version.json` 顯示版本狀態；該檔只由 `scripts/check_openclaw_update.py` 寫入，但 OpenClaw cron「OpenClaw Version Check」行嘅係純 shell 版 `scripts/check-openclaw-version.sh`（唔寫 version.json）→ 檔停喺 2026-10-05
- **修復**：`check-openclaw-version.sh` 尾端加跑 `check_openclaw_update.py` 同步刷新 version.json；即時補跑 → current/latest 2026.11.1、update_available=false；重跑 digest 確認顯示「✅ OpenClaw：v2026.11.1（最新）」
- **教訓**：簡報顯示嘅狀態要同「cron 真正執行嗰個腳本」對齊；巡檢見到「有更新可用」要即場核對 `openclaw --version` vs `npm view openclaw version`，唔可以只信狀態檔
<!-- project: github.com/jyonline0604/website -->

### ✅ #16 - 早上簡報 08:15 job 撞 1200s timeout → 該輪未送達（2026-11-08 08:35 補跑修復）
- **症狀**：08:15 那一輪 job 跑足 1203.771s（> timeoutSeconds 1200）→ `cron: job execution timed out (last phase: model-call-started)`，lastRunStatus=error、consecutiveErrors=1、lastDeliveryStatus=unknown → **Telegram 冇收到早上簡報**；scheduler 08:35 自動補跑（即本輪）
- **根因**：08:15 該輪做咗大量額外工作（修 openclaw-version.json + SKILL.md 四份同步 + 三倉 git push + 記憶寫入），每步都係獨立 model call，累積撞 1200s 上限 → 報告寫好但 announce 送達前先被閘
- **修復**：`openclaw cron edit 27d54b55-3523-4475-8ad5-b07445cc4378 --timeout-seconds 1800`（1200 → 1800，已驗證 payload.timeoutSeconds=1800）
- **教訓**：簡報類 job 若要做「修復 + SKILL 同步 + 三倉 push」，timeoutSeconds 要預留多 exec + git push 嘅餘裕（1200s 唔夠）；job 內容越多越要早估時，唔好靠運氣<!-- project: github.com/jyonline0604/website -->

### ℹ️ #16 復發記錄 — 補跑輪自我犧牲：cron edit timeout 只對下一次 run 生效（2026-11-08 08:56 早上簡報發現）
- 症狀：08:15 輪撞 1200s timeout → error、deliveryStatus=unknown、未送達；08:35 補跑輪內完成 `cron edit --timeout-seconds 1800` + SKILL v2.9.136 + 三倉 push，但同一個 run 仍用開跑時嘅 1200s → 再被閘死（dur=1200.4s）→ consecutiveErrors=2 → **兩輪皆未送達**，Telegram 由 08:15 到 08:56 都冇收到早上簡報。<!-- project: github.com/jyonline0604/website -->
- 根因：`openclaw cron edit` 改 payload 由**下一次 run** 生效；補跑輪把「修復 + SKILL 同步 + 三倉 push」塞入同一輪 → 工作量必然長過 1200s → 救唔到自己。<!-- project: github.com/jyonline0604/website -->
- 修復：timeoutSeconds 1200 → 1800 已落地（`openclaw cron list --json` → payload.timeoutSeconds=1800）；08:56 輪以 1800s 上限完成巡檢 + 報告，經 message tool 直接送達。<!-- project: github.com/jyonline0604/website -->
- 教訓：補跑/重試輪係「最低成本交付」嘅最後機會，只做巡檢 + 報告；維修類工作（SKILL 同步 / 三倉 push）留俾 22:00 健康報告。timeout edit 後即刻 `openclaw cron list --json` 睇 payload 確認。<!-- project: github.com/jyonline0604/website -->

### 🔴 #17 - 主機重開機 → 08:15 早上簡報零交付（apply_patch 格式錯誤）（2026-12-06 08:34 → 08:44 已修復）
- **症狀**：主機 2026-12-06 **08:34:11 重開機**（systemd `system boot 2026-12-06 08:34`，system journal 有 `unattended-upgrade-shutdown`；**唔係**閘道崩潰 — systemd user unit 正常拉起新 PID 1589、NRestarts=0）→ `27d54b55` 早上簡報錯過 08:15 時段，08:38 閘道復原後自動補跑，但 agent **用錯 apply_patch 格式**（journald：`The first line of the patch must be '*** Begin Patch'` / `The last line of the patch must be '*** End Patch'`）→ run `outcome=error`、`error="⚠️ Apply Patch failed"`、receipt `st=error / del=not-started` → **零交付**（08:00 後 Telegram transcript 無出站）。<!-- project: github.com/jyonline0604/website -->
- **根因兩層**：① 主機重開機令閘道停機、錯過 08:15 時段；② **補跑嘅 run 一樣可以撞工具格式錯誤而零交付** —— `apply_patch` 格式錯唔會重試，直接令成個 run error。<!-- project: github.com/jyonline0604/website -->
- **修復**：08:41:49 手動 `openclaw cron run 27d54b55` 補跑 → 08:44:11 `st=ok / del=started`、Telegram direct transcript **08:44:08** 出站「📰 香港簡報 (2026年12月06日) 📊 晨間簡報」→ 交付恢復。<!-- project: github.com/jyonline0604/website -->
- **教訓**：① 閘道復原後「自動補跑」**唔等於**已交付 —— 補跑後必須核對 receipt `delivery_attempt_state` + Telegram transcript 出站 + `delivery_queue_entries` completed+ack；見 `st=error` / `del=not-started` 即刻手動 `openclaw cron run` 再核對。② 根因要分開講**主機關機**（system journal 有活動但 `system boot` 變新）同**閘道崩潰**（stability 檔 + NRestarts + ExecMainStatus）。③ `apply_patch` 格式錯 = 零交付 → 應以**結構**減少犯錯機會（簡報 job 移除 `apply_patch` 權限，改用 exec/write/edit），唔係加文字警告。<!-- project: github.com/jyonline0604/website -->
- **待辦（未做）**：4 個 agentTurn 簡報 job（`27d54b55`／`66957fcc`／`f8b447b6`／`23533480`／`75d65637`）嘅 `payload.toolsAllow` 仍含 `apply_patch` → 理想係移除，並同步改 `scripts/cron-guardian.sh` 模板。⚠️ `cron edit` 會重置未指定欄位，必須帶齊 model／fallbacks／timeout-seconds／tools／message 逐項 diff 核對。<!-- project: github.com/jyonline0604/website -->

### 🔴 #18 - 每日新聞 pipeline 被單一 RSS 源 429 炸斷 + yfinance 缺失（2026-12-06 10:35 已修復）
- **症狀**：`news-backup-cron.sh`（10:10／16:10 system cron）log 顯示「❌ 3 次重試均失敗」；`sitemap.xml`／`feed.xml` 停喺 2026-12-04（`<lastmod>` 12-04、feed `lastBuildDate` 12-04）；`news-data.json` 正常但 sitemap/feed 冇重建。<!-- project: github.com/jyonline0604/website -->
- **根因**：① `update_data.py` 嘅 `fetch_rss()` 撞 CoinDesk RSS 429 → `retry_on_failure` 最後一次 `raise` → 例外昇出 → 成個 script 崩潰 → `generate_sitemap.py`／`generate_rss.py` 根本冇機會行；② `yfinance` 模組長期缺失（1054 次錯誤）→ 股票／期貨／債券報價全部用舊數據。<!-- project: github.com/jyonline0604/website -->
- **修復**：`fetch_rss` 加 `try/except` 逐源隔離；`pip install --break-system-packages yfinance`；手動重跑 `update_data.py` + `generate_sitemap.py` + `generate_rss.py` → 新聞 20 條、財經 8 條、sitemap/feed lastmod 已更新到 2026-12-06。<!-- project: github.com/jyonline0604/website -->
- **教訓**：外部源失敗要逐源隔離；每日數據 job 嘅驗證要連 sitemap/feed lastmod 一齊睇，唔可以淨係睇 JSON 有冇更新。<!-- project: github.com/jyonline0604/website -->

### 🔴 #19 - GitHub Actions update-data 連續 4 次紅 + V7 sync 靜靜漏章（2026-12-06 11:15 已修復）
- **症狀**：`[jyonline0604/website] 每日自動更新數據` runs #441～#444（12-04～12-05）全部 failure，步驟 5「執行更新腳本（含自動重試）」失敗（每 run 51 秒內死）。同時 12-06 11:30 嘅 V7 sync log 顯示 CH2013/2014 已生成 HTML，但 `chapters-data.json` 停喺 num 2012（2004 條），網站只上到 2012 章。<!-- project: github.com/jyonline0604/website -->
- **根因（兩條獨立 bug）**：① `update_data.py` 嘅 `fetch_rss()` 撞 CoinDesk RSS HTTP 429 → `retry_on_failure` 最後一次 `raise` → 例外昇出 → 成個 script 崩潰 → **GitHub Actions 步驟 5 失敗 → 後面「檢查是否有變更」+「提交更新」被 GitHub 自動 skip** → `sitemap.xml`／`feed.xml` 凍結（實測 12-04 之後停更 2 日）。② `dropbox_volume7_sync.py` 用 `encoding='utf-8'` 硬讀 Dropbox txt → CH2015 係 GBK/ANSI 編碼 → `UnicodeDecodeError: 'utf-8' codec can't decode byte 0xa5 in position 11885` → **炸斷成個 `process_batch()`** → state 冇 save、index 冇重建、git 冇 push，但 wrapper 唔理 exit code 照印「✅ Dropbox Volume 7 同步完成」→ **靜靜漏章**。<!-- project: github.com/jyonline0604/website -->
- **修復**：① `update_data.py` 逐源 try/except（單源失敗只略過）+ 財經新聞全部源失敗時保留舊數據（唔會把 `finance-news.json` 清空成 0 條）；workflow 改 `continue-on-error: true` + 後續步驟 `if: always()`（更新腳本真係失敗都照樣重建 sitemap/feed + 提交），最後由新增「結果匯報」步驟決定紅綠；提交前驗證 3 個 JSON 完整；`git pull --rebase --autostash` 避免撞本地每 30 分鐘自動 push；`fetch-depth: 0`；依賴改用 `requirements.txt` + fallback；`timeout-minutes` 10→15。② V7 sync 新增 `read_chapter_text()`（utf-8 → gb18030 → gbk → big5 → replace fallback）+ 逐章 try/except（單章失敗唔炸斷整個 batch）+ 失敗章節如實報數 + 一章都冇成功就 `sys.exit(1)`；wrapper 改用 `PIPESTATUS` 睇真實 exit code。③ `scripts/health_report.sh` 新增「⚙️ GitHub Actions — 近 24h 失敗 run」檢查（`actions/runs?status=failure`），`LOOP_DAILY` 加 `Actions` 維度。<!-- project: github.com/jyonline0604/website -->
- **實測驗證**：① 用 `git show b170c8b7:update_data.py` 重現原始 crash（CoinDesk 429 → Traceback）；修復版實跑 exit 0（AI 新聞 20 條 + 財經 8 條 + 市場數據齊）；模擬「全部源 429」→ `finance-news.json` 仍係 9 條（冇被清空）；用真正推上 origin/main 嘅 workflow 逐個 step 本地模擬 → 更新步驟失敗時後續步驟照跑、壞 JSON 唔會 commit。② 重跑 V7 sync → **6/6 章成功（CH2015-CH2020）**，index 2012 條 max num 2020，線上 `kofhk.com/chapter-2020.html` HTTP 200。<!-- project: github.com/jyonline0604/website -->
- **教訓**：① **CI 上游步驟失敗唔可以令下游「索引／SEO 提交」被 skip** —— 呢個係同 chat-worker 10-28 同一類結構性 bug，今次喺 update-data 重演（house pattern 已定：`continue-on-error` + `if: always()` + 最後結果匯報步驟決定紅綠）。② **外部源失敗要逐源／逐項隔離**，而且「空結果」本身都要防（唔可以將既有資料覆寫成空）。③ **wrapper 唔可以唔睇 exit code 就印「✅ 完成」** —— 呢個係令 12-06 漏章完全冇人發現嘅直接原因。④ **每日健康報告要涵蓋 GitHub Actions**，唔可以淨係查本地 cron（之前 4 次 CI 紅咗都冇人知）。<!-- project: github.com/jyonline0604/website -->

### ℹ️ #19 補充 — GitHub Actions 巡檢要用「最新一次 run」語義，唔係「近 24h 有冇失敗」（2026-12-06 11:39）
- **背景**：#19 加咗 GitHub Actions 檢查後，最初用 `actions/runs?status=failure` + 近 24h 窗口 → 修好咗之後**仍然報舊失敗**（#444 係 12-05 21:03Z 發生，24h 窗口內）→ 22:00 報告會繼續 WARN 個已經修好嘅嘢，令人以為仲未修好。<!-- project: github.com/jyonline0604/website -->
- **修復**：改成逐個 workflow 查 `actions/workflows/{id}/runs?per_page=1`，只睇**最新一次** run：status != completed（仲喺度跑）→ 唔算失敗；conclusion == failure → WARN。咁就反映**當前狀態**，修好後自動轉綠。<!-- project: github.com/jyonline0604/website -->
- **額外加固**：巡檢本身查詢失敗（API 錯誤／token 失效）唔可以靜靜當「冇失敗」報綠 → 改為輸出 `ERR|查詢失敗` 並標 WARN（「巡檢失效 = 盲點」）。<!-- project: github.com/jyonline0604/website -->
- **教訓**：① **狀態類巡檢要反映「當前」而唔係「近段時間發生過」** —— 否則修好之後個警告唔會消失（誤報會訓練人忽略警告）。② **巡檢工具自己失效時要報出嚟**，唔可以靜靜當綠（假綠比冇檢查更危險）。<!-- project: github.com/jyonline0604/website -->

### 🔴 #20 - 中午簡報 12:55 零交付（模型冇出 final text）→ 已用結構性備援送達（2026-12-06 13:17:55）
- **症狀**：`66957fcc` 中午簡報 12:55 輪 receipt `st=ok / del=not-started`（12:55:00→13:03:32），Telegram 12:00 後無出站 → 大肥喵收唔到中午簡報。手動 `openclaw cron run` 補跑（13:10:26→13:13:50）撞 `err=⚠️ Exec failed`，只有失敗通知出站（13:13:52）。
- **根因**：該 run 喺 transcript 內**完全冇 assistant 最終訊息**（只有 12:55:09 嗰條 user 觸發訊息）→ 最終回覆為空 → announce 冇內容可派 → 零交付。屬「模型跑完 tool calls 但冇出 final text」類失敗，與 2026-11-19 中午簡報空回覆同類。
- **修復**：新增 `scripts/midday_briefing_fallback.sh`（結構性備援，**唔經模型**：digest + 網站 + 系統 + cron + Dropbox state + 三倉 git + `[LOOP_STATUS: OK]`），用一次性 cron job（`--command` + `--announce --channel telegram --to 5344443732`）派送 → **13:17:55 Telegram 出站、delivery queue completed+ack**。
- **教訓**：① 交付核對要三樣一齊睇：receipt `delivery_attempt_state` + `delivery_queue_entries` completed/ack + Telegram transcript 出站（單獨一個唔夠）。② 簡報類 agentTurn job 必須有**唔經模型**嘅備援派送路徑，因為模型層任何一環出事都會零交付，而手動 `cron run` 補跑都可能再失敗。③ `cron add --at ... --command ... --announce --to <chatId>` 係可靠的即時派送手段（command payload 唔會 tool fail）。

### 🔴 #20 - 簡報直接貼 raw JSON 落 Telegram + 中午簡報零交付（2026-12-06 18:15 已修復並實測）
- **症狀**：① 用戶 18:02 收到兩條超長訊息（#23716／#23717），內容係 **`openclaw cron list --json` 嘅 39KB / 771 行 raw JSON 原文**（開頭仲有個孤零零嘅 `200` = curl HTTP code，證明係同一條 exec 嘅 stdout 被原封不動貼落報告）。② 13:13 中午簡報 job 報 `Automation failed`，`error_text=⚠️ Exec failed`（dur=204.728s，`delivery=not-started`）。③ 12:55 嗰輪更隱蔽：`status=ok` 但 `delivery=not-started`（dur=512.296s）—— **model 冇出 final text**，runtime 當 silent 靜靜 suppress。<!-- project: github.com/jyonline0604/website -->
- **根因**：① 三個簡報 job 嘅 message **從來冇明文禁止「貼指令原始輸出」** → 模型有自由裁量權就會貼 raw output；而且 `openclaw cron list --json` 有 39KB / 771 行（9 個 job 各自帶完整 payload message，同一 job 仲重複出現）→ 一次貼出嚟就爆。② **冇一個「已解析好、可直接用」嘅資料來源** → 模型自然會貼 raw。③ 中午簡報 prompt 用 `python3 -c '...'` 嵌套引號收集資料（job message 自己嘅註解都寫咗「2026-11-19 就係咁死」），加上 512 秒長 run → exec 撞工具格式/超時 → 零 final text。④ 結構性備援 `midday_briefing_fallback.sh` 都用 `openclaw cron list` 表格模式 `cut -c1-150` 截斷 → 每行仍係 150 字表格殘渣，同樣不可讀。<!-- project: github.com/jyonline0604/website -->
- **修復**：① 新增 `scripts/briefing_collect.sh` —— 內建解析 cron（去重 + 一行一 job：時間／名／errs／last status）、Dropbox V5/V6/V7 最後批次、三倉 git、線上 vs 本地章節數、系統資源；**輸出 1661 bytes 全部可讀**（對比 raw JSON 39702 bytes / 771 行）。② 三個簡報 job（`27d54b55`／`66957fcc`／`f8b447b6`）message 改用 collector，並加「絕對唔可以貼 raw 輸出」明文禁令（列明 ❌ 唔准出現 JSON 片段、✅ cron 只寫一行一句）。③ `toolsAllow` **移除 `apply_patch`**（#17 結構性待辦：apply_patch 格式錯會令成個 run 直接 error 零交付）。④ `scripts/cron-guardian.sh` 模板同步（已用程式驗證 **template == live job message 完全一致**，避免下次重建還原舊 prompt）。⑤ `midday_briefing_fallback.sh` 嘅 cron 段落改用 collector 摘要。<!-- project: github.com/jyonline0604/website -->
- **實測驗證**：`openclaw cron edit` 後逐項 diff → model／fallbacks／timeoutSeconds／schedule／delivery／sessionTarget／agentId／enabled **全部 SAME**，只有 message 同 toolsAllow 變更（冇意外欄位被重置，符合已知陷阱）；`bash -n cron-guardian.sh` 通過；手動 `openclaw cron run 66957fcc` 實跑 → **dur=51.244s（vs 之前 512s）、status=ok、delivery=started**，Telegram transcript 18:17:41 出站**乾淨可讀**（一行一 job 摘要，零 JSON）。<!-- project: github.com/jyonline0604/website -->
- **教訓**：① **資料收集要「先喺 script 層解析好」** —— 唔好叫模型自己去消化 39KB raw JSON 再整理，模型會直接貼落報告；正確做法係提供一個已解析、可直接用嘅輸出。② **prompt 裡要有明文禁令**，但禁令嘅效力遠遠唔及「根本冇機會犯錯嘅結構」—— 兩者都要做。③ **「status=ok」唔等於「已交付」** —— 12:55 嗰輪 status=ok 但 delivery=not-started（silent）；每次核對簡報必須睇 `delivery_attempt_state` + Telegram transcript 出站，唔可以淨係睇 status。④ 改 live cron job 必須**同步改 guardian 模板**（並用程式驗證兩者一致），否則下次重建會還原舊 prompt。<!-- project: github.com/jyonline0604/website -->

### ✅ #21 - V7 完整性審計：全部章節已上網（CH2000-2007 源頭冇）＋ 修「假失敗」exit code（2026-12-09 18:04 已修）
- **觸發**：12-09 中午／傍晚簡報報「Volume 7 同步失敗（exit=1），需手動跟進」，用戶要求核實 V7 有冇完成所有上傳。<!-- project: github.com/jyonline0604/website -->
- **審計結果（V7 冇漏章 ✅）**：直接掃 Dropbox V7 → **282 個檔案，CH1741-CH2030，282 個唯一 ch_num，內部 gap 只有 1999→2008**。三方比對（Dropbox vs 本地 chapter-*.html vs assets/chapters-data.json vs synced_to_site）：**282/282 全部已上網、全部已入 index、synced_to_site 涵蓋 282/282，HTML 缺失 = 無、index 缺失 = 無**。網站 HTML 總數 2022（CH1-2030），其中 CH1-CH1740 屬 V5/V6/早期，**冇任何 > CH2030 嘅殘留**。**CH2000-2007 唔係漏上傳，而係 Dropbox 源頭就冇呢 8 個檔**（檔名由「第一千九百九十九章 金色之門」直接跳去「第二千零八章 永恆之門」）→ 屬源頭缺檔，唔係同步 bug。CH2013/2014 已上網（HTML ✅ index ✅ synced ✅），只係 `processed` state 冇記錄（當年 12-06 批次中途 crash 前已生成 HTML，但 state 冇 save → 造成 processed 編號 gap 2012→2015，**內容無損失**）。<!-- project: github.com/jyonline0604/website -->
- **同時發現並修好「假失敗」bug（我自己 12-06 改出嚟嘅）**：`dropbox_volume7_sync.py` 嘅 `__main__` 原本（12-06 修 encoding crash 嗰陣）寫成 `if _n == 0: sys.exit(1)`，但 `process_batch()` 嘅 `return 0` **同時代表三種語義**：①「所有章節都已處理」②「今日已達每日上限」③「批次跑完但 0 章成功」。①②係**成功**，③先係失敗 → **V7 全部做晒之後，每一輪都被當成「失敗」（exit=1）→ wrapper 印「❌ 同步失敗」→ 簡報同 health report 每日誤報 Dropbox ⚠️**（12-09 11:30 就係咁）。**修復**：改用明確狀態碼 —— `return 0, "all_done"` / `return 0, "daily_limit"` / `return success_count, "batch"`，`__main__` 只喺 `_n == 0 and _why not in ("all_done","daily_limit")` 時先 exit 1，並為兩種成功狀態印明確訊息。<!-- project: github.com/jyonline0604/website -->
- **實測**：修完實跑 V7 sync → 「✅ 所有章節都已處理！ / ℹ️ 所有章節已處理，冇新章節需要上傳（正常狀態）」+ wrapper **exit 0** + 「✅ Dropbox Volume 7 同步完成」（修正前係 exit=1 + 「❌ 同步失敗」）。<!-- project: github.com/jyonline0604/website -->
- **教訓**：① **exit code 唔可以有多過一個 return 0 語義** —— 一個數字代表唔到「成功」同「成功但冇嘢做」嘅分別，就會製造假警報（我 12-06 為咗修「crash 當成功」而加嘅判斷，反而製造咗新嘅假失敗）。**用 tuple 帶明確 reason** 唔好淨係靠數字。② **「失敗」提示一定要問清楚係邊個層面失敗**：今次係「源頭冇檔」而唔係「同步漏章」，兩者處理方式完全唔同；審計要由 authoritative source（直接掃 Dropbox）開始，唔可以只睇 state（state 嘅 gap 有時係 crash 前嘅歷史遺留，內容其實已在網站上）。③ 每日健康報告報 ⚠️ 時，要分辨「真故障」同「口徑 bug」。<!-- project: github.com/jyonline0604/website -->

### 🔴 #22 - 「兩千」寫法 + BOM 令 V7 漏上傳 CH2000-2007（2026-12-09 18:16 已修復並補傳）
- **觸發**：12-09 我審計 V7 後報告「CH2000-2007 係 Dropbox 源頭冇」，**大肥喵直接俾咗 Dropbox V7 folder 截圖**，證實第兩千零四章 風雨欲來.txt、第二千章 永恆回眸.txt 等**確實喺 folder 內** → 我嘅審計結論錯，必須查清。<!-- project: github.com/jyonline0604/website -->
- **根因（三個 bug 疊加，全部係靜靜失敗）**：① **正則字元集漏咗「兩」**：`re.match(r'第([零一二三四五六七八九十百千萬\d]+)章...')` 唔接受「兩」→ CH2000-2007 嘅檔名用**「第兩千章」「第兩千零一章」**（係「兩」唔係「二」）→ 8 個檔全部 match 唔到 → `continue` 靜靜跳過 → **永遠唔會上傳**。② **`CN_NUM_MAP` 漏咗「兩」**：即使正則 match 到，`cn_to_arabic('兩千')` 會當未知字跳過 → 得 1000（應為 2000）。③ **UTF-8 BOM**：實測 CH2000 嘅 txt 有 BOM（`\xef\xbb\xbf`）→ 第一行變成 `'\ufeff第兩千章 永恆回眸'` → `extract_title_from_content` 完全 match 唔到 → **標題變 None** → 頁面 title 變「第2000章 · None」。<!-- project: github.com/jyonline0604/website -->
- **修復**：V2/V3/V5/V6/V7 **五個 sync script 一併修**（正則加「兩」×3 處／`CN_NUM_MAP` 加 `'兩': 2`／讀檔改 `utf-8-sig` 或 `.lstrip('\ufeff')`）；V7 新增 `title_from_filename()` fallback + batch loop 接上（保證檔名有標題就一定攞得到）。<!-- project: github.com/jyonline0604/website -->
- **補傳實測**：CH2000-2007 八章全部下載、生成、HTML 驗證通過、標題正確（永恆回眸／永恆之上／群星悟道／暗流湧動／風雨欲來／裂縫修補／歸來／序幕），prev/next 連結正確；`chapters-data.json` 由 2022 → **2030 條、零空標題**（用 `git show HEAD:assets/chapters-data.json` 還原舊標題再增量加入，避免自己重建 index 令舊章標題變空）。重掃 Dropbox V7 → **290 章 CH1741-CH2030、編號 gap = 無**；V5/V6 重掃亦 270/280 章、gap 無（範圍未用到「兩千」寫法）。<!-- project: github.com/jyonline0604/website -->
- **教訓**：① **中文數字唔止一種寫法**（「二千」／「兩千」）—— 任何解析中文數字嘅正則／映射表都必須覆蓋異體字（兩／俩、廿、卅），唔可以只諗「標準」寫法。② **`continue` 靜靜跳過係最陰險嘅失敗模式** —— parse 失敗嘅檔案被跳過，log 唔會報錯，狀態表只會顯示「數量少咗」，唔會話「有檔案漏咗」；**掃描時一定要統計「parse 失敗」嘅數量並主動 alarm**（今次如果 scan 印出「parse 失敗 8 個」就一早見到）。③ **審計結論要接受用戶反證** —— 我用 state 檔推斷出「源頭冇」，但用戶一張截圖就推翻咗；**authoritative source 係原始檔案列表，而唔係我嘅推斷**。④ **自己重建 index 有風險**：我第一次用「掃本地 HTML 抽標題」重建，令 79 個舊章標題變空 → 改用 `git show HEAD:` 還原 + 增量加入先啱。<!-- project: github.com/jyonline0604/website -->

### ✅ #23 - 第七卷完成 → 第八卷接續（2026-12-09 18:26 已建立並實跑成功）
- **指令**：大肥喵指示「VOL7 已經完成，那麼明天開始上傳 VOL8 的章節」。<!-- project: github.com/jyonline0604/website -->
- **Dropbox 源頭核實**：`/萬古塵埃/第八卷` 存在，**300 個 .txt，CH2031-CH2330，300 個唯一 ch_num，編號零 gap**（另有 46 個 `.tmp` 殘留檔，用「第兩千…章」寫法，會被 `.tmp` 規則正確跳過）。**最低章 CH2031 完美接續 V7 尾章 CH2030**（無重疊、無缺口）。全卷掃描（V5/V6/V7/V8）確認：V5 270 章、V6 280 章、V7 290 章、V8 300 章，**全部零 gap、零 parse 失敗**。<!-- project: github.com/jyonline0604/website -->
- **建立內容**：① `scripts/dropbox_volume8_sync.py`（由 V7 script 複製並改常數：`STATE_FILE=volume8_state.json`、`DROPBOX_BASE=/萬古塵埃/第八卷`、`V8_START_CHAPTER=2031`、`DAILY_COUNT_FILE=volume8_daily_count.json`、function 名 `scan_dropbox_volume8`；**V7 嘅全部修復一併繼承**：「兩」字正則／`CN_NUM_MAP`、BOM 去除、`title_from_filename` fallback、parse 失敗報警、exit code 語義區分 `return 0,"all_done"`／`"daily_limit"`／`success_count,"batch"`）；② `scripts/dropbox-volume8-daily-sync.sh`（wrapper，含 `set -o pipefail` + `PIPESTATUS` 真實 exit code + flock 序列化）。<!-- project: github.com/jyonline0604/website -->
- **排程**：system cron 加 `0 12 * * *`（V5/V6 11:00、V7 11:30 之後，避開 token 刷新同 git push 競態）；**V7 排程註釋退役**（V7 已完成，script 保留做完整性審計，guardian 唔會加返 —— 同步更新 `cron-guardian.sh` 嘅 `SYSTEM_TASKS` 同 `DROPBOX_CRON` 表，V7 移出守護名單、V8 加入）。<!-- project: github.com/jyonline0604/website -->
- **簡報／健康報告同步改 V5/V6/V8**：`scripts/briefing_collect.sh`、`scripts/midday_briefing_fallback.sh` 嘅 loop 由 `5 6 7` 改 `5 6 8`；三個簡報 cron job（`27d54b55`／`66957fcc`／`f8b447b6`）message 同 guardian 模板同步（已用程式驗證 **template == live job message 完全一致**），collector 說明同 system cron 清單都更新（V8 12:00、V7 已完成、V4 已退役）。<!-- project: github.com/jyonline0604/website -->
- **實跑驗證（唔等排程，直接手動跑）**：2026-12-09 18:26 實跑 V8 sync → **✅ 6/6 章成功（CH2031-CH2036：星海初航／星辰之歌／光音之都／天籟盛會／萬法殊途／告別光音）**，HTML 驗證通過、prev/next 連結正確、`chapters-data.json` 2036 條零空標題、連結檢查通過、**GitHub 推送成功**；線上 `chapters-data.json` 已見 CH2031-2036，**線上 2036 章**。<!-- project: github.com/jyonline0604/website -->
- **教訓**：① **開新卷前一定要先掃源頭核實**（檔案數／編號範圍／唯一性／gap／同上一卷接續）—— 唔可以假設「上一卷完咗就等於新卷格式一樣」。② **新 script 要由最新、最經修訂嘅版本複製**（V7 經過 12-06 encoding 修復、12-09 exit code 歧義修復、「兩」+BOM 修復），唔可以由舊版本複製 —— 咁就係將已知 bug 抄埋落新卷。③ **cron 退役要同步改 guardian 模板**（V7 由守護名單移出 + crontab 註釋），否則 guardian 會自動加返。④ **新卷首次上線要手動實跑一次**，唔好淨係等排程 —— 咁可以即刻驗證 script 常數、狀態檔、index 重建、git push 全條鏈路。<!-- project: github.com/jyonline0604/website -->
