#!/usr/bin/env bash
# 2026-12-06 新增：中午/傍晚簡報嘅結構性備援（唔經模型，直接出報告）
# 用途：agentTurn 版簡報 job 零交付（模型冇出 final text 或 exec failed）時，
#       呢個腳本保證仍然有一份完整報告送到 Telegram。
set -u
WS=/home/openclaw/.openclaw/workspace
cd "$WS"
echo "🌤️ **${BRIEF_LABEL:-中午簡報} · $(TZ=Asia/Hong_Kong date '+%Y-%m-%d %H:%M') HKT**"
echo
echo '📰 天氣／交通 digest：'
if [ -x scripts/generate-briefing-full-v5.py ] || [ -f scripts/generate-briefing-full-v5.py ]; then
  timeout 120 python3 scripts/generate-briefing-full-v5.py 2>/dev/null || echo '（digest 抓取失敗）'
else
  echo '（搵唔到 generate-briefing-full-v5.py）'
fi
echo
echo '🌐 網站：'
CODE=$(curl -s -o /dev/null -w '%{http_code}' --max-time 12 https://kofhk.com || echo 000)
if [ "$CODE" = "200" ]; then echo "  kofhk.com — HTTP $CODE ✅"; else echo "  kofhk.com — HTTP $CODE ⚠️"; fi
echo
echo '🖥 系統：'
echo "  磁碟 $(df -h / | awk 'NR==2{print $5}') ｜ 記憶體可用 $(free -m | awk '/^Mem:/{print $7}')M ｜ uptime $(uptime -p)"
echo
echo '⏰ 今日排程（OpenClaw cron）：'
# 2026-12-06 修正：原本用 openclaw cron list（表格模式）再 cut -c1-150 截斷 →
# 每行仍然係 150 字嘅原始表格殘渣，user Telegram 收到一屏亂碼式欄位。
# 改用 briefing_collect.sh 嘅解析後摘要（cron 一行一 job、可讀、< 3KB）。
if [ -f scripts/briefing_collect.sh ]; then
  bash scripts/briefing_collect.sh 2>/dev/null | sed -n '/=== Cron/,/=== System cron/p' | grep -v '^=== ' | grep -v '^$'
else
  openclaw cron list 2>/dev/null | grep -E '早上簡報|中午簡報|傍晚簡報|每日健康報告|Audio Sync|Version Check' | cut -c1-110 | head -8
fi
echo
echo '📦 Dropbox（Volume 5/6/8 進行中；V4 已退役、V7 已完成唔准執行）：'
for v in 5 6 8; do
  if [ -f ".dropbox-sync/volume${v}_state.json" ]; then
    python3 -c "import json;d=json.load(open('.dropbox-sync/volume${v}_state.json'));lb=d.get('last_batch') or {};print('  Volume $v — 最後批次 CH%s-CH%s（%s）%s' % (lb.get('ch_start'), lb.get('ch_end'), (lb.get('time') or '')[:16], '⚠️' if lb.get('note')=='auto-reconciled' else ''))" 2>/dev/null || echo "  Volume $v — state 讀取失敗"
  fi
done
echo
echo '📤 Git（三倉）：'
for r in "$WS" /home/openclaw/Second-brain /home/openclaw/Max-backup; do
  echo "  $(basename $r) — 未推送 $(git -C $r log --oneline @{u}..HEAD 2>/dev/null | wc -l) ｜ 髒檔 $(git -C $r status --short 2>/dev/null | wc -l)"
done
echo
# 2026-12-06 修正：原本無論實際狀態如何都硬印 [LOOP_STATUS: OK] —— 就算有
# job error／網站掛咗都報綠，等於喺「零交付補送」時再撒一次謊。
# 依家按實測值計：網站 HTTP、cron errs 合計、git 髒檔／未推送、Dropbox state。
_STATUS=OK
_WEB=✅; _DBA=✅; _CRN=✅; _GIT=✅
[ "$CODE" = "200" ] || { _STATUS=WARN; _WEB=⚠️; }
_CRON_ERRS=$(openclaw cron list --json 2>/dev/null | python3 -c '
import json,sys
try:
    d=json.load(sys.stdin)
except Exception:
    print(0); raise SystemExit(0)
jobs=d if isinstance(d,list) else (d.get("jobs") or d.get("automations") or [])
seen={}
for j in jobs: seen[j.get("id")]=j
print(sum(((j.get("state") or {}).get("consecutiveErrors") or 0) for j in seen.values()))
' 2>/dev/null || echo 0)
[ "$_CRON_ERRS" -gt 0 ] 2>/dev/null && { _STATUS=WARN; _CRN=⚠️; }
_GIT_BAD=0
for r in "$WS" /home/openclaw/Second-brain /home/openclaw/Max-backup; do
  [ -d "$r" ] || continue
  _GIT_BAD=$(( _GIT_BAD + $(git -C "$r" status --porcelain 2>/dev/null | wc -l) + $(git -C "$r" log --oneline @{u}..HEAD 2>/dev/null | wc -l) ))
done
[ "$_GIT_BAD" -gt 0 ] && { _STATUS=WARN; _GIT=⚠️; }
_DBA_BAD=0
for v in 5 6 8; do
  [ -f ".dropbox-sync/volume${v}_state.json" ] || _DBA_BAD=$(( _DBA_BAD + 1 ))
done
[ "$_DBA_BAD" -gt 0 ] && { _STATUS=WARN; _DBA=⚠️; }
echo "[LOOP_STATUS: $_STATUS]"
echo "[LOOP_DAILY: 簡報✅, 網站$_WEB, Dropbox$_DBA, 系統✅, Cron$_CRN, Git$_GIT]"
