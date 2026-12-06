#!/usr/bin/env bash
# 2026-12-06 新增：簡報交付 watchdog
# 用途：偵測 08:15 / 12:55 / 17:55 三個簡報 job 出現「零交付」
#       （receipt finished 但 delivery_attempt_state != started/completed），
#       即刻用結構性備援（唔經模型）補送一份完整報告去 Telegram。
# 用法：bash scripts/briefing_delivery_watchdog.sh
# 行為：全部正常 → 冇任何輸出（announce 會靜靜 suppress，唔會騷擾用戶）。
#
# 2026-12-06 22:10 修正：原本版式喺「冇零交付」時會 NameError（jid_now 未定義），
#   令 Python traceback 被 announce 派送去 Telegram（19:43／20:13／20:43／21:13／21:43 五輪）。
#   現在：每個零交付 run 都自帶 jid/s_ms（唔靠外層變數），並且 python 嘅 stderr 完全靜音。
set -u
WS=/home/openclaw/.openclaw/workspace
cd "$WS"
DB="${WD_STATE_DB:-/home/openclaw/.openclaw/state/openclaw.sqlite}"

NEED=$(python3 - "$DB" <<'PYEOF' 2>/dev/null
import sqlite3, sys, datetime, json, os
db = sys.argv[1]
HK = datetime.timezone(datetime.timedelta(hours=8))
jobs = {
    '27d54b55-3523-4475-8ad5-b07445cc4378': '早上簡報 08:15',
    '66957fcc-9c64-492a-a931-51efd3c8dbd2': '中午簡報 12:55',
    'f8b447b6-32c2-4dfd-9335-4d404b2e6837': '傍晚簡報 17:55',
}
con = sqlite3.connect('file:' + db + '?mode=ro', uri=True)
now = datetime.datetime.now(HK)
need = []
for jid, name in jobs.items():
    row = list(con.execute(
        'SELECT status, delivery_attempt_state, started_at_ms, finished_at_ms'
        ' FROM cron_run_receipts WHERE job_id LIKE ? ORDER BY started_at_ms DESC LIMIT 1',
        (jid + '%',)))
    if not row:
        continue
    st, delst, s_ms, f_ms = row[0]
    if f_ms is None:
        continue  # 仲喺度跑，未定結論
    started = datetime.datetime.fromtimestamp(s_ms / 1000, HK)
    # 2026-12-06 22:15 修正：原本用「6 小時內」做時效判斷，令 08:15 嗰輪（超過 6 小時後）
    # 永遠偵測唔到零交付。改為比較**本地日期**：只要係今日嘅 run 就納入檢查。
    if started.date() != now.date():
        continue  # 唔係今日嘅 run
    if delst in ('started', 'completed'):
        continue  # 已交付
    need.append((jid, name, started.strftime('%H:%M'), st, delst, s_ms))

state_path = os.path.join(os.path.dirname(db), 'briefing_watchdog_state.json')
state = {}
try:
    state = json.load(open(state_path))
except Exception:
    state = {}
fresh = []
for jid, name, hhmm, st, delst, s_ms in need:
    key = jid + '@' + str(s_ms)
    if state.get(key):
        continue  # 呢個 run 已經補送過
    fresh.append((jid, name, hhmm, st, delst, key))
    state[key] = datetime.datetime.now(HK).isoformat()
if fresh:
    try:
        os.makedirs(os.path.dirname(state_path), exist_ok=True)
        json.dump(state, open(state_path, 'w'))
    except Exception:
        pass
print('|'.join('%s@%s(%s/%s)' % (n[1], n[2], n[3], n[4]) for n in fresh))
PYEOF
)

if [ -z "$NEED" ]; then
  exit 0
fi

echo "⚠️ **簡報零交付偵測 → 自動補送**（$NEED）"
echo
bash "$WS/scripts/midday_briefing_fallback.sh"
