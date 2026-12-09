#!/bin/bash
# briefing_collect.sh — 簡報 job 專用資料收集器（2026-12-06）
#
# 為咗解掉「傍晚簡報直接貼 raw `openclaw cron list --json` 落 Telegram」呢個 bug：
#   2026-12-06 17:55 嗰輪，agent 跑完 openclaw cron list --json 之後冇解析，
#   就將 39KB / 771 行 raw JSON 原文貼咗入報告（用戶見到一屏 JSON）。
#
# 設計原則：**只輸出已經解析好嘅可讀文字**，唔會有任何 raw JSON 漏出。
#   - cron 狀態 → 一行一 job 嘅摘要（名／時間／errs／last status）
#   - 其餘 → 短句
# 輸出上限：正常情況 < 3KB。
#
# 用法: bash scripts/briefing_collect.sh
set -uo pipefail
WS=/home/openclaw/.openclaw/workspace
cd "$WS" || exit 1

printf '%s\n' "=== 網站 ==="
printf '  kofhk.com HTTP %s\n' "$(curl -s -o /dev/null -w '%{http_code}' -m 15 https://kofhk.com 2>/dev/null || echo 000)"

printf '%s\n' "=== 系統 ==="
df -h / 2>/dev/null | awk 'NR==2 {printf "  磁碟 %s 用（%s 可用）\n", $5, $4}'
free -m 2>/dev/null | awk '/^Mem:/ {printf "  記憶體可用 %sM / %sM\n", $7, $2}'
uptime 2>/dev/null | sed 's/^/  /'

printf '%s\n' "=== Cron（OpenClaw，解析後摘要）==="
openclaw cron list --json 2>/dev/null | python3 -c '
import json, sys, datetime
try:
    d = json.load(sys.stdin)
except Exception:
    print("  （讀取 cron list 失敗）")
    sys.exit(0)
jobs = d if isinstance(d, list) else (d.get("jobs") or d.get("automations") or [])
seen = {}
for j in jobs:
    seen[j.get("id")] = j          # 去重：同一 id 可能出現多次
rows = []
for j in seen.values():
    st = j.get("state") or {}
    sched = (j.get("schedule") or {}).get("expr") or "-"
    name = (j.get("name") or j.get("displayName") or "?")[:26]
    ce = st.get("consecutiveErrors") or 0
    mark = "⚠️" if ce else ""
    rows.append((sched, name, ce, mark, st.get("lastRunStatus") or "-"))
for sched, name, ce, mark, last in sorted(rows):
    print("  %-16s %-26s errs=%s last=%s %s" % (sched, name, ce, last, mark))
print("  總數 %d | errs 合計 %d" % (len(seen), sum(( (j.get("state") or {}).get("consecutiveErrors") or 0) for j in seen.values() )))
'

printf '%s\n' "=== System cron（非註釋行數）==="
printf '  %s 行\n' "$(crontab -l 2>/dev/null | grep -vc '^#' || echo 0)"

printf '%s\n' "=== Dropbox（V5/V6/V8 進行中；V4 已退役、V7 已完成唔准執行）==="
for v in 5 6 8; do
  f="$WS/.dropbox-sync/volume${v}_state.json"
  if [ -f "$f" ]; then
    python3 -c "
import json,sys
try:
    d=json.load(open('$f'))
    lb=d.get('last_batch') or {}
    print('  Volume $v — 最後批次 CH%s-CH%s（%s）' % (lb.get('ch_start','?'), lb.get('ch_end','?'), (lb.get('time') or '?')[:19]))
except Exception:
    print('  Volume $v — state 讀取失敗')
"
  else
    printf '  Volume %s — state 檔缺失\n' "$v"
  fi
done

printf '%s\n' "=== 同步日誌尾 ==="
for v in 5 6 8; do
  printf '  V%s: %s\n' "$v" "$(tail -1 "$WS/logs/dropbox-volume${v}-sync.log" 2>/dev/null | tr -d '\n' | cut -c1-110 || echo '（無日誌）')"
done

printf '%s\n' "=== Git（三倉）==="
for r in "$WS" /home/openclaw/Second-brain /home/openclaw/Max-backup; do
  [ -d "$r" ] || continue
  printf '  %-12s 未推送 %s ｜ 髒檔 %s\n' "$(basename "$r")" \
    "$(git -C "$r" rev-list --count @{u}..HEAD 2>/dev/null || echo '?')" \
    "$(git -C "$r" status --porcelain 2>/dev/null | wc -l)"
done

printf '%s\n' "=== 章節數（線上 vs 本地）==="
python3 -c "
import json, urllib.request, os, re, glob
try:
    req = urllib.request.Request('https://kofhk.com/assets/chapters-data.json?v=%d' % int(__import__('time').time()), headers={'User-Agent':'Mozilla/5.0'})
    with urllib.request.urlopen(req, timeout=20) as r:
        on = len(json.loads(r.read().decode()))
except Exception:
    on = '?'
try:
    loc = len(json.load(open(os.path.join('$WS','assets/chapters-data.json'))))
except Exception:
    loc = '?'
print('  線上 %s ／ 本地 %s' % (on, loc))
"
echo "=== 完 ==="
