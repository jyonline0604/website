#!/usr/bin/env bash
# 2026-12-06 新增：簡報交付 watchdog
# 用途：偵測 08:15 / 12:55 / 17:55 三個簡報 job 出現「零交付」
#       （receipt finished 但 delivery_attempt_state != started/completed），
#       即刻用結構性備援（唔經模型）補送一份完整報告去 Telegram。
# 用法：bash scripts/briefing_delivery_watchdog.sh
# 行為：全部正常 → 冇任何輸出（announce 會靜靜 suppress，唔會騷擾用戶）。
set -u
WS=/home/openclaw/.openclaw/workspace
cd "$WS"
DB=/home/openclaw/.openclaw/state/openclaw.sqlite
AGENT_DB=/home/openclaw/.openclaw/agents/main/agent/openclaw-agent.sqlite

NEED=$(python3 - "$DB" "$AGENT_DB" <<'PYEOF'
import sqlite3, sys, datetime
db, agent_db = sys.argv[1], sys.argv[2]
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
    age_h = (now - started).total_seconds() / 3600.0
    if age_h > 6:
        continue  # 唔係今日呢個時段
    if delst in ('started', 'completed'):
        continue  # 已交付
    need.append((name, started.strftime('%H:%M'), st, delst))
    jid_now, s_ms = jid, s_ms
import json, os
state_path = os.path.join(os.path.dirname(db), 'briefing_watchdog_state.json')
state = {}
try:
    state = json.load(open(state_path))
except Exception:
    state = {}
fresh = []
for name, hhmm, st, delst in need:
    key = jid_now + '@' + str(s_ms)
    if state.get(key):
        continue  # 呢個 run 已經補送過
    fresh.append((name, hhmm, st, delst, key))
state[jid_now + '@' + str(s_ms)] = datetime.datetime.now(HK).isoformat()
try:
    os.makedirs(os.path.dirname(state_path), exist_ok=True)
    json.dump(state, open(state_path, 'w'))
except Exception:
    pass
print('|'.join('%s@%s(%s/%s)' % n[:4] for n in fresh))
PYEOF
)

if [ -z "$NEED" ]; then
  exit 0
fi

echo "⚠️ **簡報零交付偵測 → 自動補送**（$NEED）"
echo
bash "$WS/scripts/midday_briefing_fallback.sh"
