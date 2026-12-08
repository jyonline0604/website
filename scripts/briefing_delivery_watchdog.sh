#!/usr/bin/env bash
# 簡報交付 watchdog：偵測「零交付」同「時段錯過」，自動用結構性備援補送。
# 2026-12-06 新增（零交付偵測）
# 2026-12-06 22:10 修正（每個 run 自帶 jid/s_ms + python stderr 全靜音，避免 traceback 騷擾用戶）
# 2026-12-07 10:40 修正（新增「時段錯過」偵測：主機喺簡報時段關機 → 今日完全冇 receipt row
#   → 舊版會靜靜跳過 → 簡報無聲消失；現時改為自動補送）
set -u
WS=/home/openclaw/.openclaw/workspace
cd "$WS"
DB="${WD_STATE_DB:-/home/openclaw/.openclaw/state/openclaw.sqlite}"

NEED=$(python3 - "$DB" <<'PYEOF' 2>/dev/null
import sqlite3, sys, datetime, json, os
db = sys.argv[1]
HK = datetime.timezone(datetime.timedelta(hours=8))
jobs = [
    ('27d54b55-3523-4475-8ad5-b07445cc4378', '早上簡報 08:15', 8, 15),
    ('66957fcc-9c64-492a-a931-51efd3c8dbd2', '中午簡報 12:55', 12, 55),
    ('f8b447b6-32c2-4dfd-9335-4d404b2e6837', '傍晚簡報 17:55', 17, 55),
]
GRACE_MIN = 12
STUCK_MIN = 90
now = datetime.datetime.now(HK)
today0 = now.replace(hour=0, minute=0, second=0, microsecond=0)
today_ms = int(today0.timestamp() * 1000)
need = []
try:
    con = sqlite3.connect('file:' + db + '?mode=ro', uri=True)
except Exception:
    print('')
    raise SystemExit(0)
for jid, name, hh, mm in jobs:
    slot = today0.replace(hour=hh, minute=mm)
    if now < slot + datetime.timedelta(minutes=GRACE_MIN):
        continue
    rows = list(con.execute(
        'SELECT status, delivery_attempt_state, started_at_ms, finished_at_ms'
        ' FROM cron_run_receipts WHERE job_id LIKE ? AND started_at_ms >= ?'
        ' ORDER BY started_at_ms DESC',
        (jid + '%', today_ms)))
    if not rows:
        need.append((jid, name, '%02d:%02d' % (hh, mm), 'missed', 'no-run',
                     jid + '@miss-' + now.strftime('%Y-%m-%d')))
        continue
    if rows[0][3] is None:
        age_min = (now.timestamp() * 1000 - rows[0][2]) / 60000.0
        if age_min < STUCK_MIN:
            continue
        need.append((jid, name, datetime.datetime.fromtimestamp(rows[0][2] / 1000, HK).strftime('%H:%M'),
                     rows[0][0], 'running-stuck', jid + '@stuck-' + str(rows[0][2])))
        continue
    st, delst, s_ms, f_ms = rows[0]
    if delst in ('started', 'completed'):
        continue
    need.append((jid, name, datetime.datetime.fromtimestamp(s_ms / 1000, HK).strftime('%H:%M'),
                 st, delst, jid + '@' + str(s_ms)))
state_path = os.path.join(os.path.dirname(db), 'briefing_watchdog_state.json')
try:
    state = json.load(open(state_path))
except Exception:
    state = {}
fresh = []
for jid, name, hhmm, st, delst, key in need:
    if state.get(key):
        continue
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

echo "⚠️ **簡報交付失敗偵測 → 自動補送**（$NEED）"
echo
BRIEF_LABEL=$(printf '%s' "$NEED" | cut -d'@' -f1 | cut -d' ' -f1)
export BRIEF_LABEL
bash "$WS/scripts/midday_briefing_fallback.sh"
