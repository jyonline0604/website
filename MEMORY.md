# MEMORY.md - 小肥喵的長期記憶（v2 精簡版 2026-09-06）

> 舊版 44k chars 已存檔：git history + Second-brain/Max-backup 2026-09-06 快照；詳細事件日誌喺 `memory/YYYY-MM-DD.md`

## 身份
- 我：**小肥喵** 🐱 | 創造者：**大肥喵** | 中文（廣東話）溝通 | Asia/Hong_Kong

## 🔑 系統配置
- GitHub：`jyonline0604/website`（小說網站 kofhk.com）、`Second-brain`、`Max-backup`（雙備份倉）
- 記憶備份：`scripts/backup-memory.sh` 08:00/20:00；密碼 `.backup-pass`；解密 `openssl enc -aes-256-cbc -d -pbkdf2 -pass file:.backup-pass`
- 🔴 Cron script 必須 set PATH（`/home/openclaw/.npm-global/bin:...`）
- 🔴 檢查 cron 用 exec 跑 `openclaw cron list --json` / `crontab -l`，**勿用 cron tool**（isolated scoping 會誤判 jobs 消失）
- automations tool update 會被 account policy 擋 → 用 CLI `openclaw cron edit`
- polkit 允許 openclaw user 直接 systemctl disable/stop（唔使 sudo）
- Memory search：FTS-only（Gemini embedding free tier RPM 太低，2026-07-16 已棄用）

## 🤖 模型策略（2026-10-21 三次遷移 → MiniMax-M3.1-Flash）
- Primary：**minimax/MiniMax-M3.1-Flash**（2026-10-21；舊 id `MiniMax-M3` 已改名，job 覆寫舊 id 會被 `modelPolicy.allow` 直接拒絕成個 job）<!-- project: github.com/jyonline0604/website -->
- Fallback chain（2026-11-13 重整，4 個 OpenRouter `:free`，全部實測 chat/completions 200 有文字回應、已綁 `@openrouter:default`）：`openrouter/nvidia/nemotron-3-nano-omni-30b-a3b-reasoning:free` → `openrouter/nvidia/nemotron-3-ultra-550b-a55b:free` → `openrouter/cohere/north-mini-code:free` → `openrouter/recursive/flint-v1.0:free`<!-- project: github.com/jyonline0604/website -->
- ⚠️ 2026-11-13：`openrouter/poolside/laguna-s-2.1:free` 已被 OpenRouter 下架（實測 HTTP 404 "no longer available on OpenRouter: no provider server"）→ 已由 6 個位清走：defaults.model.fallbacks / defaults.modelPolicy.allow / entries.main.modelPolicy.allow / defaults.models / 6 個 job payload.fallbacks / `scripts/cron-guardian.sh` 模板<!-- project: github.com/jyonline0604/website -->
- ⚠️ 2026-11-13：**isolated agentTurn job 嘅 primary 同 fallback 鏈必須同一 provider + 同一 `@profile`** —— OpenClaw 2026.11 會為每個 job 記錄 inference account，runtime `assertCandidate()` 直接比較 `provider !== binding.provider` 就 throw「Automation candidate is incompatible with its recorded inference account and route」，跨 provider fallback 會被逐一拒絕 → 「有 fallback」其實等於冇 fallback<!-- project: github.com/jyonline0604/website -->
- ⚠️ 2026-11-13：`openclaw cron edit --clear-model` **唔會**清走已記錄嘅 inferenceBinding（實測 binding 仍然在）；要改 provider 必須用 `cron edit --model <provider/model>@<profile>` 重新綁定<!-- project: github.com/jyonline0604/website -->
- 🔑 2026-11-13：7 個 isolated agentTurn job（簡報×3、Audio Sync、Version Check、健康報告、Memory Dreaming）已改用 **OpenRouter free primary + 同 provider 3 層 fallback**（binding.provider=openrouter / openrouter:default）→ provider 層故障唔會再連鎖殺死全部 job；session / 心跳 lane 維持 minimax primary（該 lane 冇 binding，可以跨 provider fallback）<!-- project: github.com/jyonline0604/website -->
- 🔎 2026-11-13 MiniMax 餘額實況：00:04–17:55 全部 402 `insufficient_balance_error`（76 次），但 **18:07 起 gateway 已可正常跑 minimax**（探針 job status=ok provider=minimax）→ 係**賬戶層面限額／餘額窗口**，唔係 key 問題。實測：`minimax:cn`（尾碼 oRDk）直連 API max_tokens 16→131072、context 200k tokens、stream on/off **全部 200 有回應**；`minimax:default`（尾碼 6SyE）反而 401 invalid api key → live key 係 `minimax:cn`<!-- project: github.com/jyonline0604/website -->
- 💡 2026-11-13：同 provider 內其實仲有可用 minimax model（實測 200）：`MiniMax-M3.1-Flash` / `MiniMax-M3` / `MiniMax-M2.7` / `MiniMax-M2.7-highspeed` / `MiniMax-M2.5` / `MiniMax-M2.5-highspeed`（`MiniMax-M2.1` / `MiniMax-M1` 已 404 退役）→ 日後若要改用 minimax 做 job primary，fallback 可以留喺**同一 provider**（跨 provider 會被 assertCandidate 拒絕）<!-- project: github.com/jyonline0604/website -->
- ⚠️ 2026-10-28：`openrouter/minimax/minimax-m3.1-flash:free` 已於 **2026-10-22 結束 free 試用期並被 OpenRouter 移除**（API 回 404）→ 舊 fallback 鏈第一棒係死鏈；已連同 6 個 cron job override + `cron-guardian.sh` 一齊換新<!-- project: github.com/jyonline0604/website -->
- ⚠️ 2026-10-28：`:free` 唔等於一定 call 得到 — `liquid/lfm-2.5-2.6b:free`/`poolside/laguna-xs-2.1:free`/`xingchen-agi/xing4.0-29b-a4b:free` 429、`thinkingmachines/inkling:free` 403（只准 agentic harness）；fallback 鏈要定期用真 chat/completions 實測，唔好淨係睇 `/api/v1/models` catalog<!-- project: github.com/jyonline0604/website -->
- ❌ zai/glm-5.3-flash：配額爆 + 10-14 起 429 餘額空；10-21 大肥喵確認**暫時唔會再充值** → 唔可以做 fallback
- ❌ deepseek：billing 空；10-21 大肥喵確認**暫時唔會再充值** → 唔可以做 fallback
- ❌ google/gemini：geo-block（400 User location not supported），呢部機永久不可用 → 已由 fallback 鏈移除
- 🔑 2026-10-21 已把 zai + deepseek 從 `agents.*.modelPolicy.allow` 同全部 job fallback 鏈**完全移除**（留低只會拖慢 + 撞 429/401）
- ✅ 2026-10-21 新增 `scripts/cron_model_guard.py`：自動比對每個 job payload.model vs `modelPolicy.allow`，違規就自動改返 primary（舊 guardian 只查 exists+enabled，所以 4 連敗都睇唔出）<!-- project: github.com/jyonline0604/website -->
- ⚠️ 2026-10-28 chat-worker 索引凍結根因：GitHub Actions 部署步驟一失敗，後面「提交索引」會被**自動 skip**（要 `if: always()`），而原本用 `git diff` 判斷需唔需要部署 → 索引一提交就永遠唔再部署，worker 索引停喺 CH1776；已改用 SHA-256 marker 檔（部署成功先更新）+ deploy 3 次重試 + `continue-on-error`<!-- project: github.com/jyonline0604/website -->
- ⚠️ 2026-10-28 GitHub API 認證：同一 token 用 Bearer → 401，用 basic auth（`curl -u "x-access-token:TOKEN"`）→ 200；job log 必須 basic auth 先攞到<!-- project: github.com/jyonline0604/website -->
- ⚠️ 2026-10-26 pages 部署失敗係 GitHub 側暫時性 OIDC `Failed to get ID Token: Request timeout`，之後 20+ 次 pages run 全綠 → 唔使改 workflow<!-- project: github.com/jyonline0604/website -->
- ⚠️ 2026-10-21 教訓：job timeoutSeconds 600 對「多 exec + 長報告」job 唔夠（跑足 600s 撞 model-call-started timeout）→ 簡報類已放寬 1200s、Audio Sync 1800s
- ⚠️ 2026-11-08 教訓：早上簡報 08:15 job timeoutSeconds 1200s 唔夠（08:15 輪跑足 1203.771s 撞 model-call-started timeout → 報告寫好但 announce 未送達，08:35 scheduler 補跑）；已放寬至 1800s<!-- project: github.com/jyonline0604/website -->
- OpenRouter ✅ 09-06 晚已換新 key（env=sk-or-…54d01850，profiles=…19d56957 不同步）；日後用 `scripts/update-openrouter-key.sh` 輪換
- `scripts/ai_multimodel.py`：call_zai() → call_zai_glm 仍保留作 ZAI 探針；fallback 鏈已加 minimax-M3 entry
- 心跳/大 session 要防 context 脹爆（agent:main:main 曾脹到 445k/200k 即死，定期 reset）
- ⚠️ cron-guardian 09-12 patch：5 處 `--model "zai/glm-5.3-flash"` → `minimax/MiniMax-M3`，fallback 第一位 `zai/glm-5.3,` 已移除（避免 rebuild 反轉）— commit 111e7011b
- heartbeat-main 09-12 仲有 4 consecutive errors（舊 zai 殘留），今晚下次成功會自動清
- ⚠️ 2026-09-16 finance-data fix（commit `6f3d2066b`）：crypto 加 CoinPaprika Tier 3 fallback + retry/backoff helper；commodities 加 Stooq.com Tier 2 fallback；全部 4 個 fallback path 統一加 `is_fallback: True` 標記
- ⚠️ 2026-09-16 Volume 5 ✅ 完成（270 章 CH1191-1460），Volume 6 已 start（6/280 章 CH1461-1466，2026-09-16 首批 sync 完），預計 ~46 日
- ⚠️ 2026-09-16 Dropbox token auto-renew（commit `4f30c6241`）：`scripts/renew-dropbox-token.sh` + `renew_dropbox_token.py`（3次 retry+backoff，4hr→3hr cron buffer）；system cron `0 */3 * * *` 已加，09-11 過期慘劇唔會重演
- ⚠️ 2026-09-19 OpenClaw 升級 2026.9.2 → 2026.9.5（需要 Node ≥24.16）：Node v22.23.2 唔得，nvm install Node 24.21.0 + `nvm use --delete-prefix`；刪 `/home/openclaw/.openclaw/tmp/agent-cli/openclaw`（self-contained binary 搶 PATH priority）；heartbeat-main framework bug（agent-runner-failure 67 errors）應該已 fix，下次 cron run 確認
- ⚠️ 2026-10-31 OpenClaw 升級 2026.10.5 → 2026.10.9 (8b18b55)：升級裝到新 nvm node 目錄（v24.22.2），**舊 install（v24.21.0 = 2026.10.5）唔會自動移除** → 硬編碼 nvm node 路徑嘅腳本會讀到舊 CLI，版本檢查報假「有新版」。已把 5 個腳本（版本檢查/更新/簡報/guardian）改成動態解析（`sort -V -r` 揀有 `bin/openclaw` 嘅最新 node 目錄）<!-- project: github.com/jyonline0604/website -->
- ⚠️ 2026-11-12 GitHub Pages build 失敗（run #18536 / sha 8b880a7）根因係 **GitHub 側重大事故**（status.github.com: Actions+Pages+Copilot critical，11-11 20:48→21:21 UTC），upload-artifact 收到 HTML 錯誤頁而唔係 JSON → 唔關 repo 事；job log 要用 **basic auth** 先攞到（Bearer → 401）<!-- project: github.com/jyonline0604/website -->
- ℹ️ 2026-11-19 GitHub「60 日無活動自動停用 scheduled workflow」規則：只影響**排程觸發**嘅 workflow。我哋 website repo 有 3 個 scheduled workflow（每日自動更新數據、每週巴士路線數據、chat-worker 章節索引），靠 system cron 每日 push 保持 repo 活躍（今日 pushed_at 2026-11-19）→ 60 日倒數會重置，唔會被停用；email 提及嘅 `jyonline0604/MoonTV` 係另一個 repo（samqin123/MoonTV 嘅 fork，最後 push 2026-02-05、286 日無活動）嘅事，同網站完全無關（本機無 clone/容器/cron/nginx 引用）<!-- project: github.com/jyonline0604/website -->
- ⚠️ 2026-11-19 **MoonTV（`jyonline0604/MoonTV` = itv.kofhk.com 背後個 app）** 收到 GitHub email 警告「Upstream Sync 將被停用」。根因 = fork 最後 push 2026-02-05 → **286 日無活動**，GitHub 60 日規則會自動停用 scheduled workflow（只影響排程觸發，push 觸發嘅 `Build & Push Docker image` 唔受影響）。當時 Upstream Sync 仍 active（每 6 小時 `cron: 0 */6 * * *`，最近 3 次 run 全 success）<!-- project: github.com/jyonline0604/website -->
- 🔧 2026-11-19 已加 `scripts/moontv_keepalive.py` + crontab 每日 06:47 巡檢：偵測到 ≥45 日無 push 就用 Git Data API 推**空 commit**（tree 不變 → 零檔案改動、不觸發 Docker build、無 merge 衝突）重置 60 日倒數；workflow 被停用就自動 re-enable；有寫入權限就自動做、冇就發 Telegram 通知 + 手動步驟。**目前本機 PAT 對 MoonTV 只有讀權限**（GET 200 / POST 403 `Resource not accessible by personal access token`），自動修復暫未生效，需 MoonTV 寫入權限 token<!-- project: github.com/jyonline0604/website -->
- ⚠️ 2026-11-19 發現 fork 個 `sync.yml` 指向 `senshinya/MoonTV`（442 stars、2025-08 停更）而**唔係** GitHub parent `samqin123/MoonTV`（2146 stars）—— 就算 Upstream Sync 唔被停，都可能同步錯上游。惟 fork main sha 目前 == samqin123 main sha（`c0bba763`），暫無內容落差<!-- project: github.com/jyonline0604/website -->
- ⚠️ 2026-11-19 教訓：GitHub scheduled workflow 60 日停用規則只計 **scheduled** 觸發；保持 repo 活躍嘅最低成本手段係推空 commit（tree 不變），唔好亂改檔案。fine-grained PAT 嘅寫入權限係 **per repo + per permission type** 授權，GET 200 唔代表 POST 有權<!-- project: github.com/jyonline0604/website -->
- ✅ 2026-11-19 16:05-16:37 **MoonTV 已實測保護完成**：watchdog 用新 token 自動推空 commit `565815bb39`（changed files=0）→ `pushed_at` 回到 2026-11-19T08:36:47Z（0 日前，60 日倒數已重置）；同時**修正咗 fork 個 sync.yml 指向錯上游**（`senshinya/MoonTV` → `samqin123/MoonTV`，前者在 2025-08 就停更且同 parent 無共同祖先，後者係真 parent 2146 stars）→ Upstream Sync 往後會同步到真正上游；測試殘留 ref `zz-token-test` 已清走（branch 只剩 main）；itv.kofhk.com 307→/login、kofhk.com 200、章節 1914 全部正常<!-- project: github.com/jyonline0604/website -->
- ✅ 2026-11-12 Pages 加固：(1) untrack `graphify-out/` + `.dropbox-sync/downloaded/`（唔係網站內容）→ 追蹤檔案 6230→2574、artifact 102MB→59MB，減少 upload/deploy timeout 機會；(2) 新增 `scripts/pages_deploy_recovery.py` + crontab 每小時 :25，偵測 Pages build 失敗自動 rerun（護欄：只 rerun head_sha == origin/main HEAD、線上章節 < 本地、每 run 最多 2 次）；commit `7c01a9463` 已 push，新 build #18564 success<!-- project: github.com/jyonline0604/website -->
- ⚠️ 2026-11-12 教訓：Pages workflow 係 GitHub 自動生成（dynamic/pages/...），改唔到；且 `/actions/workflows/<name>/runs` 對佢會 404，要用通用 `/actions/runs` + name 篩選<!-- project: github.com/jyonline0604/website -->
- ⚠️ 2026-10-31 教訓：升級後唔好淨係睇 `/status`，要三方對照（gateway 進程實際 node + systemd ExecStart/PATH + 腳本硬編碼路徑）；nvm 唔會自動清舊 install 目錄，腳本唔好硬編碼 node 版本號<!-- project: github.com/jyonline0604/website -->
- ⚠️ 2026-10-31 logrotate 長期失敗兩層根因：(1) `/etc/logrotate.d/cloud-init` + `cloud-init-base` 內容相同（兩個 dpkg 套件各擁一個）→ `duplicate log entry` 令**成個 config 讀取中斷**、所有 log 唔輪轉 → 用 `dpkg-divert --local --rename --add --divert <目錄外>` 修（唔好 rm）；(2) Ubuntu 預設 `logrotate.service` 有 `ConditionACPower=true`，部機電池供電（ADP1 online=0）→ 每日 timer 都 skip → drop-in `/etc/systemd/system/logrotate.service.d/override.conf` 寫 `[Unit] ConditionACPower=` 取消<!-- project: github.com/jyonline0604/website -->
- ⚠️ 2026-10-31 教訓：`logrotate` 實際路徑係 `/usr/sbin/logrotate`（exec 環境冇 `/usr/sbin` → command not found 被 grep 食咗，睇落好似冇 duplicate）<!-- project: github.com/jyonline0604/website -->

## 📚 《萬古塵埃》（主小說，3000章/10卷）
| 卷 | 章節 | 境界 | 狀態 |
|---|---|---|---|
| 1 | 1-500 | 感氣→元嬰 | ✅ |
| 2 | 501-675 | 化物 | ✅ |
| 3 | 676-925 | 歸真 | ✅ |
| 4 | 926-1190 | 嬰變九轉 | ✅ |
| 5 | 1191-1460 | 悟天 | ✅（2026-09-16 完成，270 章） |
| 6 | 1461-1740 | 掌命 | 🔄 進行中（6/280 章，09-16 start） |
| 7-10 | 1741-3000 | 破虛→永恆 | 待開始 |

- 境界系統 v2：感氣→聚元→築基→煉魂→凝神→元嬰→化物→歸真→嬰變→悟天→掌命→破虛→造界→超脫→永恆（每境8小階）；文檔 `docs/CULTIVATION_SYSTEM.md`
- 同步機制：Dropbox 攞稿 → 簡轉繁 → HTML（chapter-template.html）→ 驗證 → 更新網站 → 推 GitHub；Vol6 每日 11:00，6章/批（state.json: `.dropbox-sync/volume6_state.json`）
- 生成規則：章節標題唯一、日期唔准未來、AV 導航統一
- 《科技修真傳》（舊作）：主角林塵（非林風），第69章；AV 任務已取消（2026-04-25）
- 5000章重寫計劃：研究文本喺 `research/`（完美世界/遮天/仙逆/凡人修仙傳/聖墟，~98MB，未推 GitHub）

## ⏰ 排程總表
| 時間 | 任務 |
|---|---|
| 08:15 / 12:55 / 17:55 | 早上/中午/傍晚簡報 → Telegram 5344443732（OpenClaw cron，zai） |
| 10/16:00 | 財經 + AQHI（system cron）；10:10/16:10 新聞本地後備（news-backup-cron.sh） |
| 09:30 / 21:30 | cron-guardian.sh（檢查 + 重建缺失 jobs） |
| 08:00 / 20:00 | 記憶備份；23:00 自動記憶日誌；03:00 Memory Dreaming Promotion |
| 11:00 | Volume 6 Dropbox 同步（6章/批） |
| 每3hr | Dropbox token auto-renew（`scripts/renew-dropbox-token.sh`，防 token 過期） |
| ~~10:00~~ | Audio Sync **已暫停**（09-06 大肥喵指示，重啟等佢話事） |

- System cron（crontab）有：記憶備份、財經/AQHI、news-backup、cron-guardian、Volume5/6/7、token 續期、自動記憶 —— 呢啲唔會出現喺 OpenClaw cron list，**唔係消失**<!-- project: github.com/jyonline0604/website -->
- ✅ 2026-11-01 大肥喵指令退休：**system cron 簡報軌（`send-briefing.sh` 08:15/17:55）已退役**，每日只保留 OpenClaw cron agent 簡報（08:15/12:55/17:55），每個時段得一條訊息。天氣/交通 digest（`generate-briefing-full-v5.py`，約 978 字 6 秒）已併入 agent 版早上/傍晚簡報（1 次 exec 跑腳本，stdout 貼報告最前）<!-- project: github.com/jyonline0604/website -->
- ⚠️ 2026-11-01 教訓：退休 system cron 條目要改**三個地方** —— crontab（註釋）、guardian `SYSTEM_TASKS`（移除，否則自動加返）、guardian rebuild heredoc（同步，否則重建時回退舊 prompt）；漏第二項 = 條目復活<!-- project: github.com/jyonline0604/website -->
- ⚠️ 2026-11-01 教訓：「雙軌」唔一定係重複 —— 退休前一定要先比對兩軌實際內容，否則會漏咗其中一軌嘅獨有內容（system cron 版嘅天氣 digest 就係 agent 版冇嘅）<!-- project: github.com/jyonline0604/website -->
、news-backup、cron-guardian、Volume5、自動記憶 — 呢啲唔會出現喺 OpenClaw cron list，**唔係消失**

## ⚠️ 已知狀態
- Twitter automation：暫停（browser profile 問題）
- Audio Sync：disabled（09-06）
- NordVPN：開機自啟已禁（service+socket disabled，09-06 大肥喵指示）；要用先 `sudo systemctl start nordvpnd`
- Gateway 開機失敗（Legacy workspace setup migration）→ `openclaw doctor --fix`（09-06 已自癒 attested）；crash-loop breaker 會抑制 channel 自啟
- OpenClaw 升級教訓（2026-09-19）：`/home/openclaw/.openclaw/tmp/agent-cli/openclaw` 係 self-contained binary 帶 embedded Node v22.23.2，會搶 PATH priority 阻擋 npm-global 升級；**必須 `rm` 咗先 `openclaw update` 有效**；`~/.npmrc` 嘅 `prefix=` 同 nvm 衝突要用 `nvm use --delete-prefix` 解；systemd gateway service 自動重啟揾 embedded node binary

## 🚫 心跳靜默規則
一切正常 → NO_REPLY / HEARTBEAT_OK；禁止戰績匯報、確認訊息、倒數、待命宣言；只有問題或需要大肥喵行動先發訊息

## 📝 教訓清單（#1-27）
1. Cron script set PATH
2. AI 生成內容必檢查 HTML 結構（拼接問題）
3. 章節生成 ≠ 網站更新 — 首頁/列表一定要同步
4. 備份後要驗證解密
5. 同一任務勿兩個系統同跑
6. 模型切換會失憶；記憶檔係 shared state
7. Main session 開場做 Session Start Report
8. 多模型備用要跨廠商獨立 key
9. handleHash() 跳頁：desc 排序用 floor((total-target)/PER_PAGE)+1
10. 🚨 勿用 `sed -i '/pattern/d'` 刪 minified HTML 行 — 用 targeted replace
11. 🚨 Bulk op 前先 test 1-2 files + 驗證內容
12. 背景圖更換：叫大肥喵標明「home」定「chapter」
13. Hero 設計：::after 漸層、toolbar 透明、70vh+
14. 多腳本更新同一數據會不一致 → 集中 `update_chapter_counts.py`（4 頁面統一）
15. Cron jobs 必須有 fallbacks；OpenRouter ID 唔使 openrouter/ prefix；NVIDIA free tier 最鬆
16. Pipeline filename convention 要一致（-final.mp3 教訓）
17. 冇聲唔代表冇上傳 — 直接 verify R2 public URL
18. 「檢查所有任務」必須實際執行，唔係口頭
19. 唔好問「要幫你 fix 嗎」— 直接修；RSS source 會死要定期驗證
20. API fallback 假數據必須標記 badge；Yahoo v8 用 chartPreviousClose 計 change
21. Fallback 鏈每層定期驗證（CryptoCompare 401 → CoinCap）
22. 外部 API 空回應要有「空數據唔覆蓋舊檔」防護；驗證線上用 cache-bypass（`?t=`）
23. model-call-started hang = provider 問題換 primary；同類 job 一齊加固
24. 通知 token self-healing（config 係 source of truth）
25. GitHub Actions schedule 唔可靠 → 本地後備 cron（idempotent）
26. provider 級故障（billing/geo）= job-level 修復盲區；cron model 兩層（job payload + guardian 模板）都要改
27. 推理模型（glm-5.3-flash）max_tokens 太細會回空 content（reasoning 燒 quota）— 要 reasoning_content fallback
28. 🚨 自動化腳本會 `git reset --hard origin/main` — workspace 修改要即時 commit+push，否則被回滾（cron-guardian.sh 09-06 實例）
29. Gateway restart 有 drain 期（最長 300s）— 驗證 env 載入要等 drain 完成後先準
30. 含 Authorization/Bearer 構造嘅代碼：用 write 寫檔案再執行，唔好 inline（sanitizer 破壞 header → Missing Authentication header 假象）
31. 判定 system cron 有冇行要三路對照：① syslog CRON 行 ② 腳本內部 LOG_FILE ③ 實際送達紀錄（Msg ID）；redirect 目標 log 0 bytes **唔代表腳本冇行**（腳本自己寫 LOG_FILE，stdout 空）
32. logrotate duplicate log entry = /etc/logrotate.d 同一 glob 定義咗兩次（cloud-init 升級多出 cloud-init-base）→ exit 1 + systemd failed；要 root rm 重複檔；只影響 /var/log 輪轉

- 任務前必讀相關 SKILL.md；完成後驗證先發佈；修復後自動執行四步：MEMORY記錄 → SKILL更新(+0.0.1) → 影響檢查 → 同步備份（AGENTS.md 強制）

## 🛡️ Git 安全五層防線
`.gitignore(.token-store)` → pre-commit → pre-push → `scan-git-history.sh` 定期掃 → 記憶檔加密備份
- 機密勿經對話層；GitHub PAT 曝光即刪訊息+重生成；Dropbox token refresh 用 curl 唔好用 requests

## 🎧 音頻系統
- Mosi TTS（韩立 voice，async poll）→ R2 `audio.kofhk.com`（bucket novel-audio）→ inject player → push
- scripts：`audio_sync_pipeline.py` / `upload_audio_r2.py` / `inject_audio_player.py`；Mosi key `.token-store/mosi-api-key.txt`；Dropbox token `.token-store/dropbox-token.txt`
- CSP 要有 `media-src https://audio.kofhk.com`

## 🌐 網站要點（kofhk.com）
- chapters-data.json field 用 `num`；章節計數集中 `update_chapter_counts.py`
- Cloudflare：max-age 單位係秒（7200=2h）；assets 長 cache、HTML bypass；Page Rules 勿混合矛盾指令
- 已有：RSS（feed.xml）、PWA、繼續閱讀（localStorage.lastChapter）、bus-eta.html（DATA.GOV.HK）
- sync 後手動驗證 home.html + 線上 URL（cache-bypass）

## 📚 Skills
- `novel-site-standards`（v2.9.73，網站運維標準）、`novel-av-generator`、`novel-generator`、`novel-manga-generator`
- 位置 `~/.openclaw/skills/`；修復後版本 +0.0.1 並同步 Second-brain + Max-backup
- 研究文檔：`docs/claude-code-architecture.md` 等

## Promoted From Short-Term Memory (2026-09-05)

<!-- openclaw-memory-promotion:memory:claim:e4df97eb8462 -->
- GitHub推送: 代碼已推送 #github #push #code: **時間**: 23:00 [score=0.961 signals=45 recalls=0 avg=0.620 source=memory/2026-09-02.md:37-37] <!-- trigger: github, 推送, 代碼 --> <!-- importance: 10 -->
<!-- openclaw-memory-promotion:memory:claim:0ae310d4731b -->
- 系統修改: 新增功能 #system #modification: - scripts/test2.py [score=0.886 signals=45 recalls=0 avg=0.620 source=memory/2026-09-02.md:13-13] <!-- trigger: scripts/test2.py, 系統, 修改 --> <!-- importance: 9 -->

_最後更新：2026-09-06 14:36 HKT（瘦身版 v2：44k→約12k chars；舊版全文見 git history + 備份倉）_

## 2026-10-21 傍晚簡報日結 — cron 超時自動修復
- 「傍晚簡報 17:55 — 日結」(f8b447b6) 連續 5 次 timeout：prompt 分太多工具呼叫，撞 20 分鐘 scheduler 硬頂。已 `openclaw cron edit --timeout-seconds 0` + 精簡 prompt（單一 exec 批次）。<!-- project: github.com/jyonline0604/website -->
- 教訓：isolated cron job 要限工具呼叫次數；`openclaw cron edit` 支援 --message/--timeout-seconds/--model（`cron update` 唔存在）。<!-- project: github.com/jyonline0604/website -->
- 「每日健康報告 22:00」舊錯誤係 model override `minimax/MiniMax-M3` 不在 modelPolicy allow list；2026-10-21 改為 `minimax/MiniMax-M3.1-Flash`。<!-- project: github.com/jyonline0604/website -->

## 2026-10-21 21:05 每日健康報告 — 全綠 + code-mode exec 教訓
- 巡檢 5 項全綠：網站 200、/ 15%、Mem 可用 2.9Gi、8 個 OpenClaw job errs=0 + system crontab 14 條全在位、三倉 git clean 無未推送。<!-- project: github.com/jyonline0604/website -->
- 自動修復：刪除無引用嘅 `scripts/audio-daily-cron.sh.bak`；保留 `.token-store/dropbox-token.txt.bak`（renew_dropbox_token.py 自動生成嘅安全副本，每次續期重建）。<!-- project: github.com/jyonline0604/website -->
- 教訓：Code Mode exec 要用全域 `exec({command})`，寫 `tools.exec` 會炸 `ReferenceError: tools is not defined`（exec bridge 會隨機喺 code-mode / shell-mode 之間跳）。<!-- project: github.com/jyonline0604/website -->

## 2026-10-21 22:00 每日健康報告 — 根目錄 30 個殘留備份檔清理
- 巡檢 5 項全綠：網站 200（chapters.html / av 頁 404 屬預期，舊小說有聲畫資源已於 1fe190926 刪除）、/ 15%、Mem 可用 2.8Gi、8 個 OpenClaw job errs=0、system crontab 14 條全在位、三倉 git clean。<!-- project: github.com/jyonline0604/website -->
- 自動修復：清理根目錄 30 個 gitignore 殘留檔（`*.html.backup*`、`*.html.backup.YYYYMMDD_HHMMSS`、`*.new-design.backup`、`chapters.html.backup_test`、`audio_sync_output.log`），全部 April 2026 舊檔、零引用、live 對應檔（chapters.html / news.html / news-data.json）完好；用 `gio trash` 可復原。<!-- project: github.com/jyonline0604/website -->
- **保留唔好刪**：`.backup-pass`（記憶備份 openssl 加密密碼，scripts/backup-memory.sh + daily_backup.py 依賴）、`.token-store/dropbox-token.txt.bak`（renew_dropbox_token.py 自動生成嘅安全副本）、`av-novels.html.broken.20260420_142301`（git 已追蹤）。<!-- project: github.com/jyonline0604/website -->
- 教訓：清理前一定要 grep 引用 + `git ls-files --error-unmatch` 判斷係 tracked 與否；`.backup-pass` 睇落似 marker file 但係功能性密碼檔，亂刪會令記憶備份全廢。<!-- project: github.com/jyonline0604/website -->

## 2026-10-22 12:55 中午簡報 — Dropbox 三卷同步 token 競態 + 記憶備份 push 撞車（已自動修復）
- 症狀：11:00 三個 Dropbox job 同時跑，Volume 4 報 `Dropbox token file is empty or missing`、Volume 6 報 `BadInputException: OAuth2 access token ... must be set`（中斷，積壓 57 章）、Volume 5 成功；`logs/memory-backup.log` 同時出現 `remote rejected main -> main (cannot lock ref 'refs/heads/main')`。<!-- project: github.com/jyonline0604/website -->
- 根因：四個寫 token 嘅位置（dropbox_volume4/5/6_sync.py + renew_dropbox_token.py）用 `open(TOKEN_FILE,'w')` **非原子**寫入，truncate→write 窗口期被另一進程讀到空字串；三個 job 同時 push 同一個 site repo / backup repo。<!-- project: github.com/jyonline0604/website -->
- 修復：token 改 tmp + fsync + `os.replace()` 原子寫入 + `read_token()` 重試 helper；新增 `scripts/dropbox-volume4-daily-sync.sh` wrapper，三個 wrapper 全部 `flock -w 900 /tmp/dropbox-sync.lock` 序列化；`backup-memory.sh` 加 `flock -w 300 /tmp/memory-backup.lock` + push 前 `git pull --rebase` 重試 3 次；crontab Volume 4 改用 wrapper。<!-- project: github.com/jyonline0604/website -->
- 教訓：多進程共用憑證檔一定要原子寫入；共用 git repo 的並發 job 要 flock + rebase；crontab 一律叫 wrapper script，唔好直接 `python3 scripts/x.py`，否則加鎖邏輯會漏。<!-- project: github.com/jyonline0604/website -->

## 2026-10-22 13:15 中午簡報（重試）— Vol4 復原驗證 + 12:55 job 超時修復
- 上午回顧：早上簡報 08:15 ✅ 雙重確認 — OpenClaw cron 27d54b55 於 08:15:00 執行成功（329s、errs=0）+ system cron send-briefing.sh 08:15:01→08:15:45 發送成功（Message ID 23263）。<!-- project: github.com/jyonline0604/website -->
- Vol4 11:00 失敗（token 競態）已於 13:18 手動補跑驗證：原子寫入 + read_token 重試 + flock 序列化全部生效 → state 分歧自動修復至 CH1740、265 章全處理完、exit 0。<!-- project: github.com/jyonline0604/website -->
- 12:55 job 自身 12:55 首次執行撞 20 分鐘 scheduler 硬頂（lastRunStatus=error、timeout、consecutiveErrors=1）→ openclaw cron edit 66957fcc --timeout-seconds 1800 + prompt 加「只做 1-2 次 exec」效率規則（對齊 17:55 日結 job 做法）。<!-- project: github.com/jyonline0604/website -->
- logrotate.service failed 仍未能自動修：/etc/logrotate.d/cloud-init 同 cloud-init-base 內容重複輪轉 /var/log/cloud-init*.log，兩檔皆 root:root 644 + 無 sudo → 需人手 sudo rm /etc/logrotate.d/cloud-init-base（另 10/20 起 ConditionACPower=true 亦會 skip）。<!-- project: github.com/jyonline0604/website -->
- 教訓：修 timeout 唔淨係加大秒數 — isolated cron job 必須限制工具呼叫次數（單一 exec 批次收集），否則加幾多時間都會撞頂。<!-- project: github.com/jyonline0604/website -->
- 教訓（SKILL.md 同步）：workspace 本地 SKILL.md 同 backup 倉版本可能已分叉（本地缺 v2.9.90 Dropbox 競態段）。同步前要 diff 過，唔好直接 cp 覆蓋，否則會靜靜哋刪走 backup 有而本地冇嘅更新記錄；發現分叉要合併（重新編號）再推。<!-- project: github.com/jyonline0604/website -->

## 2026-10-22 18:00 傍晚簡報日結 — 全綠 + Cloudflare 邊舊快取陷阱
- 巡檢全綠：kofhk.com 200、Dropbox 三卷 state 與 assets/chapters-data.json **無分歧**（V7=1746 = 站點 1746）、8 個 OpenClaw job errs=0、system crontab 齊全、三倉 git clean、/ 15%、Mem 可用 2.7Gi。<!-- project: github.com/jyonline0604/website -->
- **陷阱**：直接 curl `/assets/chapters-data.json` 見到 1740（舊值），加 `?cb=<timestamp>` 就係 1746 → 係 Cloudflare 邊部署前嘅舊快取，唔係真實落後；線上驗證新章節一律加 cache-buster + 睇 chapter-N.html 狀態碼。<!-- project: github.com/jyonline0604/website -->
- Vol4 11:00 失敗係退役前最後一次執行（13:20 已按 2026-10-02 指令移除 system crontab 條目，13:18 手動補跑已修復 state 至 CH1740）。<!-- project: github.com/jyonline0604/website -->
- V7 每日 6 章上限今日已用盡；新 cron 11:30 首次實跑係明日，logs/dropbox-volume7-sync.log 今日未建立屬正常。<!-- project: github.com/jyonline0604/website -->

## 2026-10-23 09:50 早上簡報（08:15 補跑）— 部機 08:15 重啟中斷 + cron-guardian 自癒強化
- 巡檢：kofhk.com 200（0.84s）／磁碟 15%（65G/468G）／Mem 可用 3.48Gi／uptime 37 分鐘／8 個 OpenClaw job 全部 enabled（只有 08:15 job errs=1）／system cron 齊全。<!-- project: github.com/jyonline0604/website -->
- **08:15 兩邊簡報一齊中斷**：`journalctl --list-boots` 顯示 boot -1 終止於 08:15:21（乾淨關機）、boot 0 起於 09:12:41，冇任何 cron/timer 觸發（人手／外部重啟）；system cron `send-briefing.sh` 停喺「發送到 Telegram…」無 ✅ 行，OpenClaw job 27d54b55 記 `cron: job interrupted by gateway restart`（跑咗 3691 秒）→ 09:50 補跑送出。<!-- project: github.com/jyonline0604/website -->
- **真修復 — cron-guardian.sh**：舊邏輯 `grep -q "$TASK"` 會把**註釋行當成「條目存在」**（V4 條目被註釋咗都話 OK）→ 改用 `grep -v '^[[:space:]]*#'`；新增 `declare -A DROPBOX_CRON` 令 V5/V6/V7 條目缺失時自動 append 加返（唔會洗掉其他條目）。<!-- project: github.com/jyonline0604/website -->
- **一度誤判並已回滾**：見到 V4 條目被註釋，一度以為同 2026-10-21 Vol5 遺失同類而加返條目；讀 SKILL.md v2.9.92 先發現係**用戶 2026-10-02 指令退役** → 立即還原 crontab 原狀，並喺 guardian 明確排除 V4 + 加註解釋。<!-- project: github.com/jyonline0604/website -->
- Vol4 手動補跑驗證 token 原子寫入修復有效（state 1740→1746、未處理 0、exit 0）；V7 今日 11:30 首次 cron 執行（log 仍未建立屬正常）。<!-- project: github.com/jyonline0604/website -->
- 教訓：**自動修復前必須先 grep SKILL.md 確認係「意外遺失」定「刻意退役」**，否則會違背用戶指令；cron 唔會自動回補被重啟中斷嘅 job，要人手/agent 補跑。<!-- project: github.com/jyonline0604/website -->

## 2026-10-23 22:00 每日健康報告 — 全綠 + Dropbox token 備份檔權限加固
- 巡檢全綠：kofhk.com 200（0.85s）／磁碟 15%（65G/468G）／Mem 可用 3.1Gi／load 0.46／uptime 12:48／8 個 OpenClaw job 全 enabled 且 consecutiveErrors=0／system crontab 關鍵條目齊全（cron-guardian 09:56 同 21:30 兩次都報「全部正常，無需修復」）。<!-- project: github.com/jyonline0604/website -->
- Dropbox：V5/V6 11:00、V7 11:30 今日全部 6/6 章成功並已推 GitHub；Vol4 state 09:53 auto-reconciled 至 CH1746（2026-10-02 指令退役，crontab 條目只係註釋，唔係「消失」）。<!-- project: github.com/jyonline0604/website -->
- Git：三個主倉（workspace/Second-brain/Max-backup）clean、零未推送；Documents/.openclaw_0831 舊快照顯示 2 個「未推送」commit，核對後兩個 hash 已喺活躍倉 history（merge-base --is-ancestor = true），唔使再推。<!-- project: github.com/jyonline0604/website -->
- **真修復 — .token-store/dropbox-token.txt.bak 權限**：renew_dropbox_token.py 寫備份用 `backup.write_text()`，權限實測 664（其他 token 都係 600），憑證副本變權限漏洞兼長期遺留檔；已加 `os.chmod(backup, 0o600)` + 刪走舊 .bak；已實跑 renew-dropbox-token.sh 驗證 → 新 token 600、備份 600、API ping 有效。<!-- project: github.com/jyonline0604/website -->
- 教訓：憑證備份檔要跟主檔 600 權限，唔好靠 write_text 預設 mode（受 umask 影響，實測 664）。<!-- project: github.com/jyonline0604/website -->
- 觀察（非故障）：V5/V6/V7 log 報「2354 個鏈接問題」係 link-checker 太嚴 — 線上實測 chapter-1/2 上一章/下一章 link 正確（prev→chapters.html 係目錄設計，next→chapter-N.html），絕對 URL 被當「應為相對路徑」誤報，唔使改 1752 個 HTML。<!-- project: github.com/jyonline0604/website -->

### 2026-10-23 22:10 加場：章節「下一章」連結真實缺陷修復（101 頁）
- **真缺陷（線上可見）**：每批 6 章同步後，舊流程只會把「最新一章」嘅下一章改成返回目錄，之前批次尾章（例如第1746章）嘅下一章永遠停喺 `chapters.html` → 讀者撳「下一章」會彈返目錄。全站共 **101 頁**受影響（180、1165、1171…每 6 章一個），線上實測 chapter-1746.html 確認仍有問題。
- **根因**：`dropbox_volume(4, 5, 6, 7)_sync.py` 嘅 `fix_latest_chapter_next()` 只改最新一章；舊尾章嘅 `href="chapter-N+1.html"` 從未被還原。
- **修復**：
  1. `fix_latest_chapter_next()` 擴充為「最新一章→返回目錄」+「順帶修復所有非最新章節嘅 nextLink（原本指向 chapters.html/# → chapter-N+1.html）」，V4/V5/V6/V7 四個同步腳本同步改。
  2. 新增 `scripts/fix_broken_next_links.py` 一鍵修復工具（已修 101 頁）。
  3. `scripts/check_chapter_links.py` 檢查器 regex 修正：舊 regex 嘅 `.*` 會跨 `</a>` 邊界攞錯 href（第1章攞到 chapters.html），加上未處理絕對 URL → 每日同步報 **2354 個假錯誤**。改用 `id="prevLink"/"nextLink"` 精準抽取 + URL 正規化 + 邊界章容許 `#`/`chapters.html`，真實錯誤由 2354 收窄到 101（全部係上面嘅真缺陷）。
- 修復後重跑檢查器：**1752 章、0 個鏈接問題**（「所有鏈接正確無誤！」）。<!-- project: github.com/jyonline0604/website -->
- 教訓：**檢查器本身都會講大話** — 報 2354 個錯唔等於有 2354 個錯；要先抽 link 邏輯同線上實測對照，先分得出真缺陷同工具 bug。<!-- project: github.com/jyonline0604/website -->

## 2026-10-24 08:15 早上簡報 — 全綠 + 自動修復 git 分歧（DREAMS.md / CI 推送）
- 巡檢 5 項全綠：網站 200（/、chapters.html、home.html、chapter-1751/1752 全部 200）、1752 章 0 缺口 0 鏈接錯誤、/ 15%、Mem 可用 3.2Gi、8 個 OpenClaw job errs=0 + system crontab 14 條全在位。<!-- project: github.com/jyonline0604/website -->
- 自動修復 1（**git 分歧**）：website repo 本地落後 origin/main 1 commit（GitHub Actions `github-actions[bot]` 2026-10-23 17:39 UTC 推嘅新聞/財務/RSS 更新），本地 push 被拒。`git pull --rebase origin main` → 成功 → push（0/0）。<!-- project: github.com/jyonline0604/website -->
- 自動修復 2：**DREAMS.md 未提交**（Memory Dreaming Promotion 03:00 寫入但冇 commit），已 commit + push。<!-- project: github.com/jyonline0604/website -->
- 診斷：今日 06:29:55 poweroff / 07:58:23 開機，journal 顯示係 GNOME 桌面 session（uid 1000 gnome-shell）觸發 → 人手操作，非 cron 自動重啟，issue #10 續觀察。<!-- project: github.com/jyonline0604/website -->
- 教訓：**推送前必須 `git pull --rebase origin main`** — CI 會直接推同一 repo；同步腳本已內置 pull --rebase，11:00/11:30 同步唔受影響。<!-- project: github.com/jyonline0604/website -->

## 2026-10-25 09:39 早上簡報（08:15 catch-up）— 部機 06:48 關機／09:35 開機，3 個 system cron 漏跑已補
- 巡檢：kofhk.com 200（0.70s）／磁碟 15%（64G/468G）／Mem 可用 3.8Gi／load 2.94（開機得 4 分鐘）／線上 chapters-data.json 1758 章 = 本地 1759 檔 = V7 state 1758（零分歧）／8 個 OpenClaw job errs=0／system crontab 14 條全在位（V4 條目維持註釋退役，符合 2026-10-02 指令）。<!-- project: github.com/jyonline0604/website -->
- **事故**：`journalctl --list-boots` → boot -1 終止 2026-10-25 06:48:58（`gnome-session-shutdown.target` → `systemd-poweroff`，GNOME 桌面人手關機，同 issue #10 一致）、boot 0 起 09:35:18；停機窗口內 **08:00 記憶備份、08:15 system cron 簡報、09:00 Dropbox token 續期全部漏跑** — cron 唔會回補，OpenClaw scheduler 會 catch-up（08:15 job 於 09:39 補跑 = 本次簡報）。<!-- project: github.com/jyonline0604/website -->
- 自動修復 1（漏跑補做）：`bash scripts/renew-dropbox-token.sh`（09:42，token 有效、檔案同 .bak 都係 600）+ `bash scripts/backup-memory.sh`（09:42，exit 0，Second-brain 973708a / Max-backup 4fc6409）；**冇補跑 send-briefing.sh**，避免同 OpenClaw catch-up 重覆發送兩次。<!-- project: github.com/jyonline0604/website -->
- 自動修復 2（git 分歧）：workspace 本地落後 origin/main 2 個 CI commit（新聞/財務/RSS）+ DREAMS.md 未提交（03:00 dreaming 寫入）→ commit + `git pull --rebase origin main` + push 成功，三倉全部 0/0。<!-- project: github.com/jyonline0604/website -->
- SKILL.md v2.9.100 → v2.9.101：新增「開機後巡檢 + 漏跑 job 手動補跑」流程；本地／Second-brain／Max-backup 三份 SKILL.md diff 一致。<!-- project: github.com/jyonline0604/website -->
- 教訓：開機後第一個 agent 回合就要對齊 boot 時間同漏跑窗口；system cron 唔 catch-up、OpenClaw cron 會 catch-up，兩邊要分開處理；補跑前先睇有冇 OpenClaw 已經代勞。<!-- project: github.com/jyonline0604/website -->

## 2026-10-26 08:15 早上簡報 — 全綠 + 自動修復 git 分歧（DREAMS.md + CI 推送）
- 巡檢 5 項全綠：kofhk.com 200（0.73s；/、chapters.html、home.html、chapter-1764.html、assets/chapters-data.json 全部 200）／線上 chapters-data.json 1764 章（1-1764 0 缺口）+ 本地 chapter-*.html 1764 檔 + check_chapter_links.py「所有鏈接正確無誤」／磁碟 / 15%（64G/468G，380G 可用）／Mem 可用 3.4-3.8Gi / 7.0Gi（swap 0）／uptime 27 分鐘（07:53:15 起機）、load 0.55、systemctl --failed = 0／8 個 OpenClaw job 全部 enabled + lastStatus=ok + consecutiveErrors=0 + delivered／system crontab 14 條全在位。<!-- project: github.com/jyonline0604/website -->
- 自動修復（**git 分歧**）：workspace 落後 origin/main 2 個 CI commit（新聞/財務/RSS 2026-10-25 12:17 & 16:56 UTC）+ DREAMS.md 未提交（03:00 dreaming 寫入）→ `git pull --rebase` 報 `cannot pull with rebase: You have unstaged changes` → **先 commit DREAMS.md → 再 pull --rebase → 再 push** 成功（cb3a42ff1..65c3a43a1），三倉全部 0/0。<!-- project: github.com/jyonline0604/website -->
- 教訓：**`git pull --rebase` 前一定要先 commit 或 stash**，有 unstaged changes 會被直接拒絕（2026-10-24 同類事故嘅升級版：今次係 DREAMS.md + CI 推送同時撞埋一齊）。<!-- project: github.com/jyonline0604/website -->
- **判定 chapter state「假分歧」嘅正確方法**：線上 1764 章 vs V2-V7 state 合計 1251 章，多出 13 章（790-795、1467-1468、1499-1503）喺站上但唔喺任何卷 state 嘅 `processed` 入面。呢啲章係手動加落站（git log：`feat: Add chapters 1467-1472 from Dropbox Volume 6`），但同步腳本 guard 係 `f['ch_num'] not in existing`（existing = 本地 chapter-*.html 檔名解析）→ 唔會重複下載、唔會覆蓋 → **唔需要修**，只作記錄。<!-- project: github.com/jyonline0604/website -->
- 教訓：判定 state 分歧要睇 **(a) 線上 chapters-data.json 章號集合** vs **(b) 各卷 state 章號集合** vs **(c) 本地 chapter-*.html 實際檔案**，唔好淨係比對 processed 數量。<!-- project: github.com/jyonline0604/website -->
- 觀察（非故障）：Cloudflare 裸路徑 `/assets/chapters-data.json` 有 3.8 日舊快取（age=327759s，len=1740），但頁面 JS 一律帶 `?v=YYYYMMDD` cache-buster → 實測 len=1764 / age=0 → 唔影響用戶；service-worker.js 對 JSON 用 Cache First 但 `?v=` 令 URL 不同 → SW match 唔中 → 自動取新。<!-- project: github.com/jyonline0604/website -->
- 開機事件（issue #10 第 4 次）：boot -1 終止 2026-10-26 06:47:51（`gnome-session-shutdown.target` → `systemd-poweroff`，GNOME 桌面人手關機）、boot 0 起 07:53:15；停機 1h06m 無漏跑（08:00 記憶備份、08:15 簡報都在起機後）。<!-- project: github.com/jyonline0604/website -->
- SKILL.md v2.9.104 → v2.9.105：新增「開機後 git 分歧自癒」+「chapter state 假分歧判定法」，三份（local / Second-brain / Max-backup）版本一致並已 push。<!-- project: github.com/jyonline0604/website -->

## 2026-10-28 08:15 早上簡報 — 全綠 + 自動修復 3 項（git 分歧 / SKILL.md 三份分叉 / backup 明文 MEMORY.md 過期）
- 巡檢 5 項全綠：kofhk.com 200（0.75s，HTTP/2 + Cloudflare）／磁碟 / 15%（64G/468G，380G 可用）／Mem 4.7Gi used / 7.0Gi、available 2.3Gi、swap 4.0Gi 幾乎未用／uptime 2 天 22 分鐘、load 0.59／inode 3%／systemctl --failed = 0／8 個 OpenClaw job 全部 enabled + lastStatus=ok + consecutiveErrors=0 + delivered／system crontab 全在位。<!-- project: github.com/jyonline0604/website -->
- 線上一致性：線上 /assets/chapters-data.json（加 cache-buster）1776 章 = 本地 chapters-data.json 1776 = 本地 chapter-*.html 1776 檔（+ template.html）；V2-V7 state 章號連續無缺口（V2 501-675 / V3 676-925 / V4 926-1190 / V5 1191-1460 / V6 1461-1740 / V7 1741-1776），V5/V6/V7 state 合計少於線上係因為 CH1-500 早期章 + 手動加落站嘅章節，唔係分歧。<!-- project: github.com/jyonline0604/website -->
- Dropbox：Volume 4 已按 2026-10-02 指令退役（CH926-1190 完成，cron-guardian 明文排除，唔會自動加返）；最後實跑 2026-10-22 11:00 因 token 競態中止（token 檔空），之後再無排程；V5/V6 於 2026-10-27 11:00 未處理 0，V7 於 11:30 加載 CH1771-1776 共 6/6 成功 → 站點 1776 章。<!-- project: github.com/jyonline0604/website -->
- 自動修復 1（git 分歧）：website repo 落後 origin/main 1 個 CI commit（2026-10-27 18:30 UTC 新聞/財務/RSS 更新）+ DREAMS.md 未提交（03:00 Memory Dreaming Promotion 寫入）→ 先 commit DREAMS.md → git pull --rebase origin main → push（c1f29671e..5c54ea5e8），三倉 0/0。<!-- project: github.com/jyonline0604/website -->
- 自動修復 2（SKILL.md 三份分叉）：local v2.9.95（5349 行）vs Second-brain / Max-backup v2.9.106（5534 行，兩份一致）→ local 缺失 v2.9.96-2.9.106 共 185 行 → 以 backup 版（較新且為 local 超集）覆寫 local → bump v2.9.107 + 今日新條目 → 三份 5550 行逐行一致。<!-- project: github.com/jyonline0604/website -->
- 自動修復 3（backup 明文 MEMORY.md 過期）：backup 倉 MEMORY.md 停留 2026-10-22，本地已於 10-26 重寫為精簡版 → 用 live 本地版覆寫兩份明文副本 + 補齊 memory/ 日誌檔（舊版保留喺 backup 倉 git history）。<!-- project: github.com/jyonline0604/website -->
- 教訓：三份 SKILL.md 同步前一定要 diff + 對行數，覆寫方向固定「較新 → 較舊」；backup-memory.sh 只做加密 tarball，明文 MEMORY.md 唔會自動更新，過期唔代表備份失效；git pull --rebase 前一定先 commit。<!-- project: github.com/jyonline0604/website -->

## 2026-10-29 08:15 早上簡報 — 全綠（1 項非嚴重：logrotate.service 又 failed）+ 自動修復 DREAMS.md 未提交
- 巡檢 5 項全綠：kofhk.com 200（0.47s，HTTP/2 + Cloudflare；/、/chapters.html、/home.html、/service-worker.js 全部 200）／磁碟 / 15%（65G/468G，380G 可用，inode 3%）／Mem 4.4Gi used / 7.0Gi、available 2.6Gi、swap 415Mi／uptime 3 天 22 分鐘、load 0.41。<!-- project: github.com/jyonline0604/website -->
- 線上一致性：線上 /assets/chapters-data.json（加 cache-buster）1782 章 = 本地 chapter-*.html 數字檔 1782（chapter-template.html 唔計）= V7 state max CH1782 → 零分歧。<!-- project: github.com/jyonline0604/website -->
- Dropbox：Volume 4 仍按 2026-10-02 指令退役（crontab 註釋 + cron-guardian 明文排除），最後實跑 2026-10-22 11:00 因 token 競態「Token file is empty or missing」中止，之後無排程 → 唔算故障，只作記錄；V5/V6 於 2026-10-28 11:00 未處理 0，V7 於 11:30 加載 CH1777-1782 共 6/6 成功。<!-- project: github.com/jyonline0604/website -->
- 自動修復：DREAMS.md 未提交（03:00 Memory Dreaming Promotion 寫入）→ commit → git pull --rebase origin main → push（27bd59787..3e6ffea49），分歧 0/0、工作區乾淨。<!-- project: github.com/jyonline0604/website -->
- 非嚴重：logrotate.service 又 failed（2026-10-29 00:04 真係啟動咗 → duplicate log entry /var/log/cloud-init.log）→ issue #7 續開；unattended session 冇 sudo 密碼（sudo -n 被拒），無法自動修。<!-- project: github.com/jyonline0604/website -->
- 教訓：logrotate 有 ConditionACPower=true，只喺接 AC 電時先真係行 → 平時見到「skipped, unmet condition」唔代表健康；duplicate log entry 一定要 root 移走 /etc/logrotate.d/cloud-init-base。<!-- project: github.com/jyonline0604/website -->

## 2026-10-30 08:15 早上簡報 — 全綠（1 項非嚴重：logrotate.service failed）+ 自動修復 DREAMS.md 未提交 + 線上舊快取假分歧排除
- 巡檢 5 項全綠：kofhk.com 200（0.11s，HTTP/2 + Cloudflare）／磁碟 / 15%（66G/468G，378G 可用）／Mem 3.6Gi used / 7.0Gi、available 3.4Gi、swap 225Mi／uptime 4 天 22 分鐘、load 2.13／8 個 OpenClaw job 全部 enabled + lastStatus=ok + consecutiveErrors=0 + delivered／system crontab 14 條全在位。
- 線上一致性：本地 1788 章（1-1788 零缺口）= origin/main 1788 = 線上 `?v=20261030` 1788；chapter-1783~1788.html 全部 200。
- Dropbox：Volume 4 仍按 2026-10-02 指令退役（crontab 註釋 + cron-guardian 明文排除，guardian 唔會加返）；最後實跑 2026-10-22 11:00 因 token 競態中止，之後無排程 → 非故障。V5/V6 2026-10-29 11:00 未處理 0；V7 11:30 加載 CH1783-1788 6/6 成功。
- 自動修復：DREAMS.md 未提交 + 落後 origin/main 1 個 CI commit → commit → pull --rebase → push，分歧 0/0。
- 非嚴重：logrotate.service 又 failed（issue #7 續開）→ 無 sudo 密碼，無法自動修。
- 觀察（非故障，第二次確認）：Cloudflare 裸路徑 `/assets/chapters-data.json` 舊快取 age=157016s（~43.6h）回 1782 章，但頁面 JS 一律帶 `?v=YYYYMMDD` → 實測 1788 章、age=0；**判定線上一致性一定要加 cache-buster query**，否則會誤報「線上少 6 章」嘅假分歧（issues #14）。

- **章節索引快取滯後**：Cloudflare edge + Service Worker（cache-first）對 `assets/chapters-data.json?v=YYYYMMDD` 日級 key 做快取，令新章落後最多 ~24h（今日線上索引 1788 vs 線上源 1794，裸路徑更舊 1782）。已改為每小時 key `?v=YYYYMMDDHH`（chapters.html / index.html / home.html），滯後降至 ≤1h。<!-- project: github.com/jyonline0604/website -->

## 2026-10-30 22:00 每日健康報告 — 全綠 + 更正昨日「system cron 冇執行過」誤判
- 網站 200（0.11s，三頁全 200，線上 chapters.html 同本地一致）；磁碟 15%、記憶體 available 3.3Gi、uptime 4 日 14 小時
- Dropbox V4 已退役（state 1746，**勿加返**）；V5/V6 11:00、V7 11:30 今日全部成功
- OpenClaw cron 8 個 job 全 ok（err=0）；system cron 條目全在位
- Git：workspace 落後 origin/main 1 commit → 已 ff-only pull；三倉 0 未推送、工作區乾淨
- 🔧 更正：10-29 / 10-30 報告「send-briefing.sh / check_openclaw_update.py 三條 system cron 冇執行過」係**誤判** → syslog 證實三條每日都有跑（10-30 08:15:01 / 11:00:01 / 17:55:01），17:55 簡報成功送達（Msg 23362）→ 教訓 #31
- ⚠️ logrotate.service failed 根因：/etc/logrotate.d/cloud-init-base 同 cloud-init 重複條目 → 需 root `sudo rm /etc/logrotate.d/cloud-init-base && sudo systemctl reset-failed logrotate`（無人值守 sudo 要密碼，留待大肥喵手動做）

## 2026-10-31 08:15 早上簡報 — 全綠 + 主機重啟後復原確認 + 雙軌簡報確認為已知設計
- 網站 kofhk.com 200（0.75s）；/、/chapters.html、/home.html 全部 200；磁碟 / 15%（66G/468G，378G 可用）；Mem 3.7Gi used / 7.0Gi、available 3.3Gi、swap 0；uptime 20 分鐘（主機 07:55:37 重啟，開機事件第 5 次）。<!-- project: github.com/jyonline0604/website -->
- 復原確認：重啟後 cron.service 07:55:37 啟動 → 08:00 記憶備份、08:15 system cron 簡報（Msg 23365）均有 syslog 執行記錄；OpenClaw cron 8 jobs 全部 enabled + lastStatus=ok + consecutiveErrors=0 + delivered。<!-- project: github.com/jyonline0604/website -->
- Dropbox 零分歧：chapters-data.json = 1794 章 = V7 state synced_to_site max 1794；V4 仍退役（state 1746 / batch 44，唔加返）；V5/V6 synced_to_site 1788。<!-- project: github.com/jyonline0604/website -->
- 自動修復：DREAMS.md（03:00 Memory Dreaming Promotion 產出）未提交 → commit 2efae88a4 + push origin/main；三倉 0 未推送、工作區乾淨。<!-- project: github.com/jyonline0604/website -->
- ✅ 已解決（2026-11-01 退休）：每日兩份簡報雙軌並存 → system cron send-briefing.sh（08:15/17:55）已退役，天氣/交通 digest 已併入 OpenClaw cron agent 簡報（08:15 / 12:55 / 17:55），每時段得一條訊息。<!-- project: github.com/jyonline0604/website -->
- 非嚴重：logrotate 重複條目仍在（/etc/logrotate.d/cloud-init-base vs cloud-init）→ 重啟後 logrotate.service 顯示 inactive（唔再 failed），但下次輪轉會再 duplicate log entry fail；仍需 root 一行修復（unattended 冇 sudo 密碼）。<!-- project: github.com/jyonline0604/website -->
## 2026-11-01 07:44 每日健康報告 — 主機重啟補跑 + rm -rf 誤刪 tracked 媒體檔教訓
- 網站 kofhk.com 200（0.12s），/ /chapters.html /home.html /assets/chapters-data.json 全部 200；磁碟 / 16%（68G/468G）、Mem available 3.8Gi、uptime 5 分鐘（主機 07:40:32 重啟）<!-- project: github.com/jyonline0604/website -->
- Dropbox 零分歧：本地 chapters-data.json 1800 章 = V7 synced_to_site 1800；V5/V6 10-31 11:00 未處理 0；V7 11:30 CH1795-1800 6/6；V4 按 2026-10-02 指令退役（勿加返）<!-- project: github.com/jyonline0604/website -->
- Cron：OpenClaw 8 job 全部 enabled/ok/err=0；system crontab 條目全在位；cron-guardian 10-31 09:30 實跑正常<!-- project: github.com/jyonline0604/website -->
- 自動修復：① 10-31 20:00 記憶備份因停機錯過 → 補跑成功（Max-backup 96d6d86）② workspace 落後 origin/main 1 commit → pull --ff-only 已同步 ③ 清走 19 個 >7 日 media/inbound staging 殘留（2.1M→220K）<!-- project: github.com/jyonline0604/website -->
- 🔧 新教訓：rm -rf media/inbound/openclaw-staged-* 會刪走已被 git 追蹤嘅 4 張網站圖片（git status 出現 D）→ 清 ignored 殘留只可以用 git clean -fdX（只清 ignored，tracked 唔會郁）；今次即時 git checkout 還原，4 個 tracked 檔全部在 disk、工作區乾淨<!-- project: github.com/jyonline0604/website -->
- 觀察：主機近兩日都重啟（10-31 07:55:37、11-01 07:40:32），停機期間嘅 system cron 會靜靜漏跑（記憶備份 20:00、自動記憶 23:00、guardian 21:30、健康報告 22:00）→ 開機後要主動補跑<!-- project: github.com/jyonline0604/website -->


## 2026-11-02 08:15 早上簡報 — 全綠（0 failed unit，issue #7 根因已消失）+ 自動修復 DREAMS.md 未提交
- 巡檢 5 項全綠：kofhk.com 200（0.08s）；/ /chapters.html /home.html /chapter-1806.html 全部 200；磁碟 / 16%（67G/468G，377G 可用，inode 4%）；Mem 4.1Gi used / 7.0Gi、available 2.9Gi、swap 0；uptime 1 日 34 分鐘、load 0.55。<!-- project: github.com/jyonline0604/website -->
- 線上一致性：線上 assets/chapters-data.json?v=20261102 = 1806 章 = 本地 1806 = V7 state max CH1806 → 零分歧。<!-- project: github.com/jyonline0604/website -->
- Dropbox：Volume 4 按 2026-10-02 指令退役（crontab 註釋 + guardian 明文排除），最後實跑 2026-10-22 11:00 因 token 競態「Token file is empty or missing」中止 → 非故障；V5/V6 2026-11-01 11:00 未處理 0，V7 11:30 加載 CH1801-1806 6/6 成功。<!-- project: github.com/jyonline0604/website -->
- Cron：OpenClaw 8 個 job 全部 enabled + lastStatus=ok + consecutiveErrors=0 + delivered；system crontab 條目全在位（記憶備份 08:00/20:00、V5/V6 11:00、V7 11:30、guardian 09:30/21:30、token 續期每 3h）。<!-- project: github.com/jyonline0604/website -->
- 記憶備份 2026-11-02 08:00：Second-brain + Max-backup 兩份 push 成功（attempt 1），三倉 0 未推送、工作區乾淨。<!-- project: github.com/jyonline0604/website -->
- 自動修復：DREAMS.md（03:00 Memory Dreaming Promotion 產出 14 行）未提交 → commit + git pull --rebase origin main + push origin/main。<!-- project: github.com/jyonline0604/website -->
- ✅ issue #7 結案：根因檔 /etc/logrotate.d/cloud-init-base 已被移除 + systemctl --failed = 0 failed units（連續多日 failed 已清零）→ 唔使再人手處理。<!-- project: github.com/jyonline0604/website -->
- 教訓：logrotate 問題要「systemctl --failed + 根因檔案」一齊查，duplicate 檔案消失 = 真修好（唔係 ConditionACPower 未滿足嘅假象）。<!-- project: github.com/jyonline0604/website -->

## 2026-11-04 08:15 早上簡報 — 全綠（0 failed unit）+ git 分歧第 4 次復發自動修復
- 網站 kofhk.com 200（0.75s）；線上 assets/chapters-data.json?v=20261104 = 1818 章 = 本地 1818 = V7 state CH1818 → 零分歧。<!-- project: github.com/jyonline0604/website -->
- 系統：磁碟 / 16%（68G/468G、377G 可用）、Mem 4.0Gi used / 7.0Gi、available 3.0Gi、swap 0、uptime 1 日 10 小時、load 0.69；systemctl --failed = 0（連續 3 日）。<!-- project: github.com/jyonline0604/website -->
- Dropbox：V4 按 2026-10-02 指令退役（勿加返，state 265 章 CH926-1190 全處理完）；V5 270 / V6 273 / V7 78 章，2026-11-03 全部「未處理 0」，V7 11:30 加載 CH1813-CH1818 6/6。<!-- project: github.com/jyonline0604/website -->
- Cron：OpenClaw 8 個 job 全部 enabled/ok/err=0/delivered；system crontab 條目全在位；記憶備份 08:00 兩倉 push 成功。<!-- project: github.com/jyonline0604/website -->
- 自動修復：workspace（= website repo）落後 origin/main 1 個 CI commit + DREAMS.md 未提交 → commit + pull --rebase + push（ab1073884..124039b5e）→ 三倉 0/0、工作區乾淨。<!-- project: github.com/jyonline0604/website -->
- 教訓：記憶備份成功 ≠ repo 同步；早上簡報要自己 git fetch + git status 雙查（git 分歧已係第 4 次復發）。<!-- project: github.com/jyonline0604/website -->

## 2026-11-04 22:00 健康報告 — 全綠，git add exit 1 陷阱已記入 skill
- 網站 kofhk.com HTTP/2 200；磁碟 16%、Mem available 3.3Gi、swap 0、uptime 12:39、load 0.73；OpenClaw cron 8 job 全 ok/err=0；system crontab 齊全。<!-- project: github.com/jyonline0604/website -->
- 自動修復：workspace（= website repo）有 2 個已追蹤但未 commit 嘅改動（skill v2.9.122 + memory/2026-11-04.md）→ commit 9d3b75b84 + push origin/main，push 後 fetch + status -sb 驗證三倉 0 未推送、工作區乾淨。<!-- project: github.com/jyonline0604/website -->
- 教訓：`git add` 對 tracked-but-gitignored 檔案會 exit 1 但其實已 stage，令 && 鏈跳過 git commit → 已寫入 skill v2.9.123，之後唔好將 add 同 commit 用 && 串埋。<!-- project: github.com/jyonline0604/website -->

## 2026-11-05 08:15 早上簡報 — 全綠（0 failed unit）+ 第 5 次人為重啟 + git 分歧第 5 次復發自動修復
- 網站 kofhk.com 200（0.68s）；線上 assets/chapters-data.json?v=20261105 = 1824 章 = 本地 1824 = V7 state CH1824 → 零分歧。<!-- project: github.com/jyonline0604/website -->
- 系統：磁碟 / 16%（67G/468G、377G 可用）、Mem 2.8Gi used / 7.0Gi、available 4.2Gi、swap 0、uptime 4 分鐘（啱啱重啟）、load 0.90；systemctl --failed = 0。<!-- project: github.com/jyonline0604/website -->
- 重啟：boot -1 終止於 08:07:00（GNOME 人手關機）、boot 0 起於 08:41:06、gateway 08:41:12 自動起返；停機 34 分鐘令 08:15 簡報漏跑 → OpenClaw scheduler 自動 catch-up，08:44 補跑送達；08:00 記憶備份喺關機前已完成 ✅。<!-- project: github.com/jyonline0604/website -->
- Dropbox：V4 已按 2026-10-02 指令退役（state CH1746 全處理完，唔算故障）；V5/V6 max 1818、V7 max 1824，2026-11-04 全部「未處理 0」；token 06:00 續期成功。<!-- project: github.com/jyonline0604/website -->
- Cron：OpenClaw 8 個 job 全部 enabled/ok/err=0/delivered；system crontab 條目全在位（send-briefing.sh 已退役，正常）。<!-- project: github.com/jyonline0604/website -->
- 自動修復：workspace（= website repo）落後 origin/main 1 個 CI commit + DREAMS.md、memory/2026-11-04.md 未提交 → commit → pull --rebase → push（1e5b906cd..d02130c42）→ 三倉 0/0、工作區乾淨。<!-- project: github.com/jyonline0604/website -->
- 教訓：開機後巡檢要先睇 journal --list-boots（boot -1 幾時死）再睇 08:00 log 係關機前定關機後；OpenClaw cron 會 catch-up，system cron 唔會。<!-- project: github.com/jyonline0604/website -->


## 2026-11-06 08:15 早上簡報 — 全綠（0 failed unit）+ git 分歧第 6 次復發自動修復 + 線上一致性三來源核對法
- 網站 kofhk.com 200（0.68s）；線上 assets/chapters-data.json?v=20261106 = 1830 章 = 本地 1830 檔（1-1830 零缺口）= V7 state CH1830 → 零分歧；sitemap 1837 URL。<!-- project: github.com/jyonline0604/website -->
- 系統：磁碟 / 16%（68G/468G、377G 可用）、Mem 4.2Gi used / 7.0Gi、available 2.8Gi、swap 632Ki、uptime 23h25m（boot 0 自 11-05 08:50:21，今日無重啟）、load 1.20/0.39/0.24、systemctl --failed = 0（連續 4 日）。<!-- project: github.com/jyonline0604/website -->
- Dropbox：V4 依 2026-10-02 指令退役（state 265 章 CH926-1190 全處理完，勿加返）；V5 270 / V6 273 / V7 90 章，2026-11-05 V5/V6「未處理 0」、V7 11:30 加載 CH1825-1830 6/6。<!-- project: github.com/jyonline0604/website -->
- Cron：OpenClaw 8 個 job 全部 enabled/ok/err=0/delivered；system crontab 條目全在位；記憶備份 08:00:12 Max-backup push 成功。<!-- project: github.com/jyonline0604/website -->
- 自動修復：workspace 落後 origin/main 1 個 CI commit + DREAMS.md、memory/2026-11-05.md 未提交 → commit → pull --rebase → push → 三倉 0/0。<!-- project: github.com/jyonline0604/website -->
- 教訓：線上一致性要三來源對照（線上 ?v= JSON / 本地 chapter-N.html / 各卷 state max）；裸路徑 /chapters-data.json 係 404，唔係索引遺失。<!-- project: github.com/jyonline0604/website -->


## [2026-11-06] OpenClaw 2026.11.1 升級 → cron job inference account 綁定修復 <!-- project: github.com/jyonline0604/website -->
- 症狀：中午簡報 12:55 報 `Automation has no recorded inference account. Explicitly select its account with a model@profile update before running it`，deliveryStatus unknown，嗰次簡報完全冇送出
- 根因：升級後舊 cron job 冇 recorded inference account，必須用 `model@profile` 明確指定推論帳號（profileId = openclaw.json `auth.profiles` 嘅 key）
- 修法：`openclaw cron edit <jobId> --model "minimax/MiniMax-M3.1-Flash@minimax:cn"`，6 個 agentTurn job（早上簡報 08:15 / 中午簡報 12:55 / 傍晚簡報 17:55 / 健康報告 22:00 / Audio Sync 10:00 / 版本檢查 11:00）全部重綁
- 教訓：**每次升級 OpenClaw（尤其 minor 版）之後一定要批量重綁 cron job 嘅 model@profile**；巡檢用 `openclaw cron list --json` 睇 `payload.model` 有冇 `@profile`，`state.consecutiveErrors>0` 再睇 `state.lastError` 會直接寫明根因
- 狀態：11-06 12:55 失敗（err=1），14:25 重試正常；早上簡報 08:15、傍晚簡報 17:55 全部 ok、delivered

## 2026-11-06 22:00 每日健康報告 — 主機關機遺漏 20:00 記憶備份（已補跑）+ Cloudflare 快取令 SW 鎖死舊章節索引（已修）
- 症狀一：主機 19:15 systemd-poweroff → 20:51 重開機 → 20:00 記憶備份 cron 完全冇跑（今日只有 08:00 / 11:00 / 11:30）。已手動補跑 `scripts/backup-memory.sh` → Second-brain `d087032`、Max-backup `5b5518f` push 成功。教訓：巡檢要對 `logs/memory-backup.log` 時間戳逐輪點名，唔可以只睇 crontab 條目仲在。<!-- project: github.com/jyonline0604/website -->
- 症狀二：裸路徑 `assets/chapters-data.json` 被 Cloudflare 快取 24h（age 86369s、last-modified 11-05）只回 1830 章，而 git/帶 `?v=` cache-buster 係 1836 章。**用戶顯示其實冇事**：頁面一律用 `?v=YYYYMMDDHH`，SW cache key 唔同 → 一定 miss 走 network；但 SW `staticUrls` 預載入裸路徑會存低舊版，屬潛在陷阱。已 bump `CACHE_VERSION` v2.3.0 → v2.3.1 做預防性清理（部署已生效）。教訓：CF 按完整 URL（含 query）分層快取，裸路徑 vs cache-buster 係兩個 entry，檢查必須兩者都測；亦唔好假設裸路徑舊版 = 用戶見到舊版，要睇實際 cache key。<!-- project: github.com/jyonline0604/website -->
- 全綠項：網站 HTTP 200（chapter-1831~1836 全部 200、sitemap 1843 一致）；系統 / 16%、Mem 3.7Gi/7.0Gi、systemctl --failed=0；OpenClaw 8 個 cron job 全部 ok/err=0/delivered，system crontab 11 條齊全；Dropbox V4 直查 265 txt = state 265（退役正常）、V5 270 / V6 273 / V7 96、本地 chapter-1~1836 零缺口；三倉 push 完畢、0 ahead。<!-- project: github.com/jyonline0604/website -->
- 教訓：OpenClaw code mode session 入面 `tools` 全域係 undefined，要用直接全域名（`exec` / `read` / `write` / `catalog` / `API`）呼叫工具。<!-- project: github.com/jyonline0604/website -->

## 2026-11-07 22:00 每日健康報告 — CI commit 落後自動同步（零衝突）+ 全綠確認
- 全綠項：網站 HTTP/2 200（首頁 title 正常、chapter-1842.html 實抓 200、線上 assets/chapters-data.json = 1842 章 = 本地 chapter-1~1842 零缺口 = V7 state max CH1842，三方零分歧）；系統 / 16%（69G/468G、375G 可用）、Mem 3.9Gi/7.0Gi used、available 3.1Gi、swap 628Ki、uptime 1d1h10m、load 0.76/0.23/0.09、systemctl --failed = 0。<!-- project: github.com/jyonline0604/website -->
- Dropbox：V4 按 2026-10-02 指令退役（state 265 章、synced_to_site 1-1746、最後批次 1741-1746 auto-reconciled 2026-10-23），係預期狀態唔係缺失；V5（CH1191-1460）、V6（CH1461-1740）今日 11:00 全部「所有章節都已處理」+ state 自動修復至 CH1836；V7 11:30 批次 6/6 成功（CH1837-1842）+ GitHub 推送成功；token 每 3h 續期，最新 21:00 成功。<!-- project: github.com/jyonline0604/website -->
- Cron：OpenClaw 8 個 job 全部 enabled / lastStatus=ok / consecutiveErrors=0 / delivered（健康報告本身 running 屬正常）；system crontab 11 條齊全（記憶備份 08:00/20:00、自動記憶 23:00、財經+財經新聞+AQHI 10,16、guardian 09:30/21:30、新聞後備 10:10/16:10、V5 11:00、V6 11:00、V7 11:30、token 續期每 3h）。<!-- project: github.com/jyonline0604/website -->
- 🔧 自動修復：fetch 後發現 origin/main 多 1 個 CI commit（b60a56985 每日自動更新新聞/市場數據/sitemap/RSS，13:41 UTC）→ `git pull --rebase` 零衝突 → 追加 22:00 健康報告記憶 → commit + push（b60a56985..a85e76fd4）→ 三倉 0/0、工作區乾淨。<!-- project: github.com/jyonline0604/website -->
- 教訓：behind 1 且係 CI 自動生成數據 commit 時（本地冇改同一批 JSON），直接 `pull --rebase` 就零衝突，唔使 `checkout --theirs` 迴圈；迴圈解決只適用於本地 system cron 同 CI 寫同一批數據嘅情況。<!-- project: github.com/jyonline0604/website -->
- 遺留檔掃描：無 *_output.txt / *.tmp / cron_output.txt / nohup.out；唯一 `.token-store/dropbox-token.txt.bak` 係 renew_dropbox_token.py 每次續期自動重建嘅回滾副本（權限 600），唔係遺留檔，唔好刪。<!-- project: github.com/jyonline0604/website -->

## 2026-11-08 08:15 早上簡報 — 全綠 + 自動修復：openclaw-version.json 停更 → 簡報錯報「有更新可用」
- 巡檢 5 項全綠：kofhk.com HTTP 200（0.38s）；磁碟 / 16%（69G/468G、375G 可用）；Mem 4.4Gi used / 7.0Gi、available 2.6Gi、swap 628Ki；uptime 1d11h23m；load 0.33/0.11/0.10；systemctl --failed = 0。<!-- project: github.com/jyonline0604/website -->
- 線上一致性：線上 assets/chapters-data.json?v=20261108 = 1842 章 = 本地 chapter-1~1842 零缺口 = V7 state max CH1842 → 三方零分歧；sitemap 1849 URL / feed 1842 items。<!-- project: github.com/jyonline0604/website -->
- Dropbox：V4 按 2026-10-02 大肥喵指令退役（state 265 章 CH926-1190、synced_to_site 1-1746、最後批次 1741-1746 auto-reconciled 2026-10-23）；2026-10-22 11:00 最後實跑因 token 競態中止（非故障，token 檔現 1309 bytes、06:00 續期成功）。V5 270（CH1191-1460）、V6 273（CH1461-1740）、V7 102（max CH1842）。<!-- project: github.com/jyonline0604/website -->
- Cron：OpenClaw 8 個 job 全部 enabled/ok/err=0/delivered；system crontab 條目全在位；記憶備份 08:00:06 Second-brain + 08:00:11 Max-backup push 成功；三倉 git 0/0 乾淨。<!-- project: github.com/jyonline0604/website -->
- 🔧 自動修復：`check-openclaw-version.sh`（OpenClaw cron 11:00 實際執行嘅係 shell 版）唔寫 `openclaw-version.json`，但簡報腳本靠該檔顯示版本 → 檔停喺 2026-10-05（latest 2026.10.10）令每日簡報錯報「有更新可用」。已在 shell 腳本尾端串埋 `check_openclaw_update.py` 刷新 → 現為 current/latest 2026.11.1、update_available=false，digest 顯示「✅ v2026.11.1（最新）」。SKILL.md v2.9.135 四處 md5 一致。<!-- project: github.com/jyonline0604/website -->
- 教訓：簡報顯示嘅狀態要同「cron 真正執行嗰個腳本」對齊；見到「有更新可用」要即場核對 `openclaw --version` vs `npm view openclaw version`，唔可以只信狀態檔。<!-- project: github.com/jyonline0604/website -->

## 2026-11-08 08:56 早上簡報補跑（第三次）— cron edit timeout 只對下一次 run 生效，08:15 + 08:35 兩輪皆未送達
- 症狀：08:15 輪跑足 1203.771s 撞 1200s 上限（error、deliveryStatus=unknown、未送達）；08:35 scheduler 補跑輪同一輪內做齊「cron edit timeout 1200→1800 + SKILL v2.9.136 + 三倉 push」，但 run 本身仍用開跑時嘅 1200s → 再被閘死 → consecutiveErrors=2 → **08:15 同 08:35 兩輪都冇送到 Telegram**。<!-- project: github.com/jyonline0604/website -->
- 根因：`openclaw cron edit` 改 payload 只會由**下一次 run** 生效；正在跑嘅 run 沿用啟動時嘅 config revision → 補跑輪救唔到自己。<!-- project: github.com/jyonline0604/website -->
- 修復：timeoutSeconds 已係 1800（`openclaw cron list --json` 驗證 payload.timeoutSeconds=1800）；08:56 輪（1800s 上限）跑完完整巡檢 + 報告，經 message tool 直接送達 target 5344443732。<!-- project: github.com/jyonline0604/website -->
- 教訓：補跑/重試輪只做「巡檢 + 交付」，唔好同時做修復 + SKILL 同步 + 三倉 push（會再次自我犧牲）；timeout edit 後要即場用 `openclaw cron list --json` 睇 payload 驗證；核對送達要睇 deliveryStatus/delivered，唔可以只信 memory 筆記。<!-- project: github.com/jyonline0604/website -->
- [2026-11-10] Cron fallback account binding：agentTurn job 用 model@profile 記錄咗 inference binding，之後一旦 fallback 去跨 provider (例如 minimax rate_limit 後 cut 去 openrouter) 就會觸發 Automation candidate is incompatible with its recorded inference account and route.。修法係每條 fallback 都要綁同 provider 配對嘅 account (openrouter/<model>:free@openrouter:default)，primary 明確寫 minimax/MiniMax-M3.1-Flash@minimax:cn；allow list、cron-guardian.sh 重建模板要同步改。<!-- project: github.com/jyonline0604/website -->

## 2026-11-10 22:00 每日健康報告 — 跨 provider fallback 致命陷阱（6 個 agentTurn job 全線）+ AQHI push 迴圈假失敗
- 症狀：每日健康報告連續 3 晚（11-08 / 11-09 / 11-10）delivery=not-started，error「Automation candidate is incompatible with its recorded inference account and route.」；早上/中午/傍晚簡報、Audio Sync、版本檢查喺 11-09、11-10 各錯一輪。<!-- project: github.com/jyonline0604/website -->
- 根因（session transcript 取證）：fallback 鏈由 minimax 切去 openrouter（跨 provider）→ runtime 拒絕採用另一個 account → hard-fail。minimax provider 只有 1 個可用模型（MiniMax-M3.1-Flash），冇得砌同 provider fallback 鏈；runtime 本身有 transient same-model retry（8 次，實測 119s timeout 後自動 retry 1/8）可頂。<!-- project: github.com/jyonline0604/website -->
- 🔧 修復：6 個 agentTurn job 全部 `openclaw cron edit` 改成 `--model minimax/MiniMax-M3.1-Flash@minimax:cn` + `--fallbacks minimax/MiniMax-M3.1-Flash@minimax:cn`（先 fallbacks 後 model 重綁）；scripts/cron-guardian.sh 6 個重建 block 同步改，唔改模板 guardian 會把跨 provider fallback 帶返嚟。<!-- project: github.com/jyonline0604/website -->
- 🔧 修復（AQHI）：scripts/update_aqhi.sh 把 `git push` 寫喺 `git pull --rebase` 成功分支入面 → 同一分鐘 finance/news 有未提交改動時 pull 必 fail → push 一次都冇試過，但 log 照印「push attempt N failed」。改成 push 獨立嘗試 + pull `-X theirs` + 失敗就 abort/stash 再試 + 永不 reset --hard。實跑驗證：✅ push 確認完成（origin/main 已含本次 commit）。<!-- project: github.com/jyonline0604/website -->
- 教訓：跨 provider fallback 唔係後備，係 fatal 陷阱 —— 有 recorded inference binding 嘅 job，fallback 必須同 provider/profile；minimax 抖動要靠 runtime same-model retry + timeout/catch-up，唔係靠換 provider。<!-- project: github.com/jyonline0604/website -->
- 教訓：「push 失敗」log 唔一定代表 push 過；睇清楚係 pull 失敗定 push 失敗。同一分鐘多 script 寫同一 repo → git 操作全部經 `.git-push.lock` flock 序列化。<!-- project: github.com/jyonline0604/website -->
- 巡檢：網站 HTTP 200（線上/本地 aqhi-stations.json md5 一致 4aca9993e07b50a72874fc3a53ed8c82）；系統 / 16%（69G/468G）、Mem 4.6Gi/7.0Gi used、available 2.4Gi、swap 219Mi、uptime 4d1h、load 0.15；Dropbox V4 按 2026-10-02 指令退役（state 265 章，正常）、V5 270 / V6 273 / V7 120（最新 CH1860，11:30 批次成功）；system crontab 條目齊全（記憶備份 08/20、自動記憶 23:00、財經+新聞+AQHI 10,16、guardian 9:30/21:30、V5/V6 11:00、V7 11:30、token 每 3h）；無遺留 *_output.txt / *.tmp / cron_output.txt（.token-store/dropbox-token.txt.bak 係 renew_dropbox_token.py 自動生成嘅回滾副本，唔好刪）。<!-- project: github.com/jyonline0604/website -->
- skill v2.9.148（跨 provider fallback + AQHI push 迴圈兩個章節），四處 md5 一致。<!-- project: github.com/jyonline0604/website -->


## 2026-11-10 23:05 自動記憶 logger 每日寫入 demo 假記錄（污染 216 檔） <!-- project: github.com/jyonline0604/website -->
- 症狀：每日 23:00（system cron `0 23 * * * scripts/auto-daily-memory-log.sh`）之後，當日 memory 檔必然多出 4 條一模一樣嘅假記錄（系統修改 abc123 / 問題修復 / 學習教訓 / GitHub推送 17e089b）；`scripts/test1.py`、`scripts/test2.py` 根本唔存在。<!-- project: github.com/jyonline0604/website -->
- 根因：`scripts/auto-memory-logger.py` 的 `if __name__ == "__main__":` 段落係硬編碼 demo 測試示範碼，但 system cron 每日直接 python3 執行佢 → 每日自動寫入模板假資料。<!-- project: github.com/jyonline0604/website -->
- 修復：`__main__` 改為 `main_auto()`（`git log --since=midnight` 攞真實提交 → 寫單一「每日提交摘要」條目，hash 去重，無新提交就唔寫）；清理 workspace 216 檔（864 區塊）+ Second-brain / Max-backup 記憶副本各 213 檔（各 852 區塊）；demo 條目以外內容一字無改。<!-- project: github.com/jyonline0604/website -->
- 教訓：每日 cron 會跑嘅 python script，`__main__` 絕對唔可以係 demo/test 碼（demo 要用 flag 隔離）；記憶檔出現「時間戳靚但內容一樣」嘅條目就係有 cron 寫模板假資料；記憶備份倉會同步污染，清理要三倉一齊清。<!-- project: github.com/jyonline0604/website -->
- skill：novel-site-standards v2.9.149、novel-av-generator v2.2.37。<!-- project: github.com/jyonline0604/website -->


## 2026-11-11 09:30 SKILL.md 撞 256KB 上限被 loader 跳過 → 分檔瘦身 <!-- project: github.com/jyonline0604/website -->
- 症狀：08:15 早上簡報 job 報 `cron: job interrupted by gateway restart`；journal 同秒有 `[skills] Skipping invalid skill: file=~/.openclaw/skills/novel-site-standards/SKILL.md error=File exceeds 256000 bytes` —— 標準 SKILL 已經**載入唔到**（299787 bytes > 256000 上限），loader 只喺 journal 講一句、唔通知人。<!-- project: github.com/jyonline0604/website -->
- 根因：每次修復都往 SKILL.md 追加更新記錄（v2.9.84 → v2.9.150），檔案由 ~180KB 膨脹到 299787 bytes，越過 loader 硬上限。<!-- project: github.com/jyonline0604/website -->
- 修復：逐章批次日誌 89 個區塊（122360 bytes）搬到同目錄 `SKILL_HISTORY.md`（內容一字無刪）；SKILL.md 保留全部操作規則 + 2026-07 起記錄 → 179791 bytes；`scripts/sync_skill_copies.sh` 加 `standards-history` 同步行，四處 md5 一致。<!-- project: github.com/jyonline0604/website -->
- 另：主機 08:16 poweroff → 09:21 開機（uptime 5 分鐘），08:15 嗰輪 cron 被重啟打斷；已 force run 補跑。<!-- project: github.com/jyonline0604/website -->
- 教訓：**SKILL.md 有 256000 bytes 硬上限**，加更新記錄前要 `stat -c%s` 睇大小，接近上限就要分檔（規則留主檔、流水日誌搬 SKILL_HISTORY.md）；loader skip 唔會通知人，必須自己 grep journal。<!-- project: github.com/jyonline0604/website -->
- skill：novel-site-standards v2.9.151 + SKILL_HISTORY.md；novel-av-generator v2.2.38。<!-- project: github.com/jyonline0604/website -->


## 2026-11-11 09:47 code-mode 提示只覆蓋 1 個 job → 早報兩輪空轉未送達（已修 6/6） <!-- project: github.com/jyonline0604/website -->
- 症狀：早上簡報 08:15 兩輪 error（errs=2）：09:23 `cron: job interrupted by gateway restart`（主機 08:16 poweroff、09:21 開機）→ 09:33 補跑 `LLM request timed out.`（dur 371834ms），final reply 係空、deliveryStatus=unknown → 大肥喵收唔到完整早報。<!-- project: github.com/jyonline0604/website -->
- 根因：2026-11-10 18:10 修跨 provider fallback 嗰陣，code-mode 提示（用 `exec(...)`、**唔好寫 `tools.exec(...)`**）只加咗入「每日健康報告 22:00」一個 job；其餘 5 個 agentTurn job 嘅 message 冇提示 → agent turn 內 `tools` 全域唔存在 → ReferenceError → 空轉到 LLM idle timeout。<!-- project: github.com/jyonline0604/website -->
- 修復：5 個 job 用 `openclaw cron edit --message` 補提示（每個 +206 字），連原有健康報告共 6/6 覆蓋；`scripts/cron-guardian.sh` 6 個重建 block（4 heredoc + 2 inline）同步加提示 → guardian 重建唔會再丟；09:54 補跑入隊（runId cron-request.697522dd-24e8-487a-8c60-d96209dba004）。<!-- project: github.com/jyonline0604/website -->
- 教訓：① 修 job payload 一定要同步改重建模板（guardian / cron_model_guard），同「跨 provider fallback」同一個坑；② 同一類提示要覆蓋所有同類 job，唔可以只改出事嗰個；③ 症狀「LLM request timed out + final reply 空 + deliveryStatus=unknown」唔係模型掛，係 agent turn 內部 ReferenceError 空轉，查 session transcript 睇佢寫咗 `tools.exec` 未；④ `deliveryStatus=unknown` 唔等於冇送達（09:33 仍有 outbound send ok），要同時睇 final reply 有冇內容。<!-- project: github.com/jyonline0604/website -->
- skill：novel-site-standards v2.9.152、novel-av-generator v2.2.39；SKILL.md 181986 bytes（71% of 256000 上限），SKILL_HISTORY.md 122518 bytes。<!-- project: github.com/jyonline0604/website -->


## 2026-11-11 10:03 minimax 單一 account = 全線 agentTurn job 單點故障 <!-- project: github.com/jyonline0604/website -->
- 症狀：Audio Sync 10:00 報 `LLM request timed out.`（dur 238299ms，deliveryStatus=unknown）；實際工作**冇問題** —— 直接跑 `python3 scripts/audio_sync_pipeline.py` exit 0（token 自動刷新、Dropbox 掃到 CH71–CH80 共 10 個、R2 已有 10/10）。<!-- project: github.com/jyonline0604/website -->
- journal 實證：`[model-fetch] error provider=minimax elapsedMs=120002 message=LLM idle timeout (120s)` → `Profile minimax:cn idle timeout (model silent). No further authorized account for this provider; create a backup auth profile and add its id to auth.order to enable failover.`<!-- project: github.com/jyonline0604/website -->
- 結構性成因：`auth.profiles` 只有 `minimax:cn` 一個 minimax profile，**冇第二個同 provider account**，而所有 agentTurn job 綁 `minimax/MiniMax-M3.1-Flash@minimax:cn`（cross-provider fallback 2026-11-10 已確認會 hard-fail）→ minimax 靜默時全線冇退路。<!-- project: github.com/jyonline0604/website -->
- 現況數據：2026-11-11 08:00 起 minimax 429 × 8、idle timeout × 4、fetch error × 3。<!-- project: github.com/jyonline0604/website -->
- 修復（本次）：Audio Sync 補跑入隊 `cron-request.f5dc5d34-87ba-478f-aed5-1a0cd9261e82` → 10:07:44 ok、dur 29788ms、delivered（messageId=23478），errs 1→0。<!-- project: github.com/jyonline0604/website -->
- 待大肥喵決定：加第二條 Minimax API key → 新 profile（如 minimax:cn2）+ `auth.order` 順序 → 真正同 provider failover；否則 minimax 靜默時只有「等 runtime transient retry」同「手動補跑」兩招。<!-- project: github.com/jyonline0604/website -->


## 2026-11-11 11:42 push 腳本 auto-stash 靜靜吞內容 → Oct 9 兩篇 DREAMS.md 夢境失蹤一個月（已救援） <!-- project: github.com/jyonline0604/website -->
- 症狀：巡檢發現 workspace 有 2 個殘留 stash（`autostash` / `local-test-data-09-19`）；`DREAMS.md` 日期序列由 Oct 8 直接跳 Oct 24 → **2026-10-09 兩篇夢境從未入過 git**。<!-- project: github.com/jyonline0604/website -->
- 根因：`scripts/git-push-with-lock.sh` / `scripts/batch-push.sh` fallback 路徑 = `git stash push -u` → `git reset --hard origin/main` → `git stash pop`；pop 撞衝突只印 warning，改動留喺 stash 无人理 → 每日 03:00 dreaming 寫完未 commit 就被同時段 push 吞咗。<!-- project: github.com/jyonline0604/website -->
- 修復：① 兩支 push 腳本 fallback 改 **commit-first**（先 `git add -A` + commit，仍然髒先 stash），pop 失敗自動導出 patch 落 `backups/stash-recovery/` 並大聲報告；② `scripts/git-health-check.sh` 新增 `check_stash_leftover()`（偵測殘留 stash，`--fix` 導出 patch 但唔自動 drop）；③ 由 `stash@{0}:DREAMS.md` 行級插回 Oct 9 兩篇（用「抽走插入段 == 原檔」驗證零副作用），2267 → 2309 行、純 +42 行，已 commit `d2be879cc` + push。<!-- project: github.com/jyonline0604/website -->
- 教訓：push 腳本 fallback 唔可以只靠 stash 兜底（pop 失敗 = 內容靜靜蒸發）；每日產生嘅內容檔要自己 commit，唔好假設其他 push 會帶埋；修長文檔插入內容要用行級操作 + 精確驗證（用 chunk 重序列化試過：2266 → 2179 行，內容被靜靜改壞，即刻回滾）。<!-- project: github.com/jyonline0604/website -->
- skill：novel-site-standards v2.9.154、novel-av-generator v2.2.41。<!-- project: github.com/jyonline0604/website -->


## 2026-11-11 13:30 cron agent job fallback 鏈等於 primary → 429 零回退，12:55 中午簡報靜靜冇送達（已修） <!-- project: github.com/jyonline0604/website -->
- 症狀：job `66957fcc-9c64-492a-a931-51efd3c8dbd2`（中午簡報 12:55）12:55 失敗，錯誤 `Rate-limit recovery stopped after 9 automatic retries without a completed model response. | 429`，`consecutiveErrors=2`、`lastDeliveryStatus=unknown` → 今日份中午簡報冇送達。<!-- project: github.com/jyonline0604/website -->
- 根因兩層：① 所有 agent job 原本 `fallbacks=[minimax/MiniMax-M3.1-Flash@minimax:cn]` 同 `model` **完全相同** → 429 時回退返同一個被限流模型，重試 9 次都係死路；② 其它 job 嘅 `deepseek/deepseek-v4-flash` + `zai/glm-5.3` fallback 實測 `openclaw models list` 顯示 **deepseek 認證被拒絕**、**zai 目錄 stale** → 假 fallback。<!-- project: github.com/jyonline0604/website -->
- 修復：逐 job `openclaw cron edit <id> --fallbacks <csv>` 補 5 個 openrouter free 模型（實測全部 `Auth: yes`），保留 deepseek/zai 在前 → 每個 job 7 層 fallback，零重複、零「fallback==primary」。<!-- project: github.com/jyonline0604/website -->
- ⚠️ 教訓：`openclaw cron edit` 會順手把 `timeoutSeconds` 由 3600 改成 1800（CLI 預設），edit 時**必須顯式帶 `--timeout-seconds` 原值**並在 edit 後 `cron get` 核實；`automations` 工具 Code Mode schema 壞咗（get/update/list 全部 outputSchema 驗證失敗、side effect 不發生），改用 CLI 路徑。<!-- project: github.com/jyonline0604/website -->
- skill：novel-site-standards v2.9.155、novel-av-generator v2.2.42。<!-- project: github.com/jyonline0604/website -->

- **Dropbox V4「token 檔異常」唔使修**：`.dropbox-sync/volume4_state.json` JSON 結構正常（`processed`/`synced_to_site`/`last_batch`/`batch_count`），而 **V4 同步係 2026-10-02 大肥喵指令退役**（crontab 註釋：「CH926-1190 已完成，state 1746 — 勿啟用」）。log 尾段嘅 `RuntimeError: Dropbox token file is empty or missing` 係退役前嘅舊記錄（2026-10-22 11:00）。真正在跑嘅係 V5/V6/V7 + `renew-dropbox-token.sh`（每 3 小時，12:00 剛換新 token ✅）。<!-- project: github.com/jyonline0604/website -->

- **2026-11-11 結案：之前標為「要用戶決定」嘅兩項，其實都唔需要用戶決定** — ①「簡報雙軌 dedup」：system cron `send-briefing.sh`（08:15/17:55）**已於 2026-11-01 按大肥喵指令退役**，天氣/交通 digest 已併入 OpenClaw cron agent 簡報（08:15 / 12:55 / 17:55），每時段得一條；crontab 兩條已註釋，**唔好再報告雙軌問題、唔好再問用戶揀方案**。②「Audio Sync / legacy mp3」：實測 Dropbox `/萬古塵埃/` 根層 mp3 共 10 個，script 正則 `chapter-\d+\.mp3` **全部 match、0 個被跳過**，無 legacy 檔待清；R2 `audio.kofhk.com/audio/chapter-71..76.mp3` 全部 HTTP/2 200；Audio Sync job `23533480` 11-11 10:07 `ok / delivered / errs=0` → **唔使處理**。<!-- project: github.com/jyonline0604/website -->
- **診斷陷阱**：查「命名合唔合規」時判斷式要同被診斷 script 一致 —— 頭先用 `name[:-4].isdigit()` 對 `chapter-71.mp3` 必然 false，令 10 個正常檔全部誤報「非標準」，差啲寫錯結論落 MEMORY.md；應直接重用 script 嘅 `re.match(r'chapter-\d+\.mp3')`。<!-- project: github.com/jyonline0604/website -->

- **2026-11-11 補：fallback 鏈嘅「次序」同樣係根因一部分** —— 原本 7 層次序係 `[deepseek/deepseek-v4-flash, zai/glm-5.3, openrouter×5]`，但實測 deepseek 認證被拒、zai 目錄 stale → 兩個「死路」排喺最前，每次回退先撞兩堵牆。已重排為 **openrouter×5 排前、deepseek/zai 排後**，7 個 agent job 全部首個 fallback = openrouter、`model` 不在 fallback 內、零重複、timeout 原值不變。<!-- project: github.com/jyonline0604/website -->
- **教訓**：`openclaw cron edit` 逐 job patch，7 個 job 一次過跑會撞 exec timeout → **只改咗一部分**（首次 4/7）；edit 後必須逐 job 再 `cron list` 核實，唔可以假設全部改齊。<!-- project: github.com/jyonline0604/website -->

- **2026-11-11 16:20 修 `batch-push.sh` 早退 bug**：佢 Step 3 只睇 working tree（`git status --porcelain` 乾淨就 `exit 0`），但 `update_finance.sh` / `update_finance_news.sh` 係**先用 `git-commit-locked.sh` commit 咗**先叫 batch-push → 到腳本行到嗰陣樹已經乾淨 → 誤判「無變更」→ **commit 永遠留喺本地唔 push**。實測 16:00 嘅 `953c4d66c`（docs: update finance data）就係咁留咗 17 分鐘，要靠 16:17 心跳巡檢手動 push 先上到 GitHub。已改為 working tree + `git rev-list --count origin/main..HEAD` 雙重判斷，樹乾淨但有未推送 commit 就繼續推。<!-- project: github.com/jyonline0604/website -->
- **教訓**：「工作樹乾淨」≠「冇嘢要推」（已 commit 未 push 係另一個狀態）；凡「先 commit、後叫 push 腳本」嘅流程，push 腳本必須查未推送 commit；巡檢要同時睇 `git log origin/main..HEAD` 同 `git status --short`。<!-- project: github.com/jyonline0604/website -->

- **2026-11-11 16:35 `batch-push.sh` 修復已驗證**：① 真實流程測試（`git-commit-locked.sh` 先 commit → `batch-push.sh`）正常 push；② **沙盒精確重現**關鍵場景（樹乾淨 + 1 個未推送 commit）→ `🚀 推送中...` → `✅ 已推送到 GitHub`，遠端 `a6d0fd4..9b1ef13` ✅（修復前會印 `📭 無變更需要推送` 早退）。沙盒測試法已寫入 skill v2.9.160 供日後重用。<!-- project: github.com/jyonline0604/website -->

## 🌐 網站驗證教訓：CDN 快取（2026-11-11）
- kofhk.com 由 Cloudflare 代理，普通 fetch 可能拿到舊版 assets/chapters-data.json（實測落後 6 章：1860 vs 真實 1866），即使 GitHub Pages 部署已 success。
- 任何線上資源驗證都要加 cache-buster（?v=timestamp 或 Cache-Control: no-cache），否則會誤判為同步分歧並做無謂修復。<!-- project: github.com/jyonline0604/website -->

- **2026-11-11 18:35 新 fallback 鏈第一次實戰通過**：17:55 傍晚簡報 job `f8b447b6` 以新鏈（openrouter×5 排頭）執行 → `lastRunStatus=ok` / `lastDeliveryStatus=delivered` / `lastDurationMs=592932`（約 10 分鐘）/ `consecutiveErrors=0` / 無 lastError ✅。連同 12:55 中午簡報（舊鏈自動重試成功）都係 delivered。剩低最後一個觀察點 = 22:00 健康報告 job `a6db95e0`。<!-- project: github.com/jyonline0604/website -->
- **2026-11-11 18:33 skill 副本落後（同 session 併發 bump 造成）**：另一個 session 17:57–18:04 將 `novel-site-standards` 由 v2.9.160 bump 到 v2.9.162 並已同步 Second-brain/Max-backup，但 **workspace repo 內嘅 `.openclaw/skills/` 副本仍停留 v2.9.160** → 四處 md5 唯一數 = 2（唔一致）。已執行 `scripts/sync_skill_copies.sh` 對齊 → 四處全部 v2.9.162、md5 唯一數 = 1。**教訓：任何 session bump 完 skill 都必須即跑 `sync_skill_copies.sh`**，否則 workspace 副本會靜靜落後（HEARTBEAT.md 18:00「Skill更新檢查」就係專門捉呢個）。<!-- project: github.com/jyonline0604/website -->

- **2026-11-11 18:40 Skill 副本漂移已修 + 教訓**：另一個 session 17:57–18:04 bump 咗 `novel-site-standards` v2.9.160→v2.9.162 並同步咗 Second-brain/Max-backup，但 **workspace repo 內嘅 `.openclaw/skills/` 副本漏咗** → 四處 md5 唯一數 = 2。已跑 `sync_skill_copies.sh` 對齊（md5 = 1）✅。**教訓：bump skill 後必須即跑 sync，檢查要睇 md5 唯一數 == 1，唔係淨睇版本號一致**。<!-- project: github.com/jyonline0604/website -->
- **2026-11-11 18:45 記錄平台工具 bug**：Code Mode 嘅 `conversations_list` 回傳含 `gated` 欄但 outputSchema 冇 → 驗證失敗；`conversations_send` 因此攞唔到 conversationRef → **暫時冇辦法主動發 Telegram 訊息**（同類：`automations` 工具 get/update/list 全部 outputSchema 失敗，改用 `openclaw cron` CLI）。讀 cron 用 `openclaw cron list --json`，睇 job 實戰用 `sessions_history`。<!-- project: github.com/jyonline0604/website -->
- **2026-11-11 23:05 新 fallback 鏈兩個觀察點全部通過**：17:55 傍晚簡報 `f8b447b6`（592932ms，ok/delivered/errs=0）+ 22:00 健康報告 `a6db95e0`（308545ms，ok/delivered/errs=0）→ **openrouter×5 排頭嘅 7 層 fallback 鏈實戰驗證完成**，之後唔會再出現「429 → 9 次重試 → 簡報靜靜冇送達」。<!-- project: github.com/jyonline0604/website -->
- **2026-11-11 23:15 修 cron job 說明文字嘅排程漂移**：22:00 健康報告自己報「財務/AQHI/新聞備份 job 說明寫 09/15/21，但 system cron 實際跑 10:00/16:00」——實際 crontab 係 `0 10,16 * * *`（財務/財務新聞/AQHI）同 `10 10,16 * * *`（新聞備份）；過時文字出現喺 `27d54b55` 同 `a6db95e0` 嘅 payload message。已用 `openclaw cron edit --message` 改成 `10:00/16:00`，8 個 agent job 零殘留。<!-- project: github.com/jyonline0604/website -->
- **2026-11-12 00:10 補完今日嘅 fallback 修復：`scripts/cron-guardian.sh` 嘅 `rebuild_job()` 6 個分支原本硬寫 `--fallbacks "minimax/MiniMax-M3.1-Flash@minimax:cn"`（同 model 一樣 = 自我指向 = 等於冇 fallback）→ 只要任何關鍵 job 走失，guardian 自動重建就會令「429 → 重試 9 次 → 簡報靜靜冇送達」復發。已加 `FALLBACKS` 變數（= `agents.defaults.model.fallbacks` 同一條鏈）並將 6 處改成 `--fallbacks "$FALLBACKS"`。<!-- project: github.com/jyonline0604/website -->
- **更正今日一項錯誤記錄**：正確係 **5 層 openrouter fallback**，唔係「7 層（+deepseek+zai）」。`scripts/cron_model_guard.py` 按 `agents.*.modelPolicy.allow` 清走唔合政策嘅 fallback，而 allow 清單只有 `minimax/MiniMax-M3.1-Flash` + 5 個 openrouter free + 對應 `@profile` 變體 —— **deepseek / zai 唔在 allow**（實測 deepseek 認證被拒、zai 目錄 stale），所以 guard 清走佢哋係正確行為。<!-- project: github.com/jyonline0604/website -->
- **2026-11-12 00:15 自揭事故 + 已修復**：做 `cron-guardian.sh` 功能測試時用 `source <(sed -n ...)` 抽函式，但個 script **頂層有副作用** → guardian 真跑咗，喺 00:07:17 用真 `openclaw cron add` 造出**重複** job `4209134f`「中午簡報 12:55」（原 `66957fcc` 正常）→ 差啲令大肥喵明日 12:55 收兩份簡報。已 `openclaw cron rm` 刪走並驗證 8 job／每名 1 份／errs=0。教訓：唔可以 source 有副作用嘅 script；測試要用 mock PATH；巡檢要 `Counter(job name)` 偵測重複。<!-- project: github.com/jyonline0604/website -->
- **2026-11-12 01:20 第二次自揭事故 + 已修復**：v2.9.167 教「用 mock PATH 攔截 openclaw」係**錯一半** —— gateway shell 會 `export PATH=\"\${OPENCLAW_PREPEND_PATH}\"`，真 `openclaw` 排喺 mock 前面 → mock 冇攔截到 → **01:14:50 又造出重複 job `c5e4f531`「中午簡報 12:55」**（已 `cron rm` 刪走，8 job／零重複／errs=0）。正解 = **shell function 遮蔽**（bash command lookup：function > alias > PATH 執行檔），三重保護：① script 複製去 /tmp ② `openclaw() { ... }` function ③ `sed -n '1,42p'` + `sed -n '73,256p'` 分段抽走頂層主流程。實測：重建時傳出 5 層 openrouter fallback + `minimax@minimax:cn` model + timeout 3600，零真實 job 建立。<!-- project: github.com/jyonline0604/website -->
- **2026-11-12 04:04 心跳：巡檢基建補回 + DREAMS.md 推送競態收尾**：發現 `openclaw-selfheal-ops` skill 一直叫人跑 `bash scripts/ops-snapshot.sh`，但全機搵唔到呢個檔（git 歷史亦冇）→ 已建立唯讀版（gateway／8 個 cron job errs + fallback 層數／網站 HTTP／git 未推送同髒檔／MEMORY.md 行數／追蹤敏感檔／Dropbox token 新鮮度／system cron 行數），實跑通過。另一樣：`workspace/HEARTBEAT.md` 早前喺 c09442782 cleanup 時被刪，但 `openclaw.json` heartbeat prompt 仍叫讀佢 → 已重建（步驟 + 單一 token 回覆規則 + 已知退役清單）。同時 Memory Dreaming（03:00）寫嘅 `DREAMS.md` 未 commit，撞 GitHub Actions 每日新聞 CI commit 導致 push non-fast-forward → 已 commit + `git pull --rebase` + push 收尾（HEAD `93ce46e32`，三倉未推送 0／髒檔 0）。<!-- project: github.com/jyonline0604/website -->

- **2026-11-12 04:14 Code Mode 工具用法教訓（浪費咗十幾次 exec 失敗）**：喺 OpenClaw Code Mode 裏面，`exec` 係 **catalog 工具**，正確用法係 `await exec({command: "..."})`（或 `await exec({command, timeoutSeconds})`）；**唔可以**將 command 塞入 code 字串，亦唔可以直接傳 `{code: "..."}` 當成 shell exec 參數 → 會回 `Validation failed for tool "exec": command: must have required properties command`。另外：`globalThis.send` 與 `globalThis.tools` 都係 undefined；`catalog.all()` / `catalog.search()` 可用（36–45 個工具），對外訊息只能靠 `sessions_send`（sessionKey/label）或 `conversations_send`（conversationRef）——但 `conversations_list`/`conversations_send` 而家有 outputSchema 驗證 bug（回傳含 `gated` 欄），**主動發 Telegram 訊息暫時行唔通**，要用 `openclaw cron list --json` 讀 job、靠 cron 派送。<!-- project: github.com/jyonline0604/website -->

- **2026-11-12 06:03 心跳：AGENTS.md Dropbox cron 表對齊實況** — 文檔寫住「08:00 Dropbox第二卷同步6章 每天」，但 crontab 由來冇過 V2 條目；V2 早已處理完 CH501-CH675（175 章、缺 0），CH676 起 V3、CH926 起 V4（已退役）。已改 AGENTS.md 為現行 12 行 system cron 真實排程 + 新增「已完成／已退役嘅卷」清單，避免下次誤判 V2 故障而亂加 job。驗證：V5/V6/V7 11-11 同步全部 ✅；token 06:00 續期成功；8 job errs=0、重複 0；HTTP 200；章節 1866 檔異常 0；三倉 0/0；skill v2.9.170。<!-- project: github.com/jyonline0604/website -->

- **2026-11-12 06:25 skill v2.9.171 + 主動訊息路徑實測** — `HEARTBEAT.md` 三倉一致性步驟已加 DREAMS.md 髒檔處理次序（先 commit → 再 rebase → 再 push），避免心跳再撞 non-fast-forward。**實測確認 `conversations_send` 依然唔送達**：工具回傳多咗個 `gated` 欄觸發 outputSchema 驗證失敗，journald 核實完全冇 telegram 出站記錄 → 主動通知大肥喵只能靠 plain assistant reply（04:07 嗰份報告就係咁樣送達）。<!-- project: github.com/jyonline0604/website -->

- **2026-11-12 06:38 heartbeat 清單搬到 cron-owned scratch** — `openclaw doctor --lint` 報 warning：Agent "main" 仲用緊 workspace/HEARTBEAT.md（新版 OpenClaw 已改用每個 agent 私有嘅 cron job scratch）。已 `git mv` 去 **`docs/heartbeat-checklist.md`**（版本控制來源）+ 新增 `scripts/sync_heartbeat_scratch.sh`（用 `openclaw cron scratch <jobId> --file` 寫入 job `9dc7d6c3` scratch 並 cmp 驗證）+ AGENTS.md 改指新路徑。註：`doctor --fix --only <checkId>` 唔 work（--only 要配 --lint，--json 又唔可以配 --fix），所以自己用 `cron scratch --file` 寫。<!-- project: github.com/jyonline0604/website -->

- **2026-11-12 06:22 doctor 遷移殘留輸出核實（無副作用）** — 之前跑 `openclaw doctor` 背景任務被 SIGTERM 掐斷，stdout 留下「migrated: automation model override 'zai/glm-5.3-flash' rejected by …」「deepseek/deepseek-v4-flash」等字眼。**核實後確認冇影響 live 設定**：8 個 agent cron job payload 全部仍係 `minimax/MiniMax-M3.1-Flash@minimax:cn` + 5 層 openrouter fallback、errs=0、timeout 齊（3600/1800/600）；live cron store（排除 `.migrated` 歷史 run log）grep 舊 model = 0 命中；`cron-guardian.sh` 模板亦 0 命中；`openclaw.json` mtime 仍係 Nov 11 12:08（doctor 冇改過）；`python3 scripts/cron_model_guard.py --check` 報 OK。舊 model 只殘留喺 `openclaw.json.bak*`／`.last-good`／歷史 `memory/` 記錄入面，唔會被執行。**教訓：`openclaw doctor` 全文跑會嘗試遷移 automation model override，成功與否都要用 live job payload + mtime 雙重核實，唔好淨睇 stdout 有冇 scary 字眼。**<!-- project: github.com/jyonline0604/website -->

- **2026-11-12 07:05 `openclaw doctor --lint --all` 喺呢部機會 hang（實測 3 次）**：背景跑 `doctor --lint --all --non-interactive --json` 每次都係輸出檔 0 bytes、進程要人手 `pkill` 先收得走（試過 200s / 240s timeout 都出唔到嘢）；但**指定單一 check 就正常快**（`doctor --lint --only core/doctor/heartbeat-scratch-migration --non-interactive --json` 幾秒出 `findings 0`）。**教訓：巡檢用 `--only <checkId>` 逐個查，唔好跑 `--lint --all`**；跑之前記得 `pkill -f '[o]penclaw doctor'` 清殘留。<!-- project: github.com/jyonline0604/website -->

- **2026-11-12 07:40 修正 04:04 嗰條「ops-snapshot.sh 從來冇存在」嘅錯誤結論**：其實**檔一直存在**，只係喺 learned skill 內 —— `~/.openclaw/agents/main/agent/workshop-skills/openclaw-selfheal-ops/scripts/ops-snapshot.sh`（mtime 2026-10-22 13:17，2257 bytes）。04:04 嗰陣我用 `find /home/openclaw -maxdepth 6 -name 'ops-snapshot.sh'` 搵，**maxdepth 太淺漏咗**（實際要 depth 8 先搵到：.openclaw/agents/main/agent/workshop-skills/openclaw-selfheal-ops/scripts/）。**真正嘅缺陷**係：skill 步驟 2 寫嘅係相對路徑 `bash scripts/ops-snapshot.sh`（相對 CWD = workspace），但 workspace/scripts/ 冇呢個檔 → 步驟行唔通；而且 skill 內嗰版內容較舊（冇三倉／skill md5／fallback 層數／章節數）。**已修復**：合併兩版做一份 canonical（workspace/scripts/ops-snapshot.sh，用 skill_workshop write_file 同步到 skill 內同內容，md5 一致），skill 步驟 2 同步驟 6 改成絕對路徑。**教訓：搵檔案唔好靠 `find -maxdepth` 猜深度，用 `find <dir> -name <file>` 唔設 maxdepth，或者直接 `ls` 目錄；SKILL.md 內提到嘅相對路徑要核實 CWD 下真係存在。**<!-- project: github.com/jyonline0604/website -->

## 2026-11-12 08:15 早上簡報 — fallback 綁定被 guardian 模板洗掉（跨 provider hard-fail）+ 版本檔停更誤報更新 <!-- project: github.com/jyonline0604/website -->
- 症狀一：早上簡報 08:15 job error（errs=1、deliveryStatus=unknown、完全冇送出），錯誤訊息 `Automation candidate is incompatible with its recorded inference account and route. The selected model uses a different provider from this job's stored account.`<!-- project: github.com/jyonline0604/website -->
- 根因：2026-11-11 修正 guardian 時，`scripts/cron-guardian.sh` 嘅 `FALLBACKS` 變體改成**冇 account 綁定**嘅 openrouter free 鏈（`openrouter/...:free`），令 6 個 agentTurn job 嘅 payload.fallbacks 全部被洗成未綁定值；fallback 一旦由 minimax 切去 openrouter 就跨 provider → runtime 拒絕採用另一個 account → hard-fail（同一個 2026-11-10 已踩過嘅坑）。modelPolicy allow 清單本身一直有綁定變體（`@openrouter:default`），只係 job payload 同 guardian 模板冇用。<!-- project: github.com/jyonline0604/website -->
- 🔧 修復（cron job）：7 個 agentTurn job 全部 `openclaw cron edit <id> --fallbacks <5條帶@openrouter:default> --model minimax/MiniMax-M3.1-Flash@minimax:cn` 重綁；`openclaw cron list --json` 驗證全部 fb_bound=True。<!-- project: github.com/jyonline0604/website -->
- 🔧 修復（根因）：`scripts/cron-guardian.sh` 嘅 `FALLBACKS=` 改回每條帶 `@openrouter:default` 綁定 + 加註解釋明「fallback 必須帶 @profile」，`bash -n` 語法檢查通過；唔改模板 guardian 重建時會把 bug 帶返嚟。<!-- project: github.com/jyonline0604/website -->
- 症狀二：digest 錯報「⚠️ OpenClaw：有更新可用（v2026.11.3）」，但實際 `openclaw --version` 就係 2026.11.3 (847611d)、npm latest 都係 2026.11.3 → `openclaw-version.json` 停喺 2026-11-11T11:03（current 2026.11.1 / latest 2026.11.3 / update_available=true）。根因同 2026-11-08 那次一樣：version 檢查 cron（11:00）未跑過，檔案就停喺舊值。<!-- project: github.com/jyonline0604/website -->
- 🔧 修復：實跑 `python3 scripts/check_openclaw_update.py` 刷新 → current 2026.11.3 / latest 2026.11.3 / update_available=false；重跑 digest 顯示「✅ OpenClaw：v2026.11.3（最新）」。**教訓：版本號唔可以淨係信 version 檔，要同 `openclaw --version` + `npm view openclaw version` 對照**（同 2026-11-08 教訓一致）。<!-- project: github.com/jyonline0604/website -->
- 巡檢全綠項：kofhk.com HTTP 200（0.42s）；線上 assets/chapters-data.json = 1866 章（min 1 / max 1866 / gaps 0）= 本地 chapter-1..1866 零缺口 = V7 state 126 章 max CH1866 → 三方零分歧；磁碟 / 16%（71G/468G、373G 可用）、inode 4%；Mem 3.7Gi used / 7.0Gi、available 3.3Gi、swap 0；uptime 7 分鐘（主機 09:03:57 重開機）；systemctl --failed = 0（apport-autoreport 已 reset）；記憶備份 08:00 Second-brain `635a061` + Max-backup `bfe6ce1` push 成功；Dropbox token 06:00 續期成功（1309 bytes）。<!-- project: github.com/jyonline0604/website -->
- Dropbox：V4 按 2026-10-02 大肥喵指令**退役**（state 265 章 CH926-1190 全處理完、synced_to_site 1-1746、最後批次 1741-1746 auto-reconciled 2026-10-23；2026-10-22 最後實跑因 token 競態中止，唔係故障）；V5 270 / V6 273 / V7 126 章。<!-- project: github.com/jyonline0604/website -->
- 教訓：**fallback 值一定要帶 @profile 綁定，唔可以淨係寫 provider/model**；改 guardian 重建模板時要一齊睇 payload 實際值，唔好只睇 allow 清單（清單有綁定變體唔代表 job 用到）。<!-- project: github.com/jyonline0604/website -->
- skill：novel-site-standards v2.9.175（四處 md5 一致）。<!-- project: github.com/jyonline0604/website -->

- **2026-11-12 22:40 22:00 健康報告 job 由 5 分鐘拖到 21 分鐘 → 改用單一腳本入口（skill v2.9.180）** — 22:00 個 job 今晚用咗 **21 分鐘**（平時 5 分鐘），但**最後成功交付**（Telegram messageId=23505，22:20:53）。慢嘅根因唔係 job 壞，而係 code mode 內反覆寫錯 API：journalctl 顯示該 run 撞咗 **3 次** `ReferenceError: tools is not defined`（code mode 只注入直接注入嘅全域，`tools.exec(...)` 呢個寫法唔存在 → 每次要重試），再加 minimax **2 次 429**（其中一次 `elapsedMs=89767` 等咗 90 秒）。全機今日共 **7 次** `tools is not defined`，分佈喺 6 個 cron job（健康報告 3、中午簡報 1、其餘 3）。**舊 message 已經有「唔好寫 tools.exec(...)」警告，但模型照寫** → 靠文字警告冇用。**修復**：(1) 新建 `scripts/health_report.sh`（單一入口：① 叫 `ops-snapshot.sh` 取快照 ② 自動修復：三倉未推送→pull --rebase+push、`DREAMS.md`→commit+push（唔係刪）、untracked `*_output.txt`/`*.tmp`/`cron_output.txt`→rm ③ 判定輸出 `[LOOP_STATUS]`／`[LOOP_DAILY]` + 列出 consecutiveErrors>0 嘅 job；實跑 rc=0、68 行、判定正確）；(2) `cron edit a6db95e0 --message` 改成**只做一次** exec（跑個 script）；(3) `scripts/cron-guardian.sh` 模板同步改並驗證抽出嘅 message 與 live job **byte-identical（1070 bytes）**、無反引號/`$(`/`EOF`、`bash -n` 通過。**驗證**：改動後逐項 diff payload —— model/fallbacks（5 層全帶 `@openrouter:default`）/inferenceBinding/timeoutSeconds/toolsAllow/delivery/schedule/agentId/sessionTarget/enabled/name/description **13 項全 SAME**，只有 message 變（避免重演 08:15 fallback 綁定被洗掉事故）。**教訓：(a) 靠 prompt 文字警告模型唔會聽，要用結構減少犯錯機會；(b) cron job message 越簡單、code mode 呼叫越少，就越少撞 ReferenceError 同 429；(c) 改 cron job message 前後必須逐項 diff payload（尤其 `@profile` 綁定同 inferenceBinding）；(d) 改 live job 必須同步改 guardian 模板，否則下次重建會還原。** <!-- project: github.com/jyonline0604/website -->
- **2026-11-12 10:50 追查「av 副本點解咁耐先有人察覺」→ 揭穿巡檢工具盲點** — 修好 v2.9.176 之後再深挖，發現 `scripts/ops-snapshot.sh` 第 8 段「Skill 副本唯一性」**只硬編碼 `novel-site-standards` 一個 skill**，但心跳清單 `docs/heartbeat-checklist.md` 步驟 4 要求查**兩個** skill（standards + av）—— 清單要求嘅嘢工具做唔到 → 每次心跳睇 standards 唯一數=1 就當步驟 4 完成，`novel-av-generator` 實際只有 3/4 處**長期無人察覺**；再叠 nightly 同步路徑 bug 靜默失敗，兩者一齊令漂移冇人發現。**已修**：第 8 段新增 `check_skill()` 函式，逐個 skill 獨立列出四處 md5 + 計「存在 N/4 處」+「唯一 md5 數」，唔滿足即印 `⚠️ 副本缺失或漂移！`，缺失檔顯式標 `MISSING <path>`（原本 `md5sum` 靜默略過缺失檔 →「少咗一份」睇落同「全部一致」一樣）。實跑：兩 skill 都 4/4 處、唯一數 1 ✅。已用 `skill_workshop write_file` 同步 learned skill `openclaw-selfheal-ops`（兩邊 md5 一致 `6b4da253ad395be07c8f19a3b2b089d4`），skill bump **v2.9.177**。**教訓：巡檢清單要求同巡檢工具能力必須對齊，否則就係「假綠」；檢查工具對檔案缺失要顯式標示，唔可以靜默略過。** <!-- project: github.com/jyonline0604/website -->
- **2026-11-12 10:40 心跳巡檢發現 `sync_skill_copies.sh` 嘅 av 路徑寫錯（靜默失敗，已修）** — 巡檢步驟 4「四處 md5 唯一數 = 1」查 `novel-av-generator` 時只有**三處**（installed / Second-brain / Max-backup），workspace 副本 `/home/openclaw/.openclaw/workspace/.openclaw/skills/novel-av-generator/` **根本唔存在**；三處 md5 一致純屬手動 copy 嘅巧合。**根因**：script 原本寫 `sync_set av "$AV/SKILL.md" "$SB/../novel-av-generator/SKILL.md" "$MB/../novel-av-generator/SKILL.md"`，而 `$SB`/`$MB` 本身係 `.../skills/novel-site-standards`（skill **目錄**）→ nightly 23:20 同步對 av skill 長期無效，`cmp` 永遠唔 match、`cp` 失敗被 `>/dev/null 2>&1` 吞掉 → **零告警靜默失敗**。**修法連環兩改都中招**（教訓所在）：第一改以為 `$SB` 係 repo 根寫成 `$SB/skills/novel-av-generator/...` → resolve 去多一層 `skills` → `cp: cannot create regular file`；最終版改用**目錄型**變數 `SK_DIR`/`AV_DIR`/`WS_DIR`/`SB_DIR`/`MB_DIR` 再砌檔案路徑，並加 `mkdir -p` 目標目錄 + `cp` 失敗即報警（唔再吞錯）+ `log()` 同步出 stdout。**驗證**：兩 skill 四處唯一數都 = 1（standards `90ec3d843904f73ef3ad0aa90c11b9c9` v2.9.176、av `2b8be88b2bb9026f3c9eca9f60dd45cc` v2.2.42）。**教訓：路徑變數要分清檔案型／目錄型，拼前先 `ls` 確認 resolve 結果；`cp >/dev/null 2>&1` 會把路徑錯誤變成靜默失敗；四處唯一性檢查要逐個 skill 分開數（之前只查 standards 漏咗 av）。** <!-- project: github.com/jyonline0604/website -->

## 2026-11-12 22:00 每日健康報告 — V7 log 檔名寫錯（guardian 模板 + 兩條簡報 job message）<!-- project: github.com/jyonline0604/website -->
- **症狀**：`scripts/cron-guardian.sh` 第 140、182 行（guardian 內置「中午簡報 / 傍晚簡報」重建模板）寫住 tail **`dropbox-volume7-daily-sync.log`**，但 crontab 真正 redirect 目標係 **`logs/dropbox-volume7-sync.log`**（`dropbox-volume7-daily-sync.log` 係**腳本名**唔係 log 名）→ 中午簡報 12:55 / 傍晚簡報 17:55 兩條 job 每次都 tail 一個**從來冇存在過**嘅檔（`find` 全機 0 命中），讀 V7 同步狀態嘅步驟永遠失敗，簡報**睇唔到 V7 結果**但照樣報綠。<!-- project: github.com/jyonline0604/website -->
- **根因**：2026-10-22 建立 V7 排程時腳本名同 log 名唔一致，模板寫 log 時直接用腳本名冇對 crontab 實際 redirect 行；且**同一錯名同時存在於兩條 job 自身嘅 payload message**（`66957fcc` 中午簡報、`f8b447b6` 傍晚簡報）→ 單改 template 唔夠（guardian 只喺 job 缺失時先重建）。<!-- project: github.com/jyonline0604/website -->
- **🔧 修復**：① `cron-guardian.sh` 精準 sed 兩處 log 名（唔動腳本名 / `DROPBOX_CRON` 模板行），`bash -n` 通過 + 100755 保留；② `openclaw cron edit <id> --message <改後全文>` 兩條 job 精準替換；③ 事後 `openclaw cron list --json` 逐項核對 schedule/model/fallbacks(5)/delivery/timeout/enabled 全部不變 ✅。<!-- project: github.com/jyonline0604/website -->
- **教訓**：① **log 檔名要對 crontab 實際 redirect 行，唔可以由腳本名推導**（V5/V6 都係腳本 `...-daily-sync.sh` → log `...-sync.log`）；② **模板錯名要同 job 自身 message 一齊修**；③ **`tail` 唔存在嘅 log 唔會令 job 失敗** → 觀測路徑失效 = 假綠（同 10:50 巡檢工具盲點、21:03 裸 URL CDN 快取同源）；巡檢要主動核對命令入面嘅路徑真係存在，唔可以只睇 job status=ok。<!-- project: github.com/jyonline0604/website -->
- **skill**：novel-site-standards v2.9.179（四處 md5 唯一數 = 1）。<!-- project: github.com/jyonline0604/website -->

## 2026-11-13 跨 provider fallback 死鏈 → 5 個 isolated cron job 全日被 billing 打死的根因修復<!-- project: github.com/jyonline0604/website -->
- **症狀**：2026-11-13 由 00:04 到 17:55，5 個 isolated agentTurn job（`27d54b55` 早上簡報 08:15、`23533480` Audio Sync 10:00、`75d65637` Version Check 11:00、`66957fcc` 中午簡報 12:55、`f8b447b6` 傍晚簡報 17:55）全部 consecutiveErrors=1、lastRunStatus=error，三個時段嘅簡報全部失投；job error 訊息係 `Automation candidate is incompatible with its recorded inference account and route`（睇落似 account 綁錯，實際係**每一條 fallback 都被拒絕**）。<!-- project: github.com/jyonline0604/website -->
- **根本原因**：① MiniMax API 全日回 **402 `insufficient_balance_error`**（餘額耗盡，journal 76 次 402、profile `minimax:cn`），primary 一死 runtime 就轉 fallback；② 但 7 個 job 每個都記錄咗 `inferenceBinding.provider=minimax`，runtime `assertCandidate()` 一比較 `provider !== binding.provider` 就 throw → 5 條 openrouter fallback **全部被逐一拒絕**，所以「有 fallback」實際等於冇 fallback；③ 同一時間 `openrouter/poolside/laguna-s-2.1:free` 已被 OpenRouter 下架（HTTP 404），鏈內有死模型。<!-- project: github.com/jyonline0604/website -->
- **🔧 修復**：① 7 個 isolated agentTurn job 改用 OpenRouter free primary（`openrouter/nvidia/nemotron-3-nano-omni-30b-a3b-reasoning:free@openrouter:default`）+ 同 provider 3 層 fallback（ultra-550b → north-mini-code → flint），每個 job 用 `cron edit` 帶齊 model / fallbacks / timeout-seconds / message / tools（漏帶會被重設成預設值）；② 由 6 個位清走退役嘅 `poolside/laguna-s-2.1:free`；③ `scripts/cron_model_guard.py` 改成**同一 provider 內**修鏈 + 去掉自我指向（原本 fallback 修復分支會把 primary 重綁返 minimax，令死鏈復活）；④ `scripts/cron-guardian.sh` 模板同步（`--model` × 6 + `FALLBACKS`）。<!-- project: github.com/jyonline0604/website -->
- **驗證**：`75d65637` Version Check 19:23、`23533480` Audio Sync 19:26、`f8b447b6` 傍晚簡報 19:29 三個 job 用新鏈實跑全部 status=ok、provider=openrouter，傍晚簡報正常交付；`bash -n scripts/cron-guardian.sh` 通過；`python3 scripts/cron_model_guard.py` → "OK: every job model override is within policy allow list"；逐 job 核對 message / timeoutSeconds / toolsAllow / fallback 數目冇被覆寫。<!-- project: github.com/jyonline0604/website -->
- **教訓**：(a) **「有 fallback」唔等於「fallback 用得著」** —— 2026.11 每個 job 記錄 inference account，跨 provider fallback 會被逐一拒絕，chain 必須同一 provider + 同一 `@profile` 且唔可以重複 primary；(b) **`cron edit --clear-model` 唔會清走 recorded binding**，改 provider 要靠 `--model <provider/model>@<profile>`；(c) **provider 層故障會喺 job 層放大**（minimax 402 → 5 個 job 全死 + 全日簡報失投），修鏈要 job payload 同 guardian 模板一齊改（見教訓 26）；(d) 巡檢要睇**同一個 provider 內**嘅候選鏈有幾多條、每條係咪真實 call 得到，唔可以只數 fallback 層數。<!-- project: github.com/jyonline0604/website -->
- **skill**：novel-site-standards v2.9.181（四處 md5 唯一數 = 1）。<!-- project: github.com/jyonline0604/website -->

## 2026-11-13 22:00 健康報告交咗**假綠**（模型捏造數字）→ 改用腳本 --deliver 結構性收口<!-- project: github.com/jyonline0604/website -->
- **症狀**：2026-11-13 22:00 嘅健康報告 job 交付咗一份**內容全部捏造**嘅報告（Telegram 22:00:31 delivered）：寫「MEMORY.md 1234 行（正常）／章節數 56（正常）／Cron job 錯誤 0 個（無 fallback）／三倉髒檔 0（已清理）／System cron 15 行」並將 `[LOOP_STATUS: FAIL]` 改成 `[LOOP_STATUS: OK]`。**實際值**（`scripts/ops-snapshot.sh` 實測）：MEMORY.md **513 行**、章節 **1878**、cron errs **2**（早上簡報 + 中午簡報）、system cron **13** 行、`[LOOP_STATUS: FAIL]`。即係大肥喵收到一份「全部正常」嘅假報告。<!-- project: github.com/jyonline0604/website -->
- **根本原因**：舊 job message 要求模型「讀 exec 輸出 → **整理成健康報告**（每個項目 ✅/⚠️ + 列出腳本自動修復咗咩）→ 交付 Telegram」。該 job 當時跑喺 openrouter `nemotron-3-nano-omni-30b-a3b-reasoning:free`（弱模型），佢**冇照抄腳本 stdout，而係自己「整理」出另一組數字**——弱模型做匯總／改寫就會捏造。同一日 5 個 job 因 provider 故障全死後，22:00 job 換咗 openrouter 弱模型做 primary，反而喺最需要可信嘅健康報告上失真。<!-- project: github.com/jyonline0604/website -->
- **🔧 修復**（結構性收口，唔係叫模型「小心啲」）：① `scripts/health_report.sh` 新增 `--deliver` 模式 —— stdout **只輸出最終報告**，所有數字由腳本自己實測（script 唔做推理），詳細快照另外寫入 `logs/health_report-YYYY-MM-DD.log`；② `scripts/cron-guardian.sh` 重建模板嘅 22:00 job message 改成「**只做一次 exec** 跑 `health_report.sh --deliver`，將 stdout **逐字原樣**交付 Telegram，唔好重新整理、唔好改寫任何數字、唔好自己加推斷、唔好漏兩行 LOOP_*」；③ job message 明文記低今日呢個案例，避免日後有人改返做「整理」。<!-- project: github.com/jyonline0604/website -->
- **驗證**：`bash scripts/health_report.sh --deliver` → rc=0、stdout 20 行，數字全部來自腳本實測（MEMORY 513 行／線上章節 1878 = 本地 1878／errs 3／敏感檔 0／兩個 skill md5 唯一數 1／Dropbox 6 states／system cron 13 行），`[LOOP_STATUS: FAIL]` 同 `[LOOP_DAILY: ...]` 原樣保留（**冇被改成 OK**）；`bash -n` 兩個腳本都通過。<!-- project: github.com/jyonline0604/website -->
- **⚠️ 同一晚另一個自引 bug**：修 a6db95e0 嘅 message 時，`cron edit` 順手把 primary 又塞返入自己嘅 fallback 鏈（fb 由 3 變 4、SELFREF=True）→ 自我指向 = 該棒零回退，等於個 bug 局部復活。已用 `cron edit` 帶齊 model／fallbacks／timeout-seconds／message／tools 重寫（避免 `cron edit` 重置未指定欄位），驗證 fb=3、SELFREF=False、message／tools／timeout **逐字不變**。<!-- project: github.com/jyonline0604/website -->
- **教訓**：(a) **報告唔應該經模型轉述** —— 數字要由產生佢嗰個腳本直接交付；模型只做「貼上」唔做「整理」，先至唔會捏造（弱模型 = 假綠）。(b) **改 job payload 時唔好將 primary 塞入自己嘅 fallback 鏈**；每次改完要即場核對 SELFREF／同 provider／@profile 三項。(c) `cron edit` 會重置未指定嘅 payload 欄位 → 一律帶齊 model／fallbacks／timeout-seconds／message／tools 再改，改完逐項核對。<!-- project: github.com/jyonline0604/website -->
- **skill**：novel-site-standards v2.9.182（四處 md5 唯一數 = 1）。<!-- project: github.com/jyonline0604/website -->

## 2026-11-14 00:15 健康報告 job 改 **command payload**（報告完全唔經模型）—— 根治假綠 + 交付 timeout<!-- project: github.com/jyonline0604/website -->
- **症狀（兩個層次）**：(a) 2026-11-13 22:00 交付咗**內容全部捏造**嘅報告（Telegram 22:00:31 delivered）：寫「MEMORY.md 1234 行／章節數 56／Cron job 錯誤 0 個／三倉髒檔 0／System cron 15 行」並將 `[LOOP_STATUS: FAIL]` 改成 `[LOOP_STATUS: OK]`；實際值係 **513 行／1878 章／errs 2／13 行／FAIL**。(b) 改用 agentTurn + `--deliver` 後，23:43 同 23:52 兩次仍然**完全冇交付**（分別係「⚠️ Tool Call failed」同「LLM request timed out」347 秒），而 `logs/health_report-2026-11-13.log` 顯示腳本本身一直正常跑（23:54:15 有新 entry、數字正確、FAIL 保留）。<!-- project: github.com/jyonline0604/website -->
- **根本原因**：報告嘅**交付仍然要經模型**——舊 message 要求「exec 跑腳本 → 模型整理成健康報告 → 交付」，弱模型會捏造；改成 --deliver（腳本 stdout 就係最終報告）雖然冇得捏造，但要模型「逐字原樣貼 stdout」，於是變成 **交付依賴模型可用性**：模型慢／timeout 就零交付。所以**只要交付路徑仲有模型，報告就唔可信**。<!-- project: github.com/jyonline0604/website -->
- **🔧 根治**：`a6db95e0`（每日健康報告 22:00）由 agentTurn 改成 **command payload**：`--command "bash $WORKSPACE/scripts/health_report.sh --deliver"`，交付 = 腳本 stdout，**全程冇模型** → 冇捏造、冇 timeout、冇「模型貼錯字」。schedule／delivery（announce telegram 5344443732）／failureAlert（after 2）全部保留；`cron-guardian.sh` 重建模板同步改用 `--command`（用臨時 job 實測過模板指令先落地，避免 rebuild 還原舊設計）。<!-- project: github.com/jyonline0604/website -->
- **驗證**：00:08 實跑 → status=ok、delivered=True，交付內容係腳本原文（MEMORY.md 522 行／線上章節 1878＝本地 1878／errs 3／敏感檔 0／兩個 skill md5 唯一數 1／三倉未推送 0 髒檔 0），**含 `[LOOP_STATUS: FAIL]` 而冇改成 OK**；反查交付字串：'1234'／'56 '／'LOOP_STATUS: OK' 全部**唔存在**（對比 22:00 嗰份三者都存在）。<!-- project: github.com/jyonline0604/website -->
- **⚠️ 附帶教訓**：agentTurn job 卡住（`runningAtMs` 未清）時，`openclaw cron run` 會回 **"already-running"** 唔會重跑；清法係 `cron disable` + `cron enable`（會清走 runningAtMs，payload／delivery 唔受影響）。另外 22:00 job 個 `inferenceBinding` 對 command payload 已無意義（冇模型），但唔影響運行。<!-- project: github.com/jyonline0604/website -->
- **教訓**：(a) **報告唔應該經模型轉述**——數字要由產生佢嗰個腳本直接交付；「叫模型照貼」都係依賴模型，等於冇根治。(b) **交付路徑本身要當關鍵故障點**：delivery 依賴弱模型 = 報告可信度依賴弱模型。(c) 重建模板要同 job 現狀一致，落地前用臨時 job 實測模板指令。(d) job 卡住要識清 running 狀態（disable/enable），唔好以為重跑無效就當冇事。<!-- project: github.com/jyonline0604/website -->
- **skill**：novel-site-standards v2.9.183（四處 md5 唯一數 = 1）。<!-- project: github.com/jyonline0604/website -->

## 2026-11-14 07:15 6 個 cron job 嘅 description 過時（寫住 minimax，實際已係 openrouter／command）→ 修正 + guardian 模板補 --description<!-- project: github.com/jyonline0604/website -->
- **症狀**：巡檢時發現 6 個 job 嘅 `description` 仍然寫住舊設計——`75d65637`／`27d54b55`／`66957fcc`／`f8b447b6`／`23533480` 寫「model: minimax/MiniMax-M3.1-Flash + 3 fallbacks」、`a6db95e0`（每日健康報告 22:00）甚至寫「minimax primary + 3 fallbacks」，但實際 payload 已經係 **OpenRouter free primary + 同 provider 3 層 fallback**（健康報告更加已經係 **command payload，根本冇 model**）。`openclaw cron list` 顯示嘅 metadata 同實際運行配置對唔上，會令日後診斷時睇錯方向（例如以為仲行緊 minimax，而忽略咗 provider 單一化同 command payload 兩個關鍵設計）。<!-- project: github.com/jyonline0604/website -->
- **根本原因**：2026-11-13 provider 單一化同 2026-11-14 command payload 兩次改動都只更新了 payload（`model`／`fallbacks`／`command`），**冇同步 `description`**；`cron-guardian.sh` 重建模板亦冇傳 `--description`，所以就算 job 缺失被重建，description 都係空或舊 → 漂移會復發。<!-- project: github.com/jyonline0604/website -->
- **🔧 修復**：① 6 個 job 用 `openclaw cron edit <id> --description "<新描述>"` 逐個改正（寫明實際 provider／fallback 結構，健康報告註明 command payload 唔經模型）；② `scripts/cron-guardian.sh` 6 個 `cron add` 模板全部補上 `--description`，令日後重建唔會再還原錯描述。<!-- project: github.com/jyonline0604/website -->
- **驗證（改 description 會唔會整爛 payload？先用臨時 job 實測）**：建臨時 agentTurn job → `cron edit --description` → message／model／fallbacks／timeoutSeconds／toolsAllow **逐字不變**，binding 亦無變；再建臨時 command-kind job → 同樣 `kind=command`、`argv` 不變（唔會被改成 agentTurn）；兩個臨時 job 測完即刪。實機 6 個 job 逐個改完後，用 SQLite 讀 `cron_jobs.job_json` 逐欄比對 kind／message md5／model／fallbacks／timeoutSeconds／toolsAllow／argv／inferenceBinding／delivery／schedule → **11 個關鍵欄位全部不變**，只有 description 改變；`bash -n scripts/cron-guardian.sh` 通過（6 處 `--description`）。<!-- project: github.com/jyonline0604/website -->
- **教訓**：(a) **改 metadata 之前要先量度副作用**——`cron edit` 唔帶齊 payload 欄位會重設未指定欄位（2026-11-05 已中過招），所以「只改 description」都要先用臨時 job 實測 + 用 DB 逐欄比對，唔可以靠「應該冇事」。(b) **配置同 metadata 要一齊改**，payload 改咗但 description 唔改 = 診斷資料失真，等於製造下一個假綠。(c) **重建模板要包含 description**，否則復原路徑會把修正洗走。(d) 順帶實測確認 OpenRouter 鏈 4 個 model 全部 HTTP 200（nemotron-3-nano-omni / nemotron-3-ultra-550b / north-mini-code / flint-v1.0，key 尾碼 aa3a）。<!-- project: github.com/jyonline0604/website -->
- **skill**：novel-site-standards v2.9.184（四處 md5 唯一數 = 1）。<!-- project: github.com/jyonline0604/website -->

## 2026-11-14 08:16 已退役嘅 **Volume 4 管線被簡報 job 復活**（state 被改寫 + 多推一次 commit）→ 加雙重守衛 + 停用簡報對 V4 嘅指向<!-- project: github.com/jyonline0604/website -->
- **症狀**：08:15 早上簡報 job 跑完（08:15:00–08:18:18，status=ok、Telegram messageId 23517 @08:18:10 send ok、`errs` 由 1 清零），但巡檢發現 `.dropbox-sync/volume4_state.json` mtime 變成 **08:16**、`synced_to_site` 由 1746 暴增至 **1878**（+132 條，`last_batch.note=auto-reconciled`）；三倉亦多咗一次 `memory: auto backup 2026-11-14 08:16` commit（Second-brain `0e79e54`／Max-backup `7adf6f8`）。而 **Volume 4 係 2026-10-02 大肥喵指令退役**（AGENTS.md 明確寫「勿啟用、勿由 guardian 加返」），system crontab 同 guardian 守護名單都冇佢。<!-- project: github.com/jyonline0604/website -->
- **根本原因**：**簡報 job 嘅 message 本身指向咗 V4**——`27d54b55` 第 3 步寫「Dropbox 同步狀態：**Volume 4** 最後執行結果」，而同一份 message 又授權「⚠️ 自動修復：檢測到 **state 分歧**…直接修復，不需等人類指示」。V4 state 嘅 `synced_to_site` 停喺 1746（網站實際 1878）→ 簡報 agent 判定為 state 分歧 → **自行執行咗已退役嘅 `dropbox-volume4-daily-sync.sh`** → `dropbox_volume4_sync.py` 嘅 auto-reconcile 分支把網站現有章節 union 落 V4 state（`note=auto-reconciled`）→ wrapper 最後 `source backup-memory.sh` 順帶多推一次記憶備份。**冇新章節上網**（本地／線上仍然 1878，chapters-data.json 一致），純粹係已退役管線復活 + 副作用。<!-- project: github.com/jyonline0604/website -->
- **🔧 修復（三層）**：① **退役 marker** `.dropbox-sync/volume4_RETIRED`（寫明退役日期同復活條件）；② **雙重守衛**——`scripts/dropbox-volume4-daily-sync.sh`（wrapper）同 `scripts/dropbox_volume4_sync.py`（`process_batch()` 入口，agent 可能直接 call .py）兩邊都在 marker 存在時即刻 skip，**唔改 state、唔推 Git、唔 source backup-memory.sh**；③ **拆指示**——`27d54b55` 第 3 步改為「Volume 5/6/7 最後執行結果（Volume 4 已於 2026-10-02 退役，**唔准**執行 dropbox-volume4-daily-sync.sh 或任何 V4 腳本；state 分歧只處理 V5/V6/V7）」，`66957fcc` 嘅 system cron 清單由「Volume 4/5/6 Dropbox 11:00」改為「Volume 5/6 Dropbox 11:00、Volume 7 11:30」（V4 本來就唔喺 crontab）；`scripts/cron-guardian.sh` 重建模板同樣同步（唔好靠 template 還原返舊指示）。<!-- project: github.com/jyonline0604/website -->
- **驗證**：wrapper 實跑 → 印「⛔ Volume 4 已退役…本次跳過」、`volume4_state.json` md5 before/after **完全相同**；`python3 scripts/dropbox_volume4_sync.py` 實跑 → 同樣 skip、md5 不變；`bash -n` + `py_compile` 通過；兩個簡報 job message 改完後用 SQLite 逐欄比對，kind／model／fallbacks／timeoutSeconds／toolsAllow／argv／inferenceBinding／delivery／schedule／description **全部不變**，只有 message 改變；`docs/heartbeat-checklist.md` 已補 V4 守衛說明並 `sync_heartbeat_scratch.sh` 同步入 job scratch。<!-- project: github.com/jyonline0604/website -->
- **教訓**：(a) **「已退役」唔可以只靠排程層面把佢移除**——crontab 冇條目 + guardian 名單冇佢，兩個都係排程層；只要**任何有 exec 權力嘅 agent** 見到 state 分歧，就有能力直接復活佢。(b) **簡報 job 嘅「自動修復」權力會越過退役指令**——message 內部矛盾（一邊叫佢查 V4、一邊叫佢自動修復 state）就足以復活退役管線，所以**指示本身要同退役事實對齊**。(c) **守衛要放喺真正執行嘅入口**（.py 入口），唔可以只放 wrapper，因為 agent 唔會跟 wrapper 走。(d) 副作用鏈要睇全：V4 wrapper 尾 `source backup-memory.sh` 會令三倉多推 commit，睇 Git log 先發現到。<!-- project: github.com/jyonline0604/website -->
- **skill**：novel-site-standards v2.9.185（四處 md5 唯一數 = 1）。

## 2026-11-14 13:05 收口確認：8 個 cron job **errs 全清零**（中午簡報 12:55 成功交付）<!-- project: github.com/jyonline0604/website -->
- **驗證**：`66957fcc`（中午簡報 12:55）11-14 12:55:00 實跑 → status=ok、duration 64.4 秒、Telegram messageId 23521 @12:55:59 send ok、delivery=delivered；**consecutiveErrors 由 1 → 0**。同日 `27d54b55`（早上簡報 08:15）08:15 實跑 status=ok、messageId 23517 @08:18:10 send ok、errs 亦已清零。→ 8 個 job **errs 合計 0**（11-13 兩個簡報 job 嘅舊 error 計數自然清零，冇需要手動重投，冇補發過期簡報）。<!-- project: github.com/jyonline0604/website -->
- **配套狀態**：provider 單一化（openrouter@openrouter:default + 同 provider 3 層 fallback）喺兩個簡報 job 都實跑通過；`27d54b55`／`66957fcc` message 已拆走 V4 指示並改成查 V5/6/7；V4 雙重守衛實測 skip、state 冇改；三倉 0 未推送 0 髒檔、skill 四處 md5 唯一數 = 1、MEMORY.md 三倉唯一數 = 1、網站 HTTP 200、本地／線上章節同為 1884。<!-- project: github.com/jyonline0604/website -->
- **教訓**：舊 error 計數**唔使手動清**——provider 綁定修好後，下一次排程成功執行就會自行歸零（11-14 兩次實跑印證）；期間唔應該補投過期簡報，以免大肥喵收到 misleading 內容。<!-- project: github.com/jyonline0604/website -->
<!-- project: github.com/jyonline0604/website -->

## 2026-11-14 08:28 主機**無預警 poweroff** → 08:59 重開機（31 分鐘空窗，影響輕微）<!-- project: github.com/jyonline0604/website -->
- **症狀**：08:28:04 `systemd-logind: The system will power off now!` → 08:59:33 重新開機（`uptime -s` = 08:59:33）；gateway 由 pid 1475 換成 pid 1465，產生 `openclaw-stability-2026-11-14T00-28-13-888Z-1475-gateway.stop_close_failed.json`（shutdown 唔乾淨）。system cron 同 OpenClaw cron 都照常恢復。<!-- project: github.com/jyonline0604/website -->
- **✅ 根因已確認（`journalctl -b -1`）**：08:28:10 `systemd[1345]: Reached target gnome-session-shutdown.target` → 08:28:15 `shutdown.target` → 08:28:16 `systemd-poweroff.service: Finished` → `poweroff.target`。即係 **GNOME 桌面 session 主動關機**（同 2026-11-12 08:37 嗰次**完全同一 pattern**：`gnome-session-shutdown.target` → `systemd-poweroff`）。佐證：08:2x 冇任何 apt/dpkg 活動、冇 `/var/run/reboot-required`、repo 內冇任何 script 呼叫 `poweroff`、auth.log 冇 sudo poweroff、systemd timer 亦冇相關條目 → **唔係 unattended-upgrades、唔係 cron、唔係崩潰／掉電，係有人喺桌面 session 撳咗關機（或桌面 session 自動登出時觸發關機）**。<!-- project: github.com/jyonline0604/website -->
- **影響（實測，輕微）**：只漏咗 **08:33 一次心跳**（08:03 ok → 09:03 ok）；記憶備份 08:00（poweroff 前已跑完）、token 續期 09:00、guardian 09:30、V5/V6 11:00、V7 11:30、10:00/10:10/10:16 全部正常，**冇任何 job 因重啟中斷而失敗**，8 個 job errs 合計 0。08:15 簡報 08:18:18 已完成、telegram messageId 23517 @08:18:10 send ok（交付喺 poweroff 前 10 分鐘），state 顯示 `lastDeliveryStatus=not-delivered` 係 shutdown 前未 finalize，唔係漏交付。<!-- project: github.com/jyonline0604/website -->
- **⚠️ 值得留意嘅規律**：MEMORY.md 2026-11-12 條目記過同類事件（08:16 poweroff、09:21 開機）—— 核對 journal 確認**嗰次亦係 `gnome-session-shutdown.target` → `systemd-poweroff`**，同一 pattern。**兩次都喺朝早 08:1x–08:2x**。即係呢部機**喺朝早時段有人從 GNOME 桌面關機**（MEMORY 2026-10-25 / 10-26 條目亦記過同類 `gnome-session-shutdown.target` 事件，屬同一慣性）。建議：如果唔係大肥喵本人操作，就要查桌面 session 自動登出／登出時觸發關機嘅設定（例如 `org.gnome.SessionManager auto-poweroff`、螢幕鎖定/自動登出選項、或者遙控/VNC 客戶端送咗關機指令）。<!-- project: github.com/jyonline0604/website -->
- **教訓**：(a) **systemd-logind 出「will power off now!」= 有人 request 乾淨關機**，唔係崩潰；查 poweroff 根因要睇 apt/dpkg 活動、reboot-required flag、script 內有冇 poweroff 呼叫，三樣都冇就代表係主機層面／人手。(b) **重啟後要逐項對數排程有冇漏做**（心跳 receipt 連續性 + system cron log 時間戳），今次只漏咗 08:33 一次心跳。(c) `lastDeliveryStatus` 顯示 not-delivered 但 journal 有 `outbound send ok` = 交付其實成功咗，係 shutdown 前未 finalize，唔可以當成漏交付。<!-- project: github.com/jyonline0604/website -->

## 2026-11-14 14:34 心跳 lane **自身超時**（600s）→ 巡檢回合要精簡，深度調查唔好塞入心跳<!-- project: github.com/jyonline0604/website -->
- **症狀**：heartbeat-main（`9dc7d6c3`）11-14 14:34:28 → 14:44:29 **dur 600367ms、`cron: job execution timed out`**、lastRunStatus=error、consecutiveErrors=1；14:44:59 嗰輪 skipped，**errs 已隨後自然清零**（現時 8 個 job errs 合計 0）。同回合其他 7 個 job 全部正常、三倉乾淨、網站 200。<!-- project: github.com/jyonline0604/website -->
- **根本原因**：**我自己造成**——14:34 嗰個心跳回合做咗過多步驟（ops-snapshot + 逐個 job 查 receipt + 追查 08:28 poweroff 根因 + 連續多輪 exec 驗證），總時長撞到 heartbeat job 嘅 **600 秒硬 timeout**。心跳 lane 係「每 30 分鐘巡一次」嘅快節奏 lane，唔係做深度調查嘅地方。<!-- project: github.com/jyonline0604/website -->
- **🔧 修復**：即時收斂節奏——恢復後只做「一次 ops-snapshot + 一次三倉/守衛/網站核驗」就出結論，唔再喺心跳回合逐項追查；深度調查（poweroff 根因、binding 逐欄比對）改到普通 turn 做。<!-- project: github.com/jyonline0604/website -->
- **教訓**：(a) **每個 cron job 都有硬 timeout**（heartbeat 600s）——喺心跳回合堆太多工具呼叫 = 自己把自己嘅 lane 打成 error。(b) **心跳回合應該短**：一次 ops-snapshot 攞齊現況 → 一次驗證 → 出 token 結論；發現需要深挖嘅問題就記低留待普通 turn，唔好即場展開。(c) **skipped 唔算 error**，所以 timeout 後下一輪 skipped 已經令 errs 清零，唔需要手動 disable/enable 清 running 狀態。<!-- project: github.com/jyonline0604/website -->
- **附帶確認**：08:28 主機 poweroff 事件（見上一條）已完成 root-cause 追查 —— 無 apt/dpkg 活動、冇 reboot-required flag、repo 內冇 script 叫 poweroff → 係有人 request 乾淨關機；且 MEMORY 2026-11-12 記過同類事件（08:16 poweroff、09:21 開機），**兩次都喺朝早 08:1x–08:2x**，建議大肥喵向 provider 層面查。<!-- project: github.com/jyonline0604/website -->

## 2026-11-15 10:45 主機過夜離線 → 排程 catch-up；新模型錯誤 400（adaptive thinking）<!-- project: github.com/jyonline0604/website -->
- **症狀**：主機/gateway 由 2026-11-14 **22:00**（健康報告 `a6db95e0` 交付後）離線，到 2026-11-15 **10:13** 先返嚟；重啟後 OpenClaw 把錯過咗嘅排程喺 **10:15 一次過 catch-up**：`27d54b55`（早上簡報 08:15）順延到 10:15、`23533480`（Audio Sync 10:00）同樣 10:15、`fb128f67`（Memory Dreaming 03:00）亦補做（寫出 DREAMS.md 新 entry *November 15, 2026 at 10:15 AM*）。**結果全部成功但遲咗**：receipts `27d54b55` 10:15:07→10:17:15 ok / `23533480` 10:15:12→10:16:01 ok；journald `outbound send ok` **messageId 23524 @ 10:15:58**（Audio Sync）、**23525 @ 10:17:14**（早上簡報）→ **簡報真係送到，只係遲咗約 2 小時**。<!-- project: github.com/jyonline0604/website -->
- **poweroff 係第 3 次同類事件**（11-12 08:16、11-14 08:28、今次 11-14 22:00→11-15 10:13）——MEMORY 上一條已記「無 apt/dpkg 活動、冇 reboot-required flag、repo 內冇 script 叫 poweroff → 有人 request 乾淨關機／主機層面」，**建議大肥喵向 provider 層面查**（今次範圍擴大到過夜 12 小時）。<!-- project: github.com/jyonline0604/website -->
- **新模型錯誤（`provider=minimax` 400 `invalid_request_error`）**：`invalid params, model "MiniMax-M3.1-Flash" requires adaptive thinking; thinking.type="disabled" (including reasoning.effort=none) is not allowed (2013)`（10:18:52）。即係 **thinking 被 clamp 成 disabled／reasoning.effort=none 時，minimax 直接 400**，要靠 openrouter free fallback 頂住（今日 1 次，唔影響 job 狀態）。<!-- project: github.com/jyonline0604/website -->
- **對比**：11-14 全日 **220 次 429**「已达到 Token Plan 用量上限」→ 11-15 至今 **429 = 0 次**；舊額度問題暫時唔再出現（**唔代表已充值**，只係未爆）。<!-- project: github.com/jyonline0604/website -->
- **本次做嘅修復**：workspace 髒檔只有 `DREAMS.md`（03:00 記憶夢想 job 產出，唔會自己 commit）→ 按心跳清單做 `git add DREAMS.md && git commit` → `git pull --rebase origin main`（撞 CI 每日新聞 commit `547568e11`，rebase 成功）→ `git push`（`547568e11..27dd688be`）→ 三倉回復 **未推送 0 / 髒檔 0**。<!-- project: github.com/jyonline0604/website -->
- **巡檢（10:45）**：8 job errs 合計 0、全部 status=ok；兩個 skill 四處 md5 唯一數 = 1（standards `908a5e88…`、av `2b8be88b…`）；`chapter-*.html` 抽查 5 份全部 1×`<html>` 1×`<h1>`（總數 1885）；網站 HTTP 200；MEMORY.md 567 行；Dropbox token 1309 bytes／10:15:42 續期；system cron 13 行。<!-- project: github.com/jyonline0604/website -->
- **待大肥喵決定（沿用 11-13／11-14 同一條，唔好重複問）**：MiniMax Token Plan 額度／餘額要唔要升級或充值。<!-- project: github.com/jyonline0604/website -->

## 2026-11-16 08:42 poweroff 第 4 次（空窗縮到約 2 分鐘）→ 冇漏排程，provider 查詢待大肥喵出手<!-- project: github.com/jyonline0604/website -->
- **症狀**：journald `Nov 16 08:42:16 got dbus signal - shutdown detected!` → `08:42:23 systemd-poweroff.service: Finished systemd-poweroff.service - System Power Off` → boot 清單 `-1` 結束於 08:42:23、`0` 開於 **08:44:11**（gateway `ActiveEnterTimestamp=Mon 2026-11-16 08:44:16 HKT`）→ **空窗約 2 分鐘**。這是 poweroff pattern **第 4 次**（11-12 08:16、11-14 08:28、11-14 22:00→11-15 10:13、11-16 08:42），同屬「GNOME 桌面 session 主動關機 → `systemd-poweroff`」chain（`journalctl -b -1` 實測，非 apt／非 OOM／非崩潰）。<!-- project: github.com/jyonline0604/website -->
- **影響面（實測）**：**冇漏做、冇 catch-up** —— 08:00 記憶備份（log `08:00:13 ✅`）、08:15 早上簡報（outbound `messageId 23530 @ 08:17:45`）、10:00 Audio Sync（`messageId 23531 @ 10:01:17`）、10:00 財經更新全部照跑；8 個 cron job **errs 合計 0**、全部 status=ok、三倉未推送 0 / 髒檔 0、網站 HTTP 200、`chapter-*.html` 抽查 5 份全部 1×`<html>` 1×`<h1>`（總數 1897）、兩個 skill 四處 md5 唯一數 = 1。<!-- project: github.com/jyonline0604/website -->
- **教訓**：(a) 空窗由「31 分鐘」縮到「2 分鐘」**唔代表唔使查**，pattern 次數仍然係 4 次。(b) 重開機後先睇 `journalctl --list-boots` 對時間線，再逐項對數排程（journald `outbound send ok` + system cron log 時間戳 + cron receipt 連續性），唔可以靠估。(c) 主機層面嘅乾淨關機我哋查唔到，**要大肥喵向 provider 層面查**（11-15 已經講過同一個建議，唔重複問）。<!-- project: github.com/jyonline0604/website -->
- **待大肥喵出手（同一件事，唔重複問）**：poweroff pattern 第 4 次 → 建議向 provider 層面查（GNOME session / 遙控 / 自動登出關機來源）。MiniMax Token Plan 額度／餘額沿用 11-13／11-14 同一條待決事項（11-16 至今 429 = 0、400 adaptive-thinking = 0，冇新增問題）。<!-- project: github.com/jyonline0604/website -->

## 2026-11-17 11:00 OpenClaw 2026.11.4 可更新；Dropbox V5/V6 state 已 commit push<!-- project: github.com/jyonline0604/website -->
- **新版本**：`75d65637`（OpenClaw Version Check 11:00）偵測到 **當前 2026.11.3 (847611d) → 最新 2026.11.4**，`scripts/check-openclaw-version.sh` 已用 `openclaw message send --channel telegram --target 5344443732` 自動發通知（journald `outbound send ok` messageId **23538 @ 11:00:26**、cron job 自身再送一份 **23539 @ 11:00:39**）。**升級唔可以由 agent 自己做**（唔准 exec 跑 `openclaw update`／npm 全域安裝／停 gateway），要大肥喵喺 chat 送 **`/update`**（owner + `commands.restart` 預設開啟）。<!-- project: github.com/jyonline0604/website -->
- **本次做嘅修復**：system cron 11:00 `dropbox-volume5-daily-sync.sh` + `dropbox-volume6-daily-sync.sh` 執行後把 `.dropbox-sync/volume5_state.json` / `volume6_state.json` 由 CH1890 → **CH1896**（`batch_count` 46、`last_batch` CH1891-1896、`note: auto-reconciled`、time `2026-11-17T11:00:0x`），但兩隻 script **唔會自己 commit** → workspace 髒檔 2。已按心跳清單做法 `git add` 兩隻 state → `git commit` → `git pull --rebase origin main` → `git push`（`eaa77bd96..8d2472bb6`）→ 三倉回復 **未推送 0 / 髒檔 0**。<!-- project: github.com/jyonline0604/website -->
- **教訓（補心跳清單缺口）**：心跳清單 step 3 只提「髒檔只有 `DREAMS.md`」，但 **11:00 Dropbox V5/V6/V7 同步同樣會改 state 檔而唔 commit** → 心跳回合見到 `.dropbox-sync/*_state.json` 髒檔要照同一套 commit → rebase → push 流程處理（唔好當成 bug，V4 仍然唔准郁）。<!-- project: github.com/jyonline0604/website -->
- **巡檢（11-17 11:03）**：8 job errs 合計 0、全部 status=ok（`27d54b55` 08:15 delivered、`23533480` 10:00 delivered、`75d65637` 11:00 delivered、`66957fcc` 12:55 next、`fb128f67` 03:00 next 11-18、`f8b447b6` 17:55、`a6db95e0` 22:00、`9dc7d6c3` heartbeat next 11:18）；三倉乾淨；V4 marker ✅；網站 HTTP 200；冇殘留 process。<!-- project: github.com/jyonline0604/website -->

## 2026-11-17 13:22 中午簡報 12:55 交付失敗（⚠️ Send blocked）→ toolsAllow 缺 send/message<!-- project: github.com/jyonline0604/website -->
- **症狀**：`66957fcc`（中午簡報 12:55）11-17 12:55:00→13:05:18 **status=error、consecutiveErrors=1、lastDeliveryStatus=not-delivered**，receipt `error_text` = **「⚠️ Send blocked」**；journald 12:55–13:20 **完全冇 outbound send ok** → 大肥喵 12:55 收唔到中午簡報。同場另有 openrouter `nemotron-3-nano-omni-30b-a3b-reasoning:free` **504 Upstream idle timeout exceeded**（13:01:31，requestNumber=2），但係 **hard fail 嘅根因係 Send blocked**，唔係 504。<!-- project: github.com/jyonline0604/website -->
- **根本原因**：每次 turn 嘅 runtime context 都會注入「Message tool: `send`: `target` + `message`」，模型跟住呼叫 `send` 工具；而 **`66957fcc` / `f8b447b6` 嘅 `payload.toolsAllow` 冇 `send` 同 `message`** → 工具被擋 → 整個 agent run 判定失敗（run session 尾訊息就係 `Your request couldn't be completed: Agent run failed`）→ announce 交付都冇出。對照組：`27d54b55`（早上簡報）toolsAllow 有 `send`+`message`（n=29）→ 08:15 正常送達。**實測 `openclaw cron add` 唔帶 `--tools` 只會得返 n=1 嘅預設清單**，所以任何重建路徑都必然再犯。<!-- project: github.com/jyonline0604/website -->
- **🔧 修復**：① live 5 個 agentTurn job（`66957fcc`、`f8b447b6`、`23533480`、`75d65637` 補、`27d54b55` 已有）全部 `openclaw cron edit --tools` 加齊 `send`+`message`（現時全部 n=29）；② `scripts/cron-guardian.sh` 新增 `TOOLS` 變數（29 項含 send/message）＋ 5 個 agentTurn `cron add` 分支全部加 `--tools "$TOOLS"`（健康報告 22:00 係 command payload，唔加）—— **guardian 重建路徑唔會再洗走修正**（呢個係 2026-11-12 同類教訓：重建模板要同 job 現狀一致）；③ `bash -n scripts/cron-guardian.sh` 通過；④ **補跑** `openclaw cron run 66957fcc` → 13:22:09 status=ok / del=delivered，journald **outbound send ok messageId 23541 @ 13:23:28** → 中午簡報已送到，`errs` 合計回到 **0**。<!-- project: github.com/jyonline0604/website -->
- **教訓**：(a) **任何 agentTurn cron job 嘅 toolsAllow 必須包含 `send` 同 `message`**，否則 runtime context 叫模型用 send 就會「Send blocked」→ 零交付。(b) `cron add` 唔帶 `--tools` = 只有 n=1 預設清單 → 重建必壞，模板必須顯式帶。(c) `cron edit` 會重置未指定嘅 payload 欄位 → 改 toolsAllow 時要帶齊 model/fallbacks/timeout/message（`scripts/cron_model_guard.py` 已做齊，line 173-186）。(d) 判斷交付仍然要睇 **journald `outbound send ok`** + receipt 兩個欄，唔可以淨睇 cron state。<!-- project: github.com/jyonline0604/website -->
- **巡檢（13:33）**：8 job errs 合計 0（`9dc7d6c3` heartbeat 13:28:58 skipped 唔算 error）；`66957fcc` del=delivered；`27d54b55`/`23533480`/`75d65637` del=delivered；V4 marker ✅；網站 HTTP 200；三倉未推送 0 / 髒檔 0（workspace 只有 `scripts/cron-guardian.sh` 待提交）；兩個 skill 四處 md5 唯一數 = 1。<!-- project: github.com/jyonline0604/website -->

## 2026-11-17 23:03 「Send blocked」修正後實戰驗證：17:55 + 22:00 兩個排程都正常送達<!-- project: github.com/jyonline0604/website -->
- toolsAllow 補上 `send`+`message` 之後嘅第一個正常排程 `f8b447b6`（傍晚簡報 17:55）→ status=ok / del=delivered，journald **outbound send ok messageId 23542 @ 17:56:25**；`a6db95e0`（健康報告 22:00，command payload）→ ok / delivered，**messageId 23543 @ 22:00:11**。連同中午簡報補跑（13:23:28 / 23541），**由 12:55 零交付之後冇再出現過「⚠️ Send blocked」** → 修復確認落地。<!-- project: github.com/jyonline0604/website -->

## 2026-11-18 09:10 `novel-site-standards` SKILL.md 爆 256000 bytes → loader 連續 skip 544 次（skill 全日失效）<!-- project: github.com/jyonline0604/website -->
- **症狀**：由 **2026-11-17 13:35** 起，gateway 每分鐘記一次 `[skills] Skipping invalid skill: file=~/.openclaw/skills/novel-site-standards/SKILL.md error=File exceeds 256000 bytes`；**11-18 全日 544 次**（09:00 後 8 次，最後一次 09:07:56）→ 呢個 skill **成日冇被載入**，即係所有引用佢規則嘅流程其實收唔到規則（靜默失效，冇任何 error 表面症狀）。<!-- project: github.com/jyonline0604/website -->
- **根本原因**：每次事故後都做「版本 +0.0.1 + 追加更新記錄」，但**冇人睇過主檔大小**。`SKILL.md` 由 2026-04 一路累加到 **256640 bytes**（硬上限 256000）——頂部雖然寫咗「256000 上限、加記錄前先 stat」嘅警告，但實際執行流程冇檢查步驟，所以 11-17 13:35 追加 2 段更新記錄就越界。<!-- project: github.com/jyonline0604/website -->
- **🔧 修復**：① 把 **2026-04～09 嘅 51 段 dated 更新記錄**（54738 bytes，內容一字無刪）搬到同目錄 `SKILL_HISTORY.md` → 主檔 **206171 bytes**（+本次更新記錄後 **207569 bytes**），HISTORY **177429 bytes**；主檔頂部加「已分檔段落索引」（51 條標題）方便查返；**段落標題零遺失**（分檔前 167 段全部仍喺新主檔或 HISTORY，分檔前後逐段核對過）；② `SKILL.md` **同 `SKILL_HISTORY.md` 四處一齊同步**（installed / workspace / Second-brain / Max-backup），四處 md5 唯一數各 = 1；③ `scripts/sync_skill_copies.sh` 加 **SKILL_SIZE_WARN**（> 200000 bytes 即報警，措辭改成「接近 256000 上限」唔會誤報會 skip），`bash -n` 通過；④ `docs/heartbeat-checklist.md` step 4 加「順手查大小 → > 200000 必須先分檔」+ 跑 `scripts/sync_heartbeat_scratch.sh`（scratch 已驗證一致，5162 bytes）；⑤ skill 版本 → **v2.9.193**。<!-- project: github.com/jyonline0604/website -->
- **驗證**：分檔同步後 **最近 90 秒 skip 次數 = 0**（09:07:56 之後再冇 skip）→ loader 已經重新載入個 skill。<!-- project: github.com/jyonline0604/website -->
- **教訓**：(a) **SKILL.md 有 256000 bytes 硬上限，超咗 loader 直接 skip → skill 靜默失效**（唔會 crash，只係規則收唔到）——所以「每次事故後加更新記錄」必須**先量體積**。(b) 分檔唔係刪內容：搬去 `SKILL_HISTORY.md` + 主檔留索引，零遺失。(c) **SKILL.md 同 SKILL_HISTORY.md 要四處一齊同步**，只搬一份會造成漂移。(d) 同步 script 本身要加體積守門，唔可以只靠人手記住。<!-- project: github.com/jyonline0604/website -->

## 2026-11-18 11:12 OpenClaw 2026.11.5 可更新（由 11.4 再跳一版）<!-- project: github.com/jyonline0604/website -->
- `75d65637`（版本檢查 11:00）報 **2026.11.3 (847611d) → 2026.11.5**（11-17 報嘅係 2026.11.4）；script 自身已用 `openclaw message send` 發 Telegram（journald `outbound send ok` messageId **23547 @ 11:00:27**，job announce 另發 23546 @ 11:00:21）。**升級仍然要大肥喵喺 chat 送 `/update`** —— agent 唔可以自己 exec `openclaw update` / npm 全域安裝 / 停 gateway。<!-- project: github.com/jyonline0604/website -->
- **同時要知會大肥喵嘅另一件事（之前冇通知過）**：2026-11-17 13:35 → 2026-11-18 09:07 期間 `novel-site-standards/SKILL.md` 爆 256000 bytes 硬上限 → loader `Skipping invalid skill` **544 次**，即係**成日冇載入**個 skill（規則靜默失效，冇表面 error）。已於 09:0x 修復（分檔 `SKILL_HISTORY.md`、主檔 207569 bytes、四處 md5 唯一數 = 1、`sync_skill_copies.sh` 加 `SKILL_SIZE_WARN`、checklist step 4 加體積守門、skill v2.9.193、commit `490eb108a`）→ **必須通知大肥喵**，因為佢昨日至今日嘅流程一直喺「規則收唔到」嘅狀態下行。<!-- project: github.com/jyonline0604/website -->
- **11-18 交付狀態**：`27d54b55` 08:15 ok/delivered（23544 @ 08:16:48）、`23533480` 10:00 ok/delivered（23545 @ 10:00:36）、`75d65637` 11:00 ok/delivered（23546/23547）、`fb128f67` 03:00 ok。8 job errs 合計 0（heartbeat 09:03 撞 600s timeout → 09:13–11:03 五輪 `skipped: requests-in-flight`，skipped 唔算 error，errs 自然清零）。三倉未推送 0 / 髒檔 0（workspace `814a379e`、Second-brain `0f80b0e`、Max-backup `2ba55d9`）；MEMORY.md 三倉 md5 一致；網站 HTTP 200；V4 marker ✅；heartbeat scratch 5162 bytes 同 canonical 一致。<!-- project: github.com/jyonline0604/website -->

## 2026-11-19 12:55 中午簡報「status=ok 但零交付」→ 補跑修好（第三種交付失效模式）<!-- project: github.com/jyonline0604/website -->
- **症狀**：`66957fcc`（中午簡報 12:55）11-19 **12:55:00→12:59:49 status=ok、errs=0、但 receipt `delivery_attempt_state=not-started`**；journald 由 12:50 到 13:05 **完全冇 outbound send ok** → 大肥喵 12:55 收唔到中午簡報，而 **cron state 顯示「ok」**（淨睇 errs / state 欄會完全漏判）。<!-- project: github.com/jyonline0604/website -->
- **根因**：run session 顯示 agent 條「一次 exec 收集全部資料」嘅指令**shell quoting syntax error**（`python3 -c` 嵌套引號），之後 agent 於 12:59:39 最終回覆係 **空字串**（`{"type":"text","text":""}`）→ announce 冇內容可送 → delivery not-started。**呢個係同 11-17「Send blocked」、11-14 poweroff 唔同嘅第三種失效模式**：status=ok + 零出站 + 零 error。<!-- project: github.com/jyonline0604/website -->
- **🔧 修復**：① **補跑** `openclaw cron run 66957fcc` → **13:04:13→13:05:41 status=ok / delivery=started**，journald **outbound send ok messageId 23556 @ 13:05:40** → 中午簡報已送達（遲約 10 分鐘），errs 合計維持 **0**；② `docs/heartbeat-checklist.md` 加咗「**status=ok + delivery=not-started → 即刻補跑**」規則（已 `sync_heartbeat_scratch.sh`，scratch 5791 bytes 驗證一致）；③ `66957fcc` 嘅 job message 加咗「**交付規則**」段（最終回覆必須有實質內容、唔可以空字串；收集指令用 heredoc / `scripts/ops-snapshot.sh`，唔用嵌套引號），`scripts/cron-guardian.sh` 同一段模板亦同步（重建唔會洗走）；④ skill 版本 +0.0.1。<!-- project: github.com/jyonline0604/website -->
- **教訓**：(a) **交付判定必須同時睇 receipt `delivery_attempt_state` + journald `outbound send ok`**，cron `status=ok` 唔等於送咗。(b) **agent 最終回覆空字串 = 零交付但唔報錯** → 要由 job message 硬性要求有實質內容，唔好靠模型自覺。(c) `python3 -c` 嵌套引號好易 syntax error → 一律用 heredoc 或現成 shell helper。<!-- project: github.com/jyonline0604/website -->

## 2026-11-19 13:10 SKILL.md 再次逼近 256000 上限 → 再分檔 + 修 sync script 一個真 bug<!-- project: github.com/jyonline0604/website -->
- **背景**：加完 11-19 更新記錄後 `novel-site-standards/SKILL.md` 回到 **208613 bytes**（離 256000 只剩 47KB）→ `scripts/sync_skill_copies.sh` 嘅 `SKILL_SIZE_WARN` 正常報警（守住咗冇再爆）。<!-- project: github.com/jyonline0604/website -->
- **再分檔**：把主檔內 3 段 **2026-10-30** dated 更新記錄搬到 `SKILL_HISTORY.md`，主檔降到 **164015 bytes**（HISTORY 223459 bytes），主檔頂部索引加 3 條；**內容零遺失**（keep 嘅 9 段逐段核對仍在原位、搬走嘅 3 段逐段核對已在 HISTORY）；四處 `SKILL.md` md5 唯一數 = 1、`SKILL_HISTORY.md` md5 唯一數 = 1；skill 版本 **v2.9.194 → v2.9.195**。<!-- project: github.com/jyonline0604/website -->
- **🔧 修 `scripts/sync_skill_copies.sh` 一個真 bug**：揀基準檔靠 `grep ^version:`，但 **`SKILL_HISTORY.md` 根本冇 `version:` 行** → 4 個檔全部被 `[ -n "$v" ] || continue` 跳過 → **HISTORY 永遠唔會同步**（實測分檔後 workspace 223459 bytes vs 三倉 177429 bytes，唯一 md5 數 = 2）。已改成「版本大者勝、**同版本取較大檔案**、冇版本當 0」，`bash -n` 通過，再跑 sync 後四處 md5 唯一數 = 1。<!-- project: github.com/jyonline0604/website -->
- **同步（13:13 收尾）**：三倉 workspace（MEMORY.md + docs/heartbeat-checklist.md + scripts/cron-guardian.sh + scripts/sync_skill_copies.sh + .openclaw/skills/...）、Second-brain（MEMORY.md + skills/...）、Max-backup（同上）全部 commit + pull --rebase + push；skill skip 今日 = 0。<!-- project: github.com/jyonline0604/website -->

## 2026-11-19 16:05 心跳巡檢：全綠 + 兩項修正（零交付檢查豁免 heartbeat、moontv 髒檔 commit）<!-- project: github.com/jyonline0604/website -->
- **巡檢（16:03）**：8 job errs 合計 0、全部 status=ok（`27d54b55` 08:15 delivered、`23533480` 10:00 delivered、`75d65637` 11:00 delivered、`66957fcc` 12:55 補跑 delivered、`fb128f67` 03:00 ok）；三倉未推送 0；兩個 skill 四處 md5 唯一數 = 1（standards 167090 bytes / av 41408 bytes）；網站 HTTP 200；V4 marker ✅；Dropbox token 15:00 續期；今日 skill skip = 0；冇殘留 process。<!-- project: github.com/jyonline0604/website -->
- **修正 A（誤報）**：我寫嘅「零交付」偵測（receipt `status=ok` + `delivery_attempt_state=not-started` → 補跑）**把 `9dc7d6c3` heartbeat-main 都當成零交付**（今日 6 輪誤報）。事實：`9dc7d6c3` 係 `kind=heartbeat`、`delivery=null` → receipt 必定 `not-started`，心跳唔會派送 Telegram，**唔算零交付**。已在 `docs/heartbeat-checklist.md` 加豁免條文（只適用於 agentTurn job）+ 同步 scratch。<!-- project: github.com/jyonline0604/website -->
- **修正 B**：`scripts/moontv_keepalive.py` 有未提交改動（16:01 由 MoonTV watchdog 流程寫入：只有 `notify_once()` 真係通知時先將 `wrong_upstream` 加入 `issues`，避免重複入列）→ 已 commit + pull --rebase + push，三倉回復髒檔 0。<!-- project: github.com/jyonline0604/website -->
- **教訓**：(a) 監控規則要分「設計如此嘅 not-started」（heartbeat lane）同「真係零交付」（agentTurn job），否則會製造大量誤報。(b) workspace 髒檔除咗 `DREAMS.md` 同 `.dropbox-sync/*_state.json`，仲可能有**其他流程寫入嘅 script 改動**（今次係 moontv watchdog）→ 唔好假設髒檔只有兩種來源，要睇 diff 內容再決定點處理。<!-- project: github.com/jyonline0604/website -->

## 2026-11-19 17:06 修 health_report.sh 引號不平衡（MoonTV 段落）→ 22:00 健康報告本來會出錯<!-- project: github.com/jyonline0604/website -->
- **症狀**：17:03 心跳巡檢試跑 `bash scripts/health_report.sh`（唔帶 --deliver）時，stdout 出現 **`scripts/health_report.sh: line 180: fork: command not found`** 同 **`line 180: Upstream: command not found`**（各一次），但 script 仍然 exit=0、`[LOOP_STATUS: OK]` → 即係**錯誤被吞咗**，今晚 22:00 嘅健康報告都會帶住呢兩行錯誤出街。<!-- project: github.com/jyonline0604/website -->
- **根因**：今日 16:0x 另一條 MoonTV 工作流加入 `=== 3b. MoonTV ===` 段落時，`verbose` 兩行嘅**雙引號冇平衡**（網站行只有 1 個 `"`、MoonTV 行有 3 個）→ shell 將行內嘅 `|` 當成 pipeline 分隔符，於是 `fork 最後 push ...` 同 `Upstream Sync=...` 被當成兩個獨立 command 執行 → `command not found`。`bash -n` 查唔到（語法合法，只係語義錯），所以要**真係試跑**先捉到。<!-- project: github.com/jyonline0604/website -->
- **🔧 修復**：兩行 `verbose` 引號補回平衡（網站行補回結尾 `未推送=$gitunpushed | dropbox_states=$dbsync"`、MoonTV 行獨立一行）；`bash -n` 通過 + **試跑 exit=0、冇 `command not found`**；同時 commit + pull --rebase + push（連同同一批 MoonTV 改動 `scripts/ops-snapshot.sh` 同 `scripts/health_report.sh`）。<!-- project: github.com/jyonline0604/website -->
- **教訓**：(a) **`bash -n` 通過唔代表 script 正確** —— 改完 shell script 一定要**真係試跑一次**（`bash scripts/health_report.sh` 唔帶 --deliver）再睇 stderr 有冇 `command not found`。(b) `verbose` 行用 `|` 分隔欄位時，行內引號一定要平衡，否則 `|` 會變 pipeline。(c) 22:00 健康報告係 **command payload**（唔經模型），所以 script 自身嘅 stderr 錯誤會**原封不動**送到大肥喵手上 → 更要自己試跑驗證。<!-- project: github.com/jyonline0604/website -->
- **附帶確認**：17:03 巡檢見到嘅 11 個 `delivery=not-started` receipt **全部係 heartbeat lane**（`9dc7d6c3`，設計上就係 not-requested，唔係零交付）；唯一真係零交付嘅 `66957fcc` 12:55 已經喺 13:05 補跑送達（messageId 23556）。<!-- project: github.com/jyonline0604/website -->

## 2026-11-19 22:00 健康報告（修好後首次實跑）+ 22:03 巡檢全綠<!-- project: github.com/jyonline0604/website -->
- **實跑驗證**：`a6db95e0` 22:00:00→22:00:45 **status=ok / delivery=started**，journald **outbound send ok messageId 23593 @ 22:00:39**；`logs/health_report-2026-11-19.log` 內容確認 `網站 HTTP=200 | disk=16% | mem_avail=3034M/7172M | cron_errs=0 | token_age=60min | git髒檔=0 未推送=0 | dropbox_states=6` 同 `MoonTV: itv HTTP=200 | fork 最後 push 0 日前 | Upstream Sync=active | mtv=OK`，**冇 `command not found`** → 17:07 修嘅引號不平衡已喺 production 實跑確認修好。<!-- project: github.com/jyonline0604/website -->
- **22:03 巡檢**：8 job **errs 合計 0**、全部 status=ok（`f8b447b6` 17:55 delivered、23592 @ 17:56:39；`a6db95e0` 22:00 delivered、23593 @ 22:00:39）；heartbeat lane `9dc7d6c3` 21:33 ok、errs=0（17:03 嗰輪 timeout 造成嘅 errs=1 已自然清零）；**agentTurn 零交付 = 0**；三倉未推送 0 / 髒檔 0（workspace `0be816dcb`、Second-brain `0622904`、Max-backup `2729a6a`）；兩個 skill 四處 md5 唯一數 = 1（standards 168385 bytes / HISTORY 223459 bytes、av 41408 bytes）；MEMORY.md 641 行；網站 HTTP 200；itv.kofhk.com 200；V4 marker ✅；Dropbox token 21:00 續期；13:00 後 skill skip = 0；冇殘留 process。<!-- project: github.com/jyonline0604/website -->

## 2026-11-20 21:20 心跳巡檢：heartbeat-main 兩輪 error 根因 = provider `malformed_tool_call_arguments`<!-- project: github.com/jyonline0604/website -->
- **症狀**：`9dc7d6c3` heartbeat-main 今日兩輪 error（receipts：20:33:04→20:34:59、21:03:04→**21:13:04** = 正正 600 秒），21:14:04 下一輪 skipped → `consecutiveErrors` 自然清零，8 個 job 最終 errs 合計 = 0（唔使手動 disable/enable）。同場多輪 assistant exec 被「rejected before it ran」。<!-- project: github.com/jyonline0604/website -->
- **根因**：journald 20:34:15 / 20:34:53 / 20:38:32 / 20:39:00 有 4 次 `[provider-error] code=malformed_tool_call_arguments provider=minimax model=MiniMax-M3.1-Flash`（`repairAttempted=true` 仍失敗）→ 同一條大型 exec 原封不動重試就再撞同樣錯誤；加上心跳回合堆多輪 exec（重犯 2026-11-14 教訓），600 秒 hard timeout 被撞爆。<!-- project: github.com/jyonline0604/website -->
- **🔧 修復**：① 改用細 exec（拆成 read / 單一用途 shell）再逐步擴大，provider 出錯時唔重試原指令；② 教訓寫入 `docs/heartbeat-checklist.md` 並 `bash scripts/sync_heartbeat_scratch.sh` 同步入 cron job `9dc7d6c3` scratch；③ `novel-site-standards/SKILL.md` 版本 2.9.198 → 2.9.199 + 更新記錄，跑 `scripts/sync_skill_copies.sh`，三倉 push。<!-- project: github.com/jyonline0604/website -->
- **驗證（2026-11-20 21:2x）**：8 個 cron job errs 合計 = 0、全部 status=ok（08:15 `27d54b55` delivered、10:00 `23533480` delivered、11:00 `75d65637` delivered、12:55 `66957fcc` delivered、17:55 `f8b447b6` delivered + journald `outbound send ok` messageId 23599 @17:57:39）；三倉未推送 0 / 髒檔 0（workspace `5e7b56e9e`、Second-brain `f63abfb`、Max-backup `dfede4f`）；`novel-site-standards/SKILL.md` 168385 bytes 四處 md5 唯一數 = 1、`SKILL_HISTORY.md` 223459 bytes 唯一數 = 1；`novel-av-generator/SKILL.md` 41408 bytes 唯一數 = 1；網站 HTTP 200；V4 marker ✅；`scripts/_tmp_newmsg.txt` 已唔存在；全日 skill skip = 0；無殘留 git push / dropbox / cron process。<!-- project: github.com/jyonline0604/website -->
- **附帶確認（2026-11-19 分檔已收尾）**：`SKILL.md` 163331→**168385 bytes**（遠低於 200000 分檔門檻同 256000 loader 硬上限），`SKILL_HISTORY.md` 223459 bytes；`scripts/sync_skill_copies.sh` 已加 `sync_set standards-history`（2026-11-19 修正：HISTORY 冇 `version:` 行會被 ``continue`` 跳過 → 永遠唔會同步），四處 md5 唯一數各 = 1，分檔唔會再被覆蓋返。<!-- project: github.com/jyonline0604/website -->
- **教訓**：(a) **provider 出 `malformed_tool_call_arguments` 時唔可以原封不動重試同一條大型 exec** —— 重試等於再送一次同樣畸形嘅參數，會拖到 timeout；正確做法係縮細指令、拆細步驟或換 provider。(b) 心跳回合要短：一次 ops-snapshot + 一次核驗 + 出結論，唔好堆多輪 exec（600 秒 hard timeout 係硬上限，唔係建議值）。(c) heartbeat 自己嘅 error 唔使手動清理 —— skipped 唔算 error，下一輪自然清零。<!-- project: github.com/jyonline0604/website -->

## 2026-11-20 21:30 補充：`openclaw cron edit` 唔可以為 heartbeat-kind job 釘 per-job model<!-- project: github.com/jyonline0604/website -->
- **事實**：想直接幫 `9dc7d6c3` heartbeat-main 釘 `openrouter/nvidia/nemotron-3-nano-omni-30b-a3b-reasoning:free@openrouter:default` + 3 層同 provider fallback（用嚟永久隔離今日 `provider=minimax` 嘅 `malformed_tool_call_arguments`），兩次都失敗：① 傳短 id `9dc7d6c3` → `Automation not found`（要用完整 UUID `9dc7d6c3-617f-410d-9881-e87453c33037`）；② 用完整 UUID 但帶 `--model`／`--fallbacks` → `invalid cron.update params: cron.update payload.kind="agentTurn" requires message`（CLI 見到 model/fallbacks 就判定 payload 係 agentTurn）。<!-- project: github.com/jyonline0604/website -->
- **副作用檢查（已驗）**：兩次失敗後 DB 讀回 `payload` 仍係 `{"kind":"heartbeat"}`（無 model／fallbacks 欄）、`enabled=True`、`schedule={every:1800000ms, anchor 183942}`、`agentId=main`、`timeoutSeconds=None`、scratch `len=4664 / sha=ea2f39595ab4` 全部與操作前逐字相同 → **零副作用**，冇洗走任何嘢。<!-- project: github.com/jyonline0604/website -->
- **結論**：heartbeat lane **冇 job 級模型逃生門**，模型完全由 `agents.defaults.model.primary`（現時 `minimax/MiniMax-M3.1-Flash`）決定；要換模型只剩改全域 `agents.defaults.model` 一條路（需 gateway 重啟先生效，唔可以由 exec 重啟 gateway）。所以今次 `malformed_tool_call_arguments` 只能靠「心跳回合縮細 exec、唔好堆多輪」嚟防。<!-- project: github.com/jyonline0604/website -->
- **教訓**：改 cron payload 前，**先查 CLI 語意**（`openclaw cron edit --help`）—— 唔好假設任何 job kind 都支援 per-job model；同時每個 job kind 要有自己嘅模型策略（agentTurn 可以釘，heartbeat 唔可以）。<!-- project: github.com/jyonline0604/website -->

## 2026-11-22 08:15 早上簡報 `27d54b55` 零交付（`openclaw_repeated_tool_failures`）→ 補跑送達 messageId 23608<!-- project: github.com/jyonline0604/website -->
- **症狀**：08:15:00→08:29:02 `27d54b55` receipt **error**、`delivery_attempt_state=not-started`、errs=1；journald 08:15–08:40 **完全冇 outbound send ok** → 大肥喵今朝冇收到早上簡報。error 全文：`OpenClaw stopped this turn after 3 consecutive identical tool failures. Check the tool arguments or switch to a model with native tool calling before retrying.`；journald 08:28:51 `code=openclaw_repeated_tool_failures provider=openrouter model=nvidia/nemotron-3-nano-omni-30b-a3b-reasoning:free`。<!-- project: github.com/jyonline0604/website -->
- **根因**：簡報 job 用嘅免費 openrouter **omni 模型冇原生 tool calling** —— 一條壞 exec 連續送 3 次相同參數，OpenClaw 直接腰斬整個 turn（唔會 fallback），announce 冇內容可派 → 零交付。呢個係 2026-11-20 `malformed_tool_call_arguments`（provider=minimax）嘅同類問題嘅另一個面向：**弱 tool-calling 模型 × agentTurn 長 exec 鏈 = 高零交付風險**。<!-- project: github.com/jyonline0604/website -->
- **🔧 修復**：`openclaw cron run 27d54b55-3523-4475-8ad5-b07445cc4378` 補跑 → receipt 08:39:27→08:41:35 **ok / delivery=started**，journald **outbound send ok chatId=5344443732 messageId 23608 @08:41:33** → 簡報補回送達（遲咗約 26 分鐘）。補跑用 `nohup`／背景跑唔會即時出 receipt，必須之後查 receipt + journald 核實。<!-- project: github.com/jyonline0604/website -->
- **驗證**：補跑後 `27d54b55` cron state = `status=ok / del=delivered`；全 job errs 合計 = 1（只餘 `27d54b55` 嗰筆歷史 error，下一輪成功即清零）；其餘 7 個 job 全部 errs=0、delivered；網站 HTTP 200；三倉未推送 0 / 髒檔 0；skill 四處 md5 唯一數 = 1。<!-- project: github.com/jyonline0604/website -->
- **教訓**：(a) **`openclaw cron run` 係 enqueue 唔係同步執行** —— 回 `ok:true, enqueued:true` 只代表排咗隊，唔代表送達；一定要另外查 receipt `delivery_attempt_state` + journald `outbound send ok`。(b) 免費 openrouter omni 模型（nemotron-3-nano-omni）**唔適合做 agentTurn 簡報嘅 primary**（冇原生 tool calling，壞 exec 重複 3 次就零交付）；若果再出，要考慮將 primary 換成 tool calling 較穩嘅模型（north-mini-code / flint-v1.0 實測 HTTP 200）。(c) 弱模型出 `openclaw_repeated_tool_failures` 時**即刻補跑**，唔好等下一個排程 —— 補跑係已驗有效嘅自癒手段。<!-- project: github.com/jyonline0604/website -->

## 2026-11-23 12:55 中午簡報 `66957fcc` 零交付（第二次）→ 補跑無效，改用 plain reply 補送<!-- project: github.com/jyonline0604/website -->
- **症狀**：12:55:00→12:56:32 receipt **ok**、`delivery_attempt_state=not-started`、errs=0、cron state `del=not-delivered`；journald 由 12:55 起**完全冇** `outbound send ok`（今日最後一次出站係 11:01:49 版本檢查）→ 大肥喵收唔到中午簡報。與 2026-11-19 12:55、2026-11-22 08:15 同一型：**零交付但唔報錯**。<!-- project: github.com/jyonline0604/website -->
- **根因**：agent turn 正常完成但**最終回覆空字串** → announce 冇嘢可派。job primary 仍係 `nemotron-3-nano-omni-30b-a3b-reasoning:free`（免費、冇原生 tool calling）。另核實 `sitemap.xml` 線上只到 1932 係**假象** —— sitemap 由 `news-backup-cron.sh`（10:10／16:10）生成，11:30 V7 同步 ch1933-1938 之後未到生成時段；Pages 部署本身 12:25 巡檢已報 **本地=1938 線上=1938**（含 template 檔共 1939）。<!-- project: github.com/jyonline0604/website -->
- **處理**：補跑兩次（12:58 nohup、13:04 同步 `openclaw cron run`）都冇出站；heartbeat lane 嘅 `message` 工具本回合不可用、`conversations_send` 有 outputSchema bug → 改用**本回合 plain assistant reply** 直接補送完整簡報內容（實測現況：網站 200、8 job errs 合計 0、三倉 0/0、磁碟 16%、mem 可用 3.3Gi、load 0.85、V5/V6 ch1927-1932、V7 ch1933-1938）。<!-- project: github.com/jyonline0604/website -->
- **教訓**：(a) **零交付係「errs=0 + receipt del=not-started + journald 冇 outbound send ok」三個條件同時成立**，單靠 errs 一定睇唔出。(b) 補跑係 enqueue 語意，**唔保證即刻出站** —— 補跑後要等新 receipt + 再核 journald，唔好見到 `ok:true` 就當送咗。(c) 連補跑都唔出站時，heartbeat lane 唯一可靠路徑係**本回合 plain assistant reply**（`message` 工具喺 heartbeat 回合可能被限制、`conversations_send` 有 schema bug）。(d) sitemap 落後唔等於網站落後 —— 要用 `pages_deploy_recovery` 嘅「本地 vs 線上章節數」做準，唔好淨睇 sitemap。<!-- project: github.com/jyonline0604/website -->
## 2026-11-23 17:40 心跳巡檢：中午簡報零交付 + 死鏈 fallback 退役 <!-- project: github.com/jyonline0604/website -->
- **症狀**：66957fcc 中午簡報 12:55 今日 receipt = status=ok + delivery=not-delivered + message=NO_REPLY（announce 無嘢可送）→ 大肥喵完全冇收到中午簡報；11-20～11-22 三日都係 delivered。
- **根因鏈**：minimax 429「已达到 Token Plan 用量上限」→ fallback nemotron-3-nano-omni-30b-a3b-reasoning:free 撞 output token limit（reason=format）→ fallback openrouter/cohere/north-mini-code:free 已被 OpenRouter 移除（HTTP 404, no provider serves this model anymore）→ 最終回覆空字串 → NO_REPLY。
- **實測可用 free 模型**（scripts/probe_providers.py 2026-11-23 17:39）：nvidia/nemotron-3-nano-omni-30b-a3b-reasoning:free 200 OK、nvidia/nemotron-3-ultra-550b-a55b:free 200 OK、recursive/flint-v1.0:free 200 OK；cohere/north-mini-code:free 404 已死、poolside/laguna-s-2.1:free 404 已死。
- **已修復**：① 6 個 cron job（27d54b55 / 66957fcc / f8b447b6 / 75d65637 / fb128f67 / 23533480）payload.fallbacks 全部清走 north-mini-code，改為 nemotron-3-ultra-550b-a55b:free → recursive/flint-v1.0:free；② config agents.defaults.model.fallbacks + agents.defaults.modelPolicy.allow + agents.entries.main.modelPolicy.allow 同步清走（備份 ~/.openclaw/openclaw.json.bak.2026-11-23）；③ scripts/cron-guardian.sh FALLBACKS 模板同步更換，避免重建時洗返死鏈。
- **教訓**：provider 會喺免費計劃上突然移除模型（404）；fallback 鏈每次加/換模型後必須用 scripts/probe_providers.py 實測 HTTP 狀態，唔可以只睇 openclaw models list 顯示 Auth: yes（north-mini-code 一直係 Auth: yes 但實際已死咗）。
- **待大肥喵出手（沿用 11-13／11-14 同一條，唔重複問，但今日再爆）**：MiniMax Token Plan 額度再次耗盡（17:06 起持續 429，16:38／17:07 心跳回合同 12:55 簡報全部因 rate-limit recovery 失敗）。

## 2026-11-23 18:40 三倉收尾 + SKILL.md v2.9.203<!-- project: github.com/jyonline0604/website -->
- **SKILL.md 更新**：novel-site-standards 加咗 2026-11-23 條目（north-mini-code / laguna-s-2.1 已 404 死模型、必須用 scripts/probe_providers.py 實測、404 要移除唔係排尾），版本 2.9.202 → **2.9.203**；四處 SKILL.md + SKILL_HISTORY.md 經 scripts/sync_skill_copies.sh 同步，md5 唯一數各 = 1。<!-- project: github.com/jyonline0604/website -->
- **三倉同步修正**：17:40 條目之前只喺 workspace（MEMORY.md 679 行 vs Second-brain / Max-backup 672 行，md5 唔一致）→ 已抄送兩倉，三倉 MEMORY.md 回復一致並 commit + pull --rebase + push。<!-- project: github.com/jyonline0604/website -->
- **修正 2026-11-22 教訓(b)**：MEMORY.md 嗰句「north-mini-code / flint-v1.0 實測 HTTP 200」已被 11-23 probe 推翻（north-mini-code = 404）；原文保留作歷史記錄，以本條目為準。<!-- project: github.com/jyonline0604/website -->
- **補跑送達（18:36）**：\`openclaw cron run 66957fcc-9c64-492a-a931-51efd3c8dbd2\` → receipt 18:36:09 status=ok / delivery=started，journald **outbound send ok chatId=5344443732 messageId 23621 @18:36:53** → 中午簡報今日終於真實送達大肥喵（此前 12:55 嗰輪 + 13:30 補送都冇出站）。<!-- project: github.com/jyonline0604/website -->
- **死鏈退役後首次驗證（11-24 08:15）**：退役 north-mini-code 落嘅第一個排程簡報 —— 早上簡報 27d54b55 08:15:00 receipt status=ok / delivery=started，journald outbound send ok chatId=5344443732 messageId **23623** @08:17:35 → 一次過達、零補跑、errs 維持 0，證明改鏈後唔會再出現 12:55 嗰種「status=ok 但零交付」。<!-- project: github.com/jyonline0604/website -->
- **交付狀態核實**：今日 8 job errs 合計 0；17:55 傍晚簡報 delivered（journald outbound send ok messageId **23620** @17:55:45）；12:55 中午簡報今日零交付，且 13:30 嗰次「message tool 補送」喺 journald **冇** outbound 記錄 → 大肥喵實際未收到（08:17:41 / 10:01:34 / 11:00:43 / 11:01:17 / 11:01:49 / 17:55:45 之外冇任何出站）。<!-- project: github.com/jyonline0604/website -->

## 2026-11-24 11:05 OpenClaw 最新版已跳到 2026.11.7 + 死鏈退役後首次排程簡報即達<!-- project: github.com/jyonline0604/website -->
- **版本**（`75d65637` 11:00 版本檢查）：當前 **2026.11.3 (847611d)** → 最新 **2026.11.7**（npm view 實測 2026.11.7；`openclaw-version.json` last_checked 2026-11-24T11:01:21、update_available=true）。script 自身已用 `openclaw message send --channel telegram --target 5344443732` 發通知（journald `outbound send ok` messageId **23625** @11:00:44），cron job announce 再送一份 **23626** @11:00:57 → **升級通知已由 script 自動送達，唔使重複通知**。<!-- project: github.com/jyonline0604/website -->
- **更正**：MEMORY.md 11-18 條目同 11-23／11-24 日誌內多處寫住「最新 2026.11.5」—— 由 11-23 11:01 起已經係 **2026.11.7**（11-20 為 .6、11-23 起 .7），舊行保留作歷史記錄，**現行版本係 .7**。<!-- project: github.com/jyonline0604/website -->
- **待大肥喵出手（沿用同一條，唔重複問）**：升級仍需大肥喵喺 chat 送 `/update`（agent 唔可以自己 exec `openclaw update`／npm 全域安裝／停 gateway）；MiniMax Token Plan 額度充值（11-23 17:06 起 429，18:00 後已恢復）。<!-- project: github.com/jyonline0604/website -->
- **死鏈退役後首次驗證**：11-24 08:15 早上簡報 `27d54b55` receipt status=ok / delivery=started，journald `outbound send ok` messageId **23623** @08:17:35 → 一次過達、零補跑、errs 維持 0，證明改鏈後唔會再出現「status=ok 但零交付」。<!-- project: github.com/jyonline0604/website -->
- **中午簡報首次排程即達（11-24 12:55）**：`66957fcc` 今日 12:55:00 receipt status=ok / delivery=started，journald `outbound send ok chatId=5344443732 messageId 23628 @12:56:24` → 零補跑一次過達，**11-23 嗰宗「status=ok 但零交付」個案正式結案**；今日出站共 6 次（23623/23624/23625/23626/23627/23628）。<!-- project: github.com/jyonline0604/website -->
- **MiniMax 額度已恢復（11-24 18:03 核實）**：00:00→18:03 只 1 次 minimax 400 requires adaptive thinking（已知 thinking clamp 問題、fallback 接住、errs=0），**冇任何 429 / Token Plan 額度耗盡** → 11-23 17:06 起嘅「充值」待辦可撤，唔再催；仍待用戶只剩 OpenClaw 2026.11.3 → 2026.11.7 送 /update（script 今日 11:00 已自動發通知 23625）。<!-- project: github.com/jyonline0604/website -->

## 2026-11-25 11:05 版本檢查：最新 2026.11.9（通知已由 script 自動送達）+ 死鏈退役後連續兩日零補跑<!-- project: github.com/jyonline0604/website -->
- **版本**（`75d65637` 11:00 版本檢查）：當前 **2026.11.3 (847611d)** → 最新 **2026.11.9**（`openclaw-version.json` last_checked 2026-11-25T11:01:42、update_available=true）。script 自身 `openclaw message send` 通知已出站（journald `outbound send ok` messageId **23633** @11:01:16），cron job announce 再送 **23634** @11:01:20 → **升級通知已送達大肥喵，唔使重複通知**。<!-- project: github.com/jyonline0604/website -->
- **更正**：11-24 記錄嘅「最新 2026.11.7」已再跳一版 → 11-25 為 **2026.11.9**（每日一版，舊行保留作歷史，**跟 openclaw-version.json / npm view 為準**）。<!-- project: github.com/jyonline0604/website -->
- **待大肥喵出手（沿用同一條，唔重複問）**：升級仍需大肥喵喺 chat 送 `/update`（agent 唔可以自己 exec `openclaw update`／npm 全域安裝／停 gateway）；MiniMax Token Plan 額度充值（11-23 爆過，之後已恢復）。<!-- project: github.com/jyonline0604/website -->
- **死鏈退役後連續兩日零補跑**：11-24 08:15 早上簡報 messageId **23623** @08:17:35、11-25 08:15 早上簡報 messageId **23631** @08:16:23（gateway 08:10 systemd 一次性正常重啟後第一次排程簡報照樣一次過達）→ 退役 north-mini-code 之後再冇出現過「status=ok 但零交付」。<!-- project: github.com/jyonline0604/website -->

## 2026-11-25 16:15 心跳巡檢：全綠（死鏈退役後連續三日排程簡報即達）<!-- project: github.com/jyonline0604/website -->
- **cron**：8 個 job errs 合計 0、全部 status=ok；08:15 早上簡報 27d54b55、10:00 Audio Sync 23533480、11:00 版本檢查 75d65637、12:55 中午簡報 66957fcc（receipt status=ok / del=started，journald outbound send ok messageId **23635** @12:57:02）、03:00 Memory Dreaming fb128f67、heartbeat lane 各輪 ok 無 timeout。<!-- project: github.com/jyonline0604/website -->
- **交付**：今日出站 5 次（23631 @08:16:23 早上簡報、23632 @10:00:50 Audio Sync、23633/23634 @11:01 版本檢查、23635 @12:57:02 中午簡報）→ 與 receipt 一一對應，**零交付 = 0**（退役 north-mini-code 後連續三日排程簡報即達、零補跑）。<!-- project: github.com/jyonline0604/website -->
- **provider**：00:00→16:15 真 provider-error / lane task error 只 1 次（03:03:31 minimax 400 requires adaptive thinking）——已知問題、fallback 接住、errs=0；08:00 後 0 次。<!-- project: github.com/jyonline0604/website -->
- **三倉**：dirty=0 / 未推送=0（workspace c15ec1685、Second-brain 42768de、Max-backup 5c95338）；MEMORY.md 701 行、memory/2026-11-25.md 三倉 md5 一致。<!-- project: github.com/jyonline0604/website -->
- **skill**：兩個 skill 四處 md5 唯一數 = 1（standards cfbf32ed / 175249 bytes、av 2b8be88b / 41408 bytes，均低於 200000 分檔門檻）；Skipping invalid skill = 0。<!-- project: github.com/jyonline0604/website -->
- **其他**：章節 1951 份、敏感檔命中 0、網站 kofhk.com HTTP 200、Dropbox token 15:00:03 續期、system cron 14 行；gateway 08:10 重啟後穩定（新 PID 1484、stability 無新 stop_close_failed）。<!-- project: github.com/jyonline0604/website -->
- **待用戶事項（沿用同一條，唔重複催）**：OpenClaw 2026.11.3 → 2026.11.9 需大肥喵喺 chat 送 /update（通知已由版本檢查 script 自動送達，見 11:05 條目）；MiniMax Token Plan 額度充值。<!-- project: github.com/jyonline0604/website -->
- **主機 poweroff 會令 agent cron 錯過原定時段**：11-25 21:52:42 systemd-logind 主動 poweroff（成部機關機，唔係 gateway 崩潰），23:28:31 重開機 —— 22:00 健康報告錯過，gateway 復原後 23:30:36 補跑、23:31:24 出站送達（messageId 23637）；heartbeat lane 22:13／22:43／23:13 三輪因服務停機而無跑（skipped 唔算 error）。**判斷「gateway 空窗」根因要先睇 system journal 有冇 poweroff / logind 訊息，唔好當成崩潰去查 stability 檔**。<!-- project: github.com/jyonline0604/website -->

## 2026-11-28 11:10 版本檢查：最新 2026.11.10 + 11-28 中斷復原核實<!-- project: github.com/jyonline0604/website -->
- **版本**（75d65637 11:00 版本檢查）：當前 **2026.11.3 (847611d)** → 最新 **2026.11.10**（openclaw-version.json last_checked 2026-11-28T11:00:26、update_available=true）。script 自身 openclaw message send 通知已出站（journald outbound send ok messageId **23655** @11:00:19），cron announce 再發 **23656** @11:00:25 → **升級通知已由 script 自動送達大肥喵，唔使重複通知**。<!-- project: github.com/jyonline0604/website -->
- **更正**：MEMORY.md 11-25 條目寫住「最新 2026.11.9」—— 11-27 11:02 起已經係 **2026.11.10**，11-28 11:00 確認仍為 .10（每日跳一版，舊行保留作歷史，**跟 openclaw-version.json / npm view 為準**）。<!-- project: github.com/jyonline0604/website -->
- **中斷復原核實（11-28 11:00 一次 exec timeout）**：cron 75d65637 嘅 agent turn 喺 exec 等候期間超時，只出咗「[LOOP_STATUS: RUNNING] Checking OpenClaw version, please wait.」佔位訊息（messageId 23656），**但 script 本身已完成並自行發出真實版本通知 23655** → 交付冇缺失，只係 job 自己嘅完成報告冇寫出。receipt 仍係 status=ok / del=started，8 個 job errs 合計 0。<!-- project: github.com/jyonline0604/website -->
- **heartbeat lane 今日上午多輪 skipped**：receipt 顯示 08:33／09:03／09:33／10:03／10:33／11:03 六輪皆 skipped: requests-in-flight（主會話做中斷復原長回合霸住 lane）—— skipped 唔算 error、errs=0，唔需要處理；恢復後會自行接返。<!-- project: github.com/jyonline0604/website -->
- **待大肥喵出手（沿用同一條，唔重複問）**：升級仍需大肥喵喺 chat 送 /update（agent 唔可以自己 exec openclaw update／npm 全域安裝／停 gateway）；MiniMax Token Plan 額度充值。<!-- project: github.com/jyonline0604/website -->

## 2026-12-05 16:45 OpenClaw 升級 2026.11.11 → 2026.12.3 + 心跳 lane 新錯誤模式（no recorded inference account）<!-- project: github.com/jyonline0604/website -->
- **7 日停機空窗（11-28 16:23 → 12-04 22:06）**：openclaw-gateway 嘅 systemd user unit 期間完全冇日誌行，12-04 22:06 主機因 unattended-upgrade 重啟；期間 6 個 agentTurn 簡報 job（08:15／10:00／11:00／12:55／17:55／22:00）全部錯過，receipt 由 11-28 15:33 直接跳到 12-05 16:10。<!-- project: github.com/jyonline0604/website -->
- **升級**：update run 5e734fa9 令閘道連環重啟 3 次（16:10:13 → 16:19:55 → 16:30:40），最終 PID 21572、版本 **2026.12.3 (c690870)**、NRestarts=0。錯過嘅 job 自動補跑（a6db95e0 16:10:58、f8b447b6 16:13:01、fb128f67 16:13:06、27d54b55 16:13:11、23533480 16:13:16、75d65637 16:13:21）；66957fcc 中午簡報 16:13:26 被重啟打斷（interrupted + OPENCLAW_RESTART_ABORT）→ 16:22:36 重跑 status=ok / del=started。<!-- project: github.com/jyonline0604/website -->
- **新錯誤模式（2026.12.3）**：9dc7d6c3 心跳 lane 16:12:56 status=error，error = Automation has no recorded inference account（runtime 會行 minimax/MiniMax-M3.1-Flash + stored account minimax:cn）。修法：openclaw automations edit <jobId> --model minimax/MiniMax-M3.1-Flash@minimax:cn，或者對合資格 host-managed account 用 openclaw doctor --fix 記錄（唔釘死 model）。重跑／fallback 救唔到。<!-- project: github.com/jyonline0604/website -->
- **交付核對口徑轉變**：2026.12.3 開始閘道出站記錄由 journald 轉去 ~/.openclaw/logs/openclaw-YYYY-MM-DD.log 檔案 log，journald 只剩 startup／診斷級別 → 核實 telegram 出站要同時查 delivery_queue_entries（cron-direct-delivery 佇列）同檔案 log。今日只有 f8b447b6（16:15:48）同 a6db95e0（16:11:24）兩條出站佇列 status=completed，其餘補跑 job 未見出站 → **補跑內容未必真送到 Telegram**。<!-- project: github.com/jyonline0604/website -->
- **版本檔**：升級完成前 openclaw-version.json 仲寫住 current=2026.11.11 / latest=2026.12.3 → 已重跑 scripts/check_openclaw_update.py，current=latest=2026.12.3、update_available=false，簡報 digest 唔會再錯報有更新可用。<!-- project: github.com/jyonline0604/website -->
- **待用戶事項**：MiniMax Token Plan 額度充值（11-23 爆過，12-01 至今冇再見 429）；OpenClaw 升級已自行完成，唔再需要 /update。<!-- project: github.com/jyonline0604/website -->

## 2026-12-05 17:00 修正：空窗根因 = gateway service 冇跑（唔係主機關機）+ 今日補跑多數冇送到 Telegram<!-- project: github.com/jyonline0604/website -->
- **空窗精確根因**：2026-11-28 16:30 → 2026-12-04 22:00 期間，openclaw-gateway 嘅 systemd user unit 完全冇任何 log 行（只有 1 行 No entries），但同期 system journal 有 1.5 萬行（host 一直開住、system cron 有活動）→ **唔係主機關機，係 gateway service 冇跑／冇被拉起**（unit 本身 enabled + Restart=always，所以係被外部停咗或啟動後即刻死）。12-04 22:06 host 經 unattended-upgrade-shutdown → GNOME shutdown → shutdown.target 重開機，gateway 隨 systemd 拉起，但**仍然冇觸發任何 automation**（cron receipt 由 11-28 15:33 直接跳到 12-05 16:12）。<!-- project: github.com/jyonline0604/website -->
- **今日補跑交付實況（delivery_queue_entries 逐條核）**：16:12-16:22 補跑 6 個 agentTurn job，但**只有 2 條真係出站** —— a6db95e0 健康報告（outbound-prepared-v1 completed @16:11:24）、f8b447b6 傍晚簡報（completed @16:15:48）；**27d54b55 早上簡報、23533480 Audio Sync、75d65637 版本檢查、66957fcc 中午簡報（16:22 重跑）receipt 都係 del=started，但完全冇出站佇列 → 內容大概率冇送到 Telegram**。今輪 17:55 傍晚簡報同 f8b447b6 同一條路徑、16:15 已驗通，應可正常送達。<!-- project: github.com/jyonline0604/website -->
- **心跳 lane 兩個 error 已分別處理**：① 16:12:56 Automation has no recorded inference account（2026.12.3 新限制）→ 而家 job 已有 inferenceBinding（provider minimax / profileId minimax:cn / source auto），16:42 輪已唔再撞呢個錯；② 16:42 輪 error = cron: job execution timed out (last phase: model-call-started)，即撞 600 秒心跳硬 timeout（主會話長回合霸住 lane）→ 16:53 輪 running 正常。<!-- project: github.com/jyonline0604/website -->
- **兩條待用戶事項已過期**：① OpenClaw 已於今日 15:46-16:30 自動升級到 **2026.12.3 (c690870)** → 唔再需要送 /update；② MiniMax Token Plan 自 12-01 起冇再見 429 → 額度已恢復。<!-- project: github.com/jyonline0604/website -->

## 2026-12-05 17:05 補跑（27d54b55 + 66957fcc）並最終核查<!-- project: github.com/jyonline0604/website -->
- 17:00 對今日**零出站**嘅 27d54b55 早上簡報同 66957fcc 中午簡報執行 `openclaw cron run` 補跑（enqueue 語意，兩輪 16:59 開始 running），用同一套 delivery_queue_entries 逐條核出站。<!-- project: github.com/jyonline0604/website -->
- 今日出站總數仍只有 2 條（a6db95e0 健康報告 @16:11:24、f8b447b6 傍晚簡報 @16:15:48）→ 補跑係否真送到 Telegram 以 queue 出站列為準，唔可以只睇 receipt del=started。<!-- project: github.com/jyonline0604/website -->
- **本日收尾結論**：① 7 日空窗根因 = gateway service 冇跑（已修正記錄）；② OpenClaw 已自動升級 2026.12.3，/update 待辦過期；③ MiniMax 額度 12-01 起冇 429，充值待辦過期；④ 心跳 lane inferenceBinding 已自動記錄（minimax:cn），16:42 輪 timeout 屬長回合霸 lane。<!-- project: github.com/jyonline0604/website -->

## 2026-12-05 17:15 交付證據更正（用錯咗 delivery_queue_entries）＋ 7 日空窗根因鎖定<!-- project: github.com/jyonline0604/website -->
- **交付證據更正（推翻自己 17:00／17:05 兩條判斷）**：我先前用 delivery_queue_entries 判斷「今日只有 2 條出站、其餘補跑冇送到」係**錯嘅** —— 嗰個表淨係記 announce/prepared 路徑，唔係完整出站帳。真正嘅證據係 Telegram direct session（agent:main:telegram:direct:5344443732）transcript：今日 14 條訊息全部有落地 —— 16:13:49 版本通知、16:14:01×2 版本檢查 announce、16:14:38 簡報、16:15:48 簡報、16:25:25/26 報告、**17:01:19 補跑簡報**、**17:01:31 補跑中午簡報**。→ 結論：**中午簡報 12:55 今日確實送達（17:01:31）**，早上簡報補跑亦達（17:01:19）。<!-- project: github.com/jyonline0604/website -->
- **核實交付嘅正確次序**：① cron receipt（delivery_attempt_state）② Telegram direct session transcript（真正落地嘅訊息）③ delivery_queue_entries 只係 announce/prepared 佇列，**唔可以當成完整出站帳**（會誤判零交付）。<!-- project: github.com/jyonline0604/website -->
- **7 日空窗根因鎖定**：openclaw-gateway 嘅 systemd user unit 由 **11-28 16:23 最後一次 Started 之後，到 12-05 15:34 之前完全冇再起過**（11-29～12-03 每日 unit journald 只有 1 行 "No entries"，但同期 system journald 每日 1900～2600 行 → host 一直開住，係**閘道 service 冇跑**，唔係主機關機）；期內零 cron receipt、零 Telegram 訊息。關鍵線索：unit 設定有 **RestartPreventExitStatus=78**，即係閘道如果以 exit code 78 離開，systemd **唔會重啟佢** → 11-28 升級到 2026.11.11 後閘道一旦以 78 離開就永久躺平，直到 12-04 22:06 主機 unattended-upgrade 重啟先由 systemd 拉起。<!-- project: github.com/jyonline0604/website -->
- **今日恢復路徑**：12-05 15:34 有一次 trigger=cli 嘅 update run（→ 2026.12.3, c690870），閘道隨之連環重啟 16:10:13／16:19:55／16:30:40；**升級後 automation 排程恢復**，16:12 起把 7 日內錯過嘅 job 一次過補跑（a6db95e0 16:10:58、f8b447b6 16:13:01、fb128f67 16:13:06、27d54b55 16:13:11、23533480 16:13:16、75d65637 16:13:21、66957fcc 16:13:26 被重啟打斷 → 16:22:36 重跑），內容全部有送達。<!-- project: github.com/jyonline0604/website -->
- **心跳 lane errs=2（自造）**：16:42 同 16:53 兩輪 error 皆 'cron: job execution timed out'（600 秒硬 timeout）—— 原因係我做深度調查嘅長回合霸住 lane。教訓：心跳回合要短，深度調查留返普通 turn（清單 2026-11-14 條文），唔好喺心跳回合堆工具呼叫。<!-- project: github.com/jyonline0604/website -->
- **待用戶事項**：/update 已由 15:34 嘅 update run 完成（2026.11.3 → 2026.12.3，npm latest 亦係 2026.12.3）→ 唔再需要送 /update；MiniMax Token Plan 12-01 起冇 429 → 額度已恢復。<!-- project: github.com/jyonline0604/website -->

- **自癒加強（避免 7 日式停擺重演）**：scripts/cron-guardian.sh 加入「閘道 service 唔 active → systemctl --user restart → 等 25 秒 → 重試 cron list」；守衛本身由 system crontab 09:30／21:30 執行，空窗期一直行得到（就係靠佢 09:30 發現 job 缺失）→ 補呢層就係最低成本嘅閘道自癒。bash -n 通過，17:09 實跑全綠，crontab 仍 14 行，已退役嘅 send-briefing.sh / dropbox-volume4-daily-sync.sh 冇被加返。<!-- project: github.com/jyonline0604/website -->


## 2026-12-05 17:30 根因最終確認：state SQLite 損壞 → 閘道 exit 78 → systemd 因 RestartPreventExitStatus=78 唔重啟 → 7 日完全停擺<!-- project: github.com/jyonline0604/website -->
- **根因鏈（11-28 16:19 → 12-05 16:07）**：① 11-28 16:19 起閘道連環報 Shared-state worker lost its retained native database 同 SQLite integrity_check failed ... database disk image is malformed（state/openclaw.sqlite 損壞）；② 16:23:38 主程序被 KILL、16:23:50 以 **exit 78 (CONFIG)** 離開；③ unit 有 **RestartPreventExitStatus=78** → systemd 視 78 為「設定錯誤、唔好自動重試」→ **閘道從此冇再被拉起**（11-29～12-03 每日 unit journald 只有 1 行 No entries，但同期 system journald 每日 1900～2600 行 → host 一直開住，係 service 冇跑）；④ 12-04 22:06 主機 unattended-upgrade 重開機，systemd 拉起閘道 → 同一個損壞 DB 令佢 **20 秒內再次 exit 78**；⑤ 12-05 16:07 損壞 DB 被隔離成 openclaw.sqlite.corrupt-20261205-160757 並重建（現時 integrity_check = ok、cron_jobs 19 行、receipts 591 行）；⑥ 12-05 16:22 update run 升到 2026.12.3，閘道連環重啟後 automation 排程恢復，7 日錯過嘅 job 一次過補跑並全部送達。<!-- project: github.com/jyonline0604/website -->
- **教訓**：① 閘道「唔起」唔等於主機關機 —— 要分開講 **system journald 有活動但 openclaw-gateway unit 冇 log 行**（service 冇跑）同 **system journald 都冇活動**（主機關機）；② **exit 78 = CONFIG 錯誤**，喺有 RestartPreventExitStatus=78 嘅 unit 入面 = systemd 唔會重試 → 閘道可以永久躺平；③ state SQLite 損壞（malformed）會令閘道起唔到，systemd 表面只見 exit-code，**重啟主機都救唔返**（同一個壞檔，12-04 就係咁）；④ 見到 database disk image is malformed 就要懷疑 DB 損壞並隔離重建，唔好只當 config 問題。<!-- project: github.com/jyonline0604/website -->
- **守衛自癒嘅局限（如實記錄）**：今次加嘅「cron-guardian 見閘道 service 唔 active 就 systemctl --user restart」**救唔返今次呢次**（DB 損壞 → 單純重啟一樣 exit 78 收場，12-04 就係咁）；真正救返嘅係升級流程內嘅 DB 隔離 + 重建。守衛重啟自癒對「閘道無故退出但 DB 正常」呢類有效，值得保留，但**唔可以當成 DB 損壞嘅修復手段**；若果要自動處理 DB 損壞，需要喺守衛加 integrity_check + doctor --fix 隔離步驟（本次未做，等大肥喵決定）。<!-- project: github.com/jyonline0604/website -->

- **2026-12-05 20:40 交付證據口徑再修正**：OpenClaw 2026.12.3 起 journald **唔再打 `outbound send ok`**（今日 gateway unit 1067 行 grep = 0 命中），舊口徑會誤判「零交付」。**現行口徑**：① cron receipt `status` + `delivery_attempt_state`；② `delivery_queue_entries`（completed + ack）；③ Telegram 出站真證據 = `agents/main/agent/openclaw-agent.sqlite` → `session_windows`（`session_key='agent:main:telegram:direct:5344443732'`）攞 `session_id` → `session_transcript_fts` 查 `role='assistant'`（⚠️ `timestamp` 係 epoch ms；⚠️ `session_id` 係 UUID、唔含 telegram 字樣，唔可以直接 LIKE 查 FTS）。已核實今日 17:55:58 傍晚簡報、17:17:48 根因報告、17:01:31 中午簡報三條出站真實存在。<!-- project: github.com/jyonline0604/website -->

- **2026-12-06 08:34 主機重開機 → 08:15 早上簡報零交付 → 已補跑交付**：主機今日 **08:34:11 重開機**（`uptime -s` = 2026-12-06 08:34:11、system journal 有 `unattended-upgrade-shutdown`；**唔係**閘道崩潰，systemd user unit 正常拉起新 PID **1589**、NRestarts=0）。`27d54b55` 早上簡報錯過 08:15 時段，08:38 閘道復原後自動補跑，但 agent **用錯 apply_patch 格式**（journald：`The first line of the patch must be '*** Begin Patch'` / `The last line of the patch must be '*** End Patch'`）→ run `outcome=error`、`error="⚠️ Apply Patch failed"`、receipt `st=error / del=not-started` → **零交付**。**已補跑交付**：08:41:49 補跑、08:44:11 `st=ok / del=started`、Telegram transcript **08:44:08** 出站「📰 香港簡報 (2026年12月06日) 📊 晨間簡報」。<!-- project: github.com/jyonline0604/website -->
- **教訓（結構性，唔靠文字警告）**：① 主機重開機後閘道復原會自動補跑錯過嘅 agentTurn job，但**補跑一樣可能撞工具格式錯誤而零交付** → 補跑後**必須**核對 receipt `delivery_attempt_state` + Telegram transcript 出站，唔可以見到「有 run 過」就算數；② `apply_patch` 格式錯誤會令**成個 run 直接 error 零交付**（唔會重試），所以簡報 job 應該唔好俾 agent 用 `apply_patch`（改用 `exec`／`write`／`edit`），用**結構減少犯錯機會**而唔係加文字警告。<!-- project: github.com/jyonline0604/website -->
- **待辦（結構性加固，未做）**：4 個 agentTurn 簡報 job（`27d54b55`／`66957fcc`／`f8b447b6`／`23533480`）嘅 `toolsAllow` 仍然包含 `apply_patch`，理想做法係移除，並同步改 `scripts/cron-guardian.sh` 模板（否則下次重建會還原）。⚠️ `cron edit` 會重置未指定欄位，必須帶齊 model／fallbacks／timeout-seconds／tools／message 逐項 diff 核對。<!-- project: github.com/jyonline0604/website -->

- **2026-12-06 10:35 修兩個真 bug（新聞 pipeline 停咗 2 日）**：① `update_data.py` 嘅 `fetch_rss()` 撞到單一 RSS 源 429（CoinDesk `https://www.coindesk.com/arc/outboundfeeds/rss/`）時，`retry_on_failure` 最後一次會 `raise` → 例外直接昇出 `fetch_rss` → **成個 `update_data.py` 崩潰**，令 `scripts/news-backup-cron.sh`（10:10／16:10 system cron）3 次重試全部失敗 → **連 `generate_sitemap.py`／`generate_rss.py` 都冇行到** → `sitemap.xml`／`feed.xml` 停喺 2026-12-04（`<lastmod>` 全部係 12-04、feed `lastBuildDate` 12-04）。修復：`fetch_rss` 用 `try/except` 包住 `retry_on_failure`，單源失敗只略過嗰個源（印「⚠️ 略過此來源」），其餘照跑 → 實跑 `update_data.py` 完成「AI 新聞 20 條 + 財經新聞 8 條 + CoinGecko 成功 + 市場數據已更新」，`sitemap.xml`／`feed.xml` 已重建（`<lastmod>2026-12-06`、feed `lastBuildDate` 10:35:54）。② `yfinance` 模組 **長期缺失**（`No module named 'yfinance'`，news-backup log 累計 1054 次）→ 股票／期貨／債券報價全部 fallback 用舊數據。已裝：`python3 -m pip install --break-system-packages yfinance`（pip 25.1.1 / Python 3.14）→ 重跑後 yfinance 錯誤消失。<!-- project: github.com/jyonline0604/website -->
- **教訓**：① **單一外部源唔應該有能力炸斷成條 pipeline** —— RSS／API 類抓取必須逐源 try/except 隔離（AI 新聞段已包、財經新聞段漏咗）。② 「每日數據更新」呢類 job 嘅成功標準唔應該淨係睇 JSON 檔更新 —— 一定要連 **`sitemap.xml`／`feed.xml` 嘅 lastmod／lastBuildDate** 一齊核（本次就係靠 sitemap 停 2 日先發現）。③ 系統 Python 缺第三方模組要用 `pip install --break-system-packages`（Debian/Ubuntu PEP 668 限制），裝完要實跑驗證錯誤消失。<!-- project: github.com/jyonline0604/website -->

- **2026-12-06 11:15 修兩個真 bug（GitHub Actions 連續 4 次紅 + V7 靜靜漏章）**：① 用戶張圖顯示 `[jyonline0604/website] 每日自動更新數據` run failed（#444，步驟 5 失敗）。追查發現 runs #441～#444（12-04～12-05）全部同一位置失敗。根因：`update_data.py` 嘅 `fetch_rss()` 撞 CoinDesk RSS HTTP 429 → `retry_on_failure` 最後一次 `raise` → 例外昇出 → script 崩潰 → **GitHub Actions 步驟失敗令後面「重建 sitemap/feed」+「提交數據」被自動 skip** → `sitemap.xml`／`feed.xml` 凍結（停喺 12-04）。用 `git show b170c8b7:update_data.py` 本地重現咗完全一樣嘅 Traceback（CoinDesk 429 → `urllib.error.HTTPError` 昇出 `main()`），確認根因。修復：逐源 try/except 隔離 + 財經新聞全部源失敗時保留舊數據（唔會清空成 0 條）；workflow 改 `continue-on-error: true` + 後續步驟 `if: always()` + 新增「結果匯報」步驟決定紅綠 + 提交前驗證 JSON 完整 + `git pull --rebase --autostash`（house pattern，同 chat-worker 一致）+ `fetch-depth: 0` + `requirements.txt` 依賴 + timeout 10→15。② 同一輪發現 12-06 11:30 V7 sync 靜靜漏章：`dropbox_volume7_sync.py` 用 `encoding='utf-8'` 硬讀 Dropbox txt，但 CH2015 係 GBK/ANSI → `UnicodeDecodeError: 'utf-8' codec can't decode byte 0xa5 in position 11885` → **炸斷成個 `process_batch()`**（state 冇 save、index 冇重建、git 冇 push），但 wrapper 唔理 exit code 照印「✅ 同步完成」→ `chapters-data.json` 停喺 num 2012。修復：新增 `read_chapter_text()`（utf-8 → gb18030 → gbk → big5 → replace fallback）+ 逐章 try/except + 失敗章節如實報數 + 一章都冇成功就 `sys.exit(1)` + wrapper 用 `PIPESTATUS` 睇真實 exit code。實跑 V7 sync → **6/6 章成功（CH2015-CH2020）**、index 2012 條 max num 2020、線上 `chapter-2020.html` HTTP 200。③ `scripts/health_report.sh` 新增「⚙️ GitHub Actions — 近 24h 失敗 run」檢查（`actions/runs?status=failure`）→ 實測正確揪出 `#444 每日自動更新數據`，`LOOP_DAILY` 加 `Actions` 維度（之前淨係查本地 cron，所以 4 次 CI 紅咗都冇人知）。<!-- project: github.com/jyonline0604/website -->
- **教訓（結構性）**：① CI 上游步驟失敗**唔可以**令下游「索引／SEO 提交」被 skip —— 同 chat-worker 10-28 同一類 bug，今次喺 update-data 重演，house pattern = `continue-on-error: true` + `if: always()` + 最後「結果匯報」步驟決定紅綠。② 外部源要逐源／逐項隔離，而且**空結果本身都要防**（唔可以將既有資料覆寫成空）。③ wrapper **唔可以唔睇 exit code 就印「✅ 完成」** —— 呢個係今次漏章完全冇人發現嘅直接原因。④ 每日健康報告要涵蓋 GitHub Actions，唔可以淨係查本地 cron。<!-- project: github.com/jyonline0604/website -->

- **2026-12-06 13:10 中午簡報 12:55 零交付 → 已用結構性備援送達（13:17:55）**：`66957fcc` 12:55 輪 receipt `st=ok / del=not-started`（12:55:00→13:03:32），Telegram transcript 內**該 run 完全冇 assistant 最終訊息**（只有 12:55:09 嗰條 user 觸發訊息）→ announce 冇嘢可派 → **零交付**。手動 `openclaw cron run 66957fcc` 補跑（13:10:26→13:13:50）反而 `err=⚠️ Exec failed` → 只有失敗通知出站（13:13:52「Automation 中午簡報 12:55 failed」）。**最終交付手段（結構性）**：新增 `scripts/midday_briefing_fallback.sh`（**唔經模型**：`generate-briefing-full-v5.py` digest + 網站 HTTP + 磁碟／記憶體／uptime + cron 一覽 + Dropbox V5/V6/V7 state + 三倉 git + `[LOOP_STATUS: OK]`），用一次性 cron job（`--command` payload + `--announce --channel telegram --to 5344443732`）派送 → **Telegram 13:17:55 出站、delivery queue completed+ack**。
- **教訓**：① **`st=ok` + `del=not-started` + transcript 冇 assistant 最終訊息 = 零交付**（模型跑完 tool calls 但冇出 final text）→ 巡檢要同時睇 transcript 有冇 assistant 出站，唔可以只睇 receipt。② **agentTurn 簡報係單點故障**：模型／tool／timeout 任一環出事就零交付 → 必須有一條**唔經模型**嘅結構性備援路徑（command payload 直接出報告）做後備。③ 手動補跑 `openclaw cron run` **唔保證救得返**（今次補跑自己都撞 Exec failed）→ 唔好只靠補跑。④ 零交付嘅備援派送要用 `cron add --at <soon> --command ... --announce --channel telegram --to <chatId>`（command payload 唔經模型、唔會 tool fail），唔好靠 `conversations_send`（該工具歷史上有 outputSchema bug + 唔實際出站）。

- **2026-12-06 13:25 簡報零交付 → 自動化補送機制落地（watchdog）**：新增 `scripts/briefing_delivery_watchdog.sh` + cron job **`Briefing Delivery Watchdog`（`383d2f1f`，每 30 分鐘 `:13`/`:43`，command payload + `--announce --channel telegram --to 5344443732`）** → 偵測 08:15／12:55／17:55 三個簡報 job 嘅 receipt **finished 但 `delivery_attempt_state` != `started`/`completed`（= 零交付）** → 即刻用 `scripts/midday_briefing_fallback.sh`（**完全唔經模型**：天氣／交通 digest + 網站 HTTP + 磁碟／記憶體／uptime + cron 一覽 + Dropbox V5/V6/V7 state + 三倉 git + `[LOOP_STATUS: OK]`）補送完整報告去 Telegram；**全部正常時靜靜 exit 0**（announce 唔會騷擾用戶）。去重靠 `state/briefing_watchdog_state.json`（key = jobId@started_ms），同一個 run 唔會重複送。**結果：簡報零交付唔再需要人手介入**（今日中午簡報零交付 → 13:17:55 手動補送已示範；往後由 watchdog 自動處理）。<!-- project: github.com/jyonline0604/website -->
- **教訓（house pattern 延伸）**：零交付唔應該靠人手發現 —— **用結構（watchdog + 唔經模型嘅備援）代替巡檢時嘅反應速度**；巡檢仍然要核實 Telegram 出站（收唔到就報），但唔使再自己手動補跑。<!-- project: github.com/jyonline0604/website -->

- **2026-12-06 18:15 修簡報 raw JSON 輸出 + 中午簡報零交付**：用戶 18:02 收到兩條訊息內容係 `openclaw cron list --json` 嘅 **39KB / 771 行 raw JSON 原文**（#23716／#23717）—— 17:55 傍晚簡報 job 跑完指令後冇解析就直接貼咗入報告。同一時段中午簡報 13:13 報 `⚠️ Exec failed`（dur=204.7s、delivery=not-started）；而 12:55 嗰輪更隱蔽：`status=ok` 但 `delivery=not-started`（dur=512.3s）→ **model 冇出 final text**，runtime 當 silent 靜靜 suppress（用戶當時完全收唔到中午簡報）。**根因**：簡報 prompt 從來冇禁止「貼 raw 輸出」，而 `cron list --json` 有 39KB（9 個 job 各帶完整 payload，同 job 重複）→ 一貼就爆；而且冇任何「已解析好」嘅資料來源，模型自然會貼 raw；中午 prompt 用嵌套引號 `python3 -c '...'` 收集資料 → exec 撞格式/超時 → 零 final text；結構性備援 `midday_briefing_fallback.sh` 都用表格模式 cut 150 字 → 同樣不可讀。**修復**：新增 `scripts/briefing_collect.sh`（內建解析 cron/Dropbox/git/章節/系統，輸出 **1661 bytes 全部可讀**）；三個簡報 job（`27d54b55`／`66957fcc`／`f8b447b6`）message 改用 collector + 加明文「禁止貼 raw」禁令；`toolsAllow` 移除 `apply_patch`（#17 結構性待辦）；`cron-guardian.sh` 模板同步並用程式驗證 template == live job 完全一致；fallback 嘅 cron 段落改用 collector。**實測**：`cron edit` 後逐項 diff 顯示 model/fallbacks/timeout/schedule/delivery/sessionTarget/agentId/enabled 全部 SAME（只有 message + toolsAllow 變，冇意外重置）；手動 `openclaw cron run 66957fcc` → **dur=51.244s（vs 512s）、status=ok、delivery=started**，Telegram 18:17:41 出站乾淨可讀、零 JSON。<!-- project: github.com/jyonline0604/website -->
- **教訓**：① **資料收集要「先喺 script 層解析好」** —— 唔好叫模型自己消化 39KB raw JSON 再整理，佢會直接貼落報告。② **prompt 禁令有用但遠不及「根本冇機會犯錯嘅結構」**，兩者都要做。③ **「status=ok」唔等於「已交付」**（12:55 嗰輪 status=ok 但 delivery=not-started）—— 核對簡報必須睇 `delivery_attempt_state` + Telegram transcript 出站。④ 改 live cron job 必須同步改 guardian 模板並驗證兩者一致，否則下次重建還原舊 prompt。<!-- project: github.com/jyonline0604/website -->

- **2026-12-06 22:15 修 watchdog 自身 bug（一度向大肥喵派送 5 條 traceback 噪音）**：`scripts/briefing_delivery_watchdog.sh` 第一版嘅去重邏輯寫錯 —— `jid_now` 只喺「有零交付」嗰個分支先賦值，但 `state[jid_now + ...]` 喺**所有**情況都執行 → 冇零交付時 NameError → **traceback 被 announce 當成報告派送去 Telegram**（19:43／20:13／20:43／21:13／21:43 五輪，delivery queue 都有 completed+ack）。**修法**：每個零交付 run 都自帶 `jid`／`s_ms`（唔靠外層變數）、python `2>/dev/null` 靜音、state 只喺真有 fresh 項目時寫入。**第二個隱患**：時效判斷原本用「6 小時內」（`age_h > 6`）→ **08:15 嗰輪超過 6 小時後就永遠偵測唔到零交付** → 改為比較**本地日期**（`started.date() != now.date()`）。**實測三情境**：全部正常 → 0 行輸出；模擬零交付 → 正確偵測並輸出補送提示；同一 run 重跑 → 0 行（去重正常）。另加 `WD_STATE_DB` 環境變數方便用 test DB 驗證。
- **教訓**：① **command payload 嘅 announce 會把 script 嘅 stdout/stderr 當成報告派送** → 診斷 script 一定要 `2>/dev/null` + 唔好靠「正常情況冇輸出」保證靜默（Python 例外一定要用 try/except 包住所有可能路徑，唔好假設變數已賦值）。② **去重 state 檔只應喺真有新項目時寫入**，否則會污染狀態。③ **時效判斷唔好用固定小時數**（`age_h > 6` 令早上時段永遠漏檢）→ 用「本地日期 == 今日」或 job 排程語意。④ 派送類 script 上線前必須做**三情境實測**（正常靜默 / 應該觸發 / 重複不重複），唔可以只測「有冇輸出」。

## 2026-12-07 主機 poweroff（唔係 reboot）+ watchdog 補捉「時段錯過」
- **事件**：2026-12-07 08:34:02 `systemd-logind` 收到 poweroff 指令 → 全機關機 → 09:22:46 先重新開機（**停機約 48 分鐘**，閘道 PID 1589 → 1588，NRestarts=0，唔係崩潰）。12-06 07:34 亦係同一條 logind 路徑。**08:15 早上簡報 08:16 已成功送達**（Telegram transcript 出站確認），今日唔係零交付。<!-- project: github.com/jyonline0604/website -->
- **歸因修正（覆蓋 12-06 舊判斷）**：12-06 寫過「主機重開機 = systemd unattended-upgrade 自動重啟」→ **錯**。實測排除：`Unattended-Upgrade::Automatic-Reboot` 仍係註釋（=false）、無 `/var/run/reboot-required`、systemd timers / user crontab / `/etc/cron.d` 全部無 poweroff/reboot 排程。真正路徑係 `systemd-logind` 收到 poweroff 指令（`The system will power off now!`）+ GUI session 登出；journal 見到 `unattended-upgrades` 只係因為嗰個 unit（Description=`Unattended Upgrades Shutdown`）會延遲關機去跑升級，唔係發起者。**無 root 權限，讀唔到 root crontab，initiator 未能完全歸因 → 已請大肥喵幫手查 BIOS/電源管理/智能插座/人手關機。**<!-- project: github.com/jyonline0604/website -->
- **修復（watchdog 補捉時段錯過）**：`scripts/briefing_delivery_watchdog.sh` 原本只捉「有 receipt 但零交付」；主機關機嗰種情況今日**完全冇 receipt row** → 舊版靜靜 skip → 簡報無聲消失。現版同時支援三種失敗態：零交付（`del=not-started`）、**時段錯過**（時段過咗 `GRACE_MIN=12` 分鐘仍然完全冇 receipt row → key `jid@miss-YYYY-MM-DD`）、卡住未 finish（`STUCK_MIN=90` → key `jid@stuck-s_ms`）。<!-- project: github.com/jyonline0604/website -->
- **實測**：四情境全過 —— A 正常（真 DB 副本）0 出行／B 刪走今日 08:15 receipt → 正確偵測 `早上簡報 08:15@08:15(missed/no-run)`／C 重跑 → 0 出行（去重）／D 真 DB 現況 → 0 出行；`bash -n` 通過。<!-- project: github.com/jyonline0604/website -->
- **已派送**：一次性 job `d3348a3a`（`主機 08:34 關機異常通知`，10:45 HKT，announce → telegram:5344443732）向大肥喵報告異常 + 澄清昨日歸因 + 問會唔會係人手/合蓋關機。<!-- project: github.com/jyonline0604/website -->
- **同步**：SKILL v2.9.215 → **v2.9.216**（201421 bytes，四處 md5 唯一數 = 1）；`docs/heartbeat-checklist.md` 已加「poweroff ≠ reboot」+「歸因唔可以靠 keyword」+「時段錯過」三條規則並 `sync_heartbeat_scratch.sh` 同步入 job `9dc7d6c3` scratch（12197 bytes，驗證一致）。<!-- project: github.com/jyonline0604/website -->

## 2026-12-07 11:00 OpenClaw 版本檢查 cron（75d65637）+ exec「still running」假訊號教訓
- **結果**：`scripts/check-openclaw-version.sh` 執行成功（exit 0，11:01:36）→ 當前 `2026.12.3 (c690870)` → npm 最新 `2026.12.4` → **有新版本**；Telegram 通知經 `openclaw message send` CLI **成功發出**；`openclaw-version.json` 已刷新（11:02:09，`update_available: true`，history 加一行）。<!-- project: github.com/jyonline0604/website -->
- **問題（自造）**：exec 介面回報 `Command still running ... times out in 29m50s`，但實際指令已經完成 —— 呢句係**介面帶唔到輸出嘅假象**。我信咗呢句，先後 kill 咗兩個 session 又重跑 4 次，浪費時間仲令用戶收到**重複 Telegram 通知**（我手動 `openclaw message send` 測試嗰次亦真係送咗出去）。
- **正確做法**：exec 之後用 `await catalog.search("process poll")` 攞 callable 再 `poll`（`action:"poll"` + `sessionId`）→ 一次就攞到 `exitCode:0` + 完整 stdout（`=== OpenClaw 版本檢查 === ... 已發送 Telegram 通知（openclaw CLI）`）。只有 poll 顯示真係仲 running 先 kill 同重跑。
- **已修正**：skill `openclaw-selfheal-ops` 加咗步驟 33a／33b（exec 假訊號處理 + `openclaw message send` 需 20 秒以上唔好當卡死）；已 cp 去 Second-brain 同 Max-backup 並 push 成功。`memory/2026-12-07.md` 亦已寫低教訓。
- **教訓**：**任何有副作用嘅 script（會發訊息、會 push、會寫 state）跑完唔好因為「介面話仲 running」就重跑** —— 先 poll 收結果，重跑嘅唯一代價係用戶收重複通知。

## 2026-12-07 兩宗事故：heartbeat 自造 timeout + 版本檢查雙重派送
- **heartbeat-main 連續 5 輪 600 秒 timeout（09:27／09:37／09:48／10:03／10:33）** → `consecutiveErrors=5`。根因係心跳回合做咗深度調查（journald / root cause / 改 script / 四情境實測），撞硬上限。**重申 2026-11-14 教訓：心跳只做「ops-snapshot + 一次核驗 + 結論」；查 journald、改 script、做實測一律留普通 turn。** 下一輪成功即自然清零。<!-- project: github.com/jyonline0604/website -->
- **版本檢查 `75d65637` 雙重派送**：script 自己 `openclaw message send` + cron `announce` → 有新版本必雙發；今日 11:00 輪又撞 600s timeout（模型寫 `tools.exec(...)` ReferenceError）→ 重試再發 → 用戶收咗 5 條噪音。**待修**：script 加每日去重 state ＋ job message 禁止 session-start-report。<!-- project: github.com/jyonline0604/website -->
- **版本檢查噪音修復（2026-12-07 12:55）**：`scripts/check-openclaw-version.sh` 加每日去重（state 檔 `.openclaw-version-notify-state.json`，key=`<version>@<日期>`，派送成功後先寫；`VERSION_NOTIFY_DRYRUN=1` 測試用）。今日用戶收咗 5 條重複版本通知（script 自派 + cron announce + 重試 + session-start-report 漏入），根因係雙重派送路徑無去重。**未修（留普通 turn）**：job message 仍會把 session-start-report 帶入 announce → 需 `cron edit` 帶齊全部欄位逐項 diff。<!-- project: github.com/jyonline0604/website -->
- **一次性通知 payload 檔必須放 /tmp（2026-12-07 13:02 事故）**：派送 job 引用 workspace 內嘅臨時檔，但該檔喺派送前被清理 → job 失敗並派兩條錯誤噪音去 Telegram。修法：payload 檔放 `/tmp/oc-notice/`；**清理 payload 檔必須等 receipt 顯示 finished + delivered 之后**。<!-- project: github.com/jyonline0604/website -->
- **一次性通知 payload 檔必須放 /tmp（2026-12-07 13:02 事故）**：派送 job 引用 workspace 內嘅臨時檔，但該檔喺派送前被清理 → job 失敗並派兩條錯誤噪音去 Telegram。修法：payload 檔放 `/tmp/oc-notice/`；**清理 payload 檔必須等 receipt 顯示 finished + delivered 之后**。<!-- project: github.com/jyonline0604/website -->
- **08:15 簡報零交付（新型失敗：`Repetitive output stopped`）**：12-08 08:15 早上簡報模型輸出被判重複而中途攔截 → `st=error / del=not-started` → **watchdog 09:08 補送成功並於 09:09:27 出站確認**。同時發現 **watchdog 手動跑會誤寫去重 state key** → 令真正排程輪以為已補送而靜默（已修：診斷後清 key）。<!-- project: github.com/jyonline0604/website -->
- **第三次朝早主機重開機（12-08 09:01:26）**，連同 12-06 07:34、12-07 08:34；後果係 watchdog 08:43 輪錯過 → 補送延後 26 分鐘。<!-- project: github.com/jyonline0604/website -->
- **fallback 標題修正（12-08 09:14）**：`midday_briefing_fallback.sh` 標題改用 `${BRIEF_LABEL:-中午簡報}`，watchdog 由 job 名推導時段名 → 補送唔再錯標「中午簡報」。SKILL v2.9.218，四處一致。<!-- project: github.com/jyonline0604/website -->
- **零交付第二型態（2026-12-09 08:15）**：早上簡報 receipt `st=ok / del=not-started`、`error_text=None` —— 模型最終回覆被 runtime 判為 silent 而 suppress 咗 announce（cron errs 顯示 0，只有 receipt 睇得出）。watchdog 08:35 補送已送達（標題正確顯示「早上簡報」）。**教訓：`st=ok` + `err=None` 都唔等於已交付，一律以 `delivery_attempt_state` 為準。**<!-- project: github.com/jyonline0604/website -->

- **2026-12-09 18:04 審計 V7 完整性 + 修「假失敗」exit code**：用戶要求核實 V7 有冇完成所有上傳。**審計結論：V7 冇漏章 ✅** —— 直接掃 Dropbox V7 得 282 個檔案（CH1741-CH2030，282 個唯一 ch_num，內部 gap 只有 1999→2008）；三方比對（Dropbox / 本地 HTML / chapters-data.json / synced_to_site）**282/282 全部已上網、全部已入 index、synced_to_site 涵蓋 282/282，零缺失**；網站 HTML 總數 2022（CH1-2030），CH1-CH1740 屬 V5/V6/早期，**冇 > CH2030 殘留**。**CH2000-2007 唔係漏傳，而係 Dropbox 源頭本身冇呢 8 個檔**（檔名由「第一千九百九十九章 金色之門」直接跳去「第二千零八章 永恆之門」）→ 源頭缺檔，唔係同步 bug；CH2013/2014 已上網（HTML/index/synced 齊），只係 `processed` state 冇記錄（12-06 批次中途 crash 前已生成 HTML 但 state 冇 save → 造成 processed 編號 gap 2012→2015，**內容無損失**）。**同時修好我自己 12-06 引入嘅「假失敗」bug**：`__main__` 原本 `if _n == 0: sys.exit(1)`，但 `process_batch()` 嘅 `return 0` 同時代表「已全部處理」「已達每日上限」「批次 0 章成功」三種語義 → 前兩者係成功卻被當失敗 → **V7 做晒所有章節後每輪都報「❌ 同步失敗（exit=1）」→ 簡報／health report 每日誤報 Dropbox ⚠️**（12-09 11:30 實例）。改用 tuple 狀態碼 `return 0, "all_done"` / `return 0, "daily_limit"` / `return success_count, "batch"`，只有真失敗先 exit 1。**實測**：修完實跑 → 「✅ 所有章節都已處理！／ℹ️ 冇新章節需要上傳（正常狀態）」+ wrapper **exit 0** + 「✅ Dropbox Volume 7 同步完成」（修正前 exit=1 + 「❌ 同步失敗」）。<!-- project: github.com/jyonline0604/website -->
- **教訓**：① **exit code 唔可以有多過一個 `return 0` 語義** —— 我 12-06 為咗修「crash 當成功」而加嘅判斷，反而製造咗新嘅假失敗；正確做法係用 tuple 帶明確 reason。② **審計要由 authoritative source 開始**（直接掃 Dropbox），唔可以只睇 state —— state 嘅 gap 可能係 crash 前嘅歷史遺留，內容其實已在網站上（今次 CH2013/2014 就係咁）。③ **「源頭冇檔」同「同步漏章」處理方式完全唔同**，前者要問用戶／作者補源檔，後者要重跑同步。④ 健康報告報 ⚠️ 時要分辨「真故障」同「口徑 bug」。<!-- project: github.com/jyonline0604/website -->

- **2026-12-09 18:16 修正 #21 嘅錯誤結論 + 補傳 CH2000-2007**：我 18:04 審計 V7 後報告「CH2000-2007 係 Dropbox 源頭冇」，**大肥喵直接俾咗 folder 截圖證實確實存在 → 我錯咗**。深挖搵到三個疊加嘅靜靜 bug：① **正則字元集漏咗「兩」**（`第([零一二三四五六七八九十百千萬d]+)章` 唔接受「兩」→ CH2000-2007 檔名係「第兩千章」「第兩千零一章」→ 8 個檔全部 match 唔到 → `continue` 靜靜跳過 → **永遠唔會上傳**）；② **`CN_NUM_MAP` 漏咗「兩」**（`cn_to_arabic('兩千')` → 1000 而唔係 2000）；③ **UTF-8 BOM**（CH2000 嘅 txt 有 BOM → 第一行變 `'\ufeff第兩千章 永恆回眸'` → 標題正則 match 唔到 → **標題變 None** → 頁面變「第2000章 · None」）。**修復**：V2/V3/V5/V6/V7 五個 sync script 一併修（正則 +「兩」×3 處／`CN_NUM_MAP` 加 `'兩': 2`／讀檔用 `utf-8-sig` 或 `.lstrip('\ufeff')`），V7 加 `title_from_filename()` fallback + batch loop 接上。**補傳**：CH2000-2007 八章全部下載生成、驗證通過、標題正確（永恆回眸／永恆之上／群星悟道／暗流湧動／風雨欲來／裂縫修補／歸來／序幕），prev/next 連結正確，`chapters-data.json` 2022 → **2030 條、零空標題**（用 `git show HEAD:assets/chapters-data.json` 還原舊標題再增量加入 —— 我第一次自己掃 HTML 重建，令 79 個舊章標題變空，靠 git 還原先避開）。**重掃驗證**：V7 → 290 章 CH1741-2030 **gap = 無**；V5/V6 → 270/280 章 gap 無。<!-- project: github.com/jyonline0604/website -->
- **教訓**：① **中文數字有異體字**（「二千」／「兩千」）—— 任何解析中文數字嘅正則／映射表都要覆蓋異體字（兩、廿、卅），唔可以只諗「標準」寫法。② **`continue` 靜靜跳過係最陰險嘅失敗模式** —— parse 失敗嘅檔案被跳過、log 唔報錯、狀態表淨係顯示「數量少咗」；**掃描時一定要統計「parse 失敗」數量並主動 alarm**（今次 scan 若印「parse 失敗 8 個」就一早見到）。③ **審計結論要接受用戶反證** —— authoritative source 係原始檔案列表，唔係我嘅推斷；用戶一張截圖就推翻咗我「源頭冇」嘅判斷。④ **自己重建 index 有風險** —— 唔好掃 HTML 抽標題覆蓋，應由 git 還原 + 增量加。<!-- project: github.com/jyonline0604/website -->
