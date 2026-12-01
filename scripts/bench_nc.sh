#!/usr/bin/env bash
# Reproducible strict N-core mload benchmark harness for omega-million.
# Usage: bench_nc.sh <server_bin> <workers> <users> <nload> <ramp> <hold> <out_json>
# Example (strict 2-core 1M official 5m hold):
#   bash scripts/bench_nc.sh ./bin/omega-million 2 1000000 8 90s 5m receipts/bench_r5_2c_1m_5m.json
set -euo pipefail

BIN="${1:?usage: bench_nc.sh <server_bin> <workers> <users> <nload> <ramp> <hold> <out_json>}"
WORKERS="${2:?}"
USERS="${3:?}"
NLOAD="${4:?}"
RAMP="${5:?}"
HOLD="${6:?}"
OUT="${7:?}"
BNAME="$(basename "$BIN")"
COMM="${BNAME:0:15}"

if [ "$((USERS % NLOAD))" -ne 0 ]; then
  echo "ERROR: USERS ($USERS) must be divisible by NLOAD ($NLOAD)" >&2
  exit 1
fi

parse_dur_s() {
  python3 - "$1" <<'PY'
import re, sys
s = sys.argv[1].strip()
total = 0.0
pos = 0
for m in re.finditer(r'(\d+(?:\.\d+)?)(ms|s|m|h)', s):
    if m.start() != pos:
        sys.exit(f"bad duration: {s}")
    v = float(m.group(1))
    u = m.group(2)
    total += v * {'ms': 1e-3, 's': 1.0, 'm': 60.0, 'h': 3600.0}[u]
    pos = m.end()
if pos != len(s) or total <= 0:
    sys.exit(f"bad duration: {s}")
print(f"{total:.3f}")
PY
}

RAMP_S="$(parse_dur_s "$RAMP")"
HOLD_S="$(parse_dur_s "$HOLD")"

cleanup_procs() {
  sudo -n pkill -x "$COMM" 2>/dev/null || true
  sudo -n pkill -x omega-million 2>/dev/null || true
  sudo -n pkill -x mload 2>/dev/null || true
  sudo -n rm -f /tmp/ml_part_*.json /tmp/ml_*.log /tmp/bench_srv_nc.log 2>/dev/null || true
}

drop_bench_db() {
  PGPASSWORD=omega_muc_test psql -qX -h 127.0.0.1 -p 5432 -U drakestapleton -d postgres \
    -c "DROP DATABASE IF EXISTS feed_bench WITH (FORCE)" >/dev/null 2>&1 || true
}

cleanup_procs
sleep 0.5

PGPASSWORD=omega_muc_test psql -qX -h 127.0.0.1 -p 5432 -U drakestapleton -d postgres \
  -c "DROP DATABASE IF EXISTS feed_bench WITH (FORCE)" \
  -c "CREATE DATABASE feed_bench TEMPLATE feed_seed"

trap 'cleanup_procs; drop_bench_db' EXIT

# Verify PostgreSQL settings explicitly
PG_SYNC="$(PGPASSWORD=omega_muc_test psql -qXAt -h 127.0.0.1 -p 5432 -U drakestapleton -d feed_bench -c "SHOW synchronous_commit")"
PG_MEMO="$(PGPASSWORD=omega_muc_test psql -qXAt -h 127.0.0.1 -p 5432 -U drakestapleton -d feed_bench -c "SHOW enable_memoize")"
echo "=== PG synchronous_commit=$PG_SYNC enable_memoize=$PG_MEMO ==="

sudo -n prlimit --nofile=2500000:2500000 -- env \
  DATABASE_URL="postgres://drakestapleton:omega_muc_test@127.0.0.1:5432/feed_bench" \
  JWT_SECRET=million-users-challenge HOST=0.0.0.0 PORT=18800 EXTRA_PORT=18801 WORKERS="$WORKERS" \
  "$BIN" >/tmp/bench_srv_nc.log 2>&1 &
sleep 1.0

# Discover master + worker PIDs and verify strict 1-to-1 pinning to CPU 0..(WORKERS-1)
read -r MASTER_PID WORKER_PIDS_CSV < <(python3 - "$COMM" "$WORKERS" <<'PY'
import subprocess, sys
comm, nw = sys.argv[1], int(sys.argv[2])
out = subprocess.check_output(["ps", "-eo", "pid=,ppid=,comm="], text=True)
rows = []
for line in out.splitlines():
    parts = line.split(None, 2)
    if len(parts) == 3 and parts[2].strip() == comm:
        rows.append((int(parts[0]), int(parts[1])))
pids = {p for p, _ in rows}
masters = [p for p, pp in rows if pp not in pids]
if len(masters) != 1:
    sys.exit(f"expected 1 master for {comm}, found {rows}")
mpid = masters[0]
if nw == 1:
    workers = [mpid]
    mpid = 0
else:
    workers = sorted(p for p, pp in rows if pp == mpid)
if len(workers) != nw:
    sys.exit(f"expected {nw} workers for {comm}, found {workers} (all={rows})")
print(mpid, ",".join(map(str, workers)))
PY
)

IFS=',' read -r -a WPIDS <<< "$WORKER_PIDS_CSV"

verify_pinning() {
  local phase="$1"
  python3 - "$phase" "$WORKERS" "$MASTER_PID" "${WPIDS[@]}" <<'PY'
import sys
phase, nw, mpid = sys.argv[1], int(sys.argv[2]), int(sys.argv[3])
wpids = [int(x) for x in sys.argv[4:]]
seen_cpus = []
for p in wpids:
    st = open(f"/proc/{p}/status").read()
    lim = open(f"/proc/{p}/limits").read()
    cpu = [l.split(":", 1)[1].strip() for l in st.splitlines() if l.startswith("Cpus_allowed_list:")][0]
    hwm = [l.split(":", 1)[1].strip() for l in st.splitlines() if l.startswith("VmHWM:")][0]
    nof = [l.split()[3] for l in lim.splitlines() if l.startswith("Max open files")][0]
    seen_cpus.append(cpu)
    print(f"=== [{phase}] WORKER pid={p} Cpus_allowed_list={cpu} MaxOpenFiles={nof} VmHWM={hwm} ===")
expected = [str(i) for i in range(nw)]
if sorted(seen_cpus, key=lambda x: int(x) if x.isdigit() else 9999) != expected:
    sys.exit(f"PINNING MISMATCH [{phase}]: got {seen_cpus}, expected {expected}")
if mpid > 0:
    st = open(f"/proc/{mpid}/status").read()
    hwm = [l.split(":", 1)[1].strip() for l in st.splitlines() if l.startswith("VmHWM:")][0]
    print(f"=== [{phase}] MASTER pid={mpid} VmHWM={hwm} ===")
PY
}

verify_pinning "PRE"

for _ in $(seq 30); do curl -sf http://127.0.0.1:18800/health >/dev/null 2>&1 && curl -sf http://127.0.0.1:18801/health >/dev/null 2>&1 && break; sleep 0.2; done
curl -sf http://127.0.0.1:18800/health >/dev/null
curl -sf http://127.0.0.1:18801/health >/dev/null

IPS="127.0.0.1,127.0.0.2,127.0.0.3,127.0.0.4,127.0.0.5,127.0.0.6,127.0.0.7,127.0.0.8,127.0.0.9,127.0.0.10,127.0.0.11,127.0.0.12,127.0.0.13,127.0.0.14,127.0.0.15,127.0.0.16,127.0.0.17,127.0.0.18,127.0.0.19,127.0.0.20,127.0.0.21,127.0.0.22,127.0.0.23,127.0.0.24,127.0.0.25,127.0.0.26,127.0.0.27,127.0.0.28,127.0.0.29,127.0.0.30,127.0.0.31,127.0.0.32"
MLOAD_CPUS="${MLOAD_CPUS:-4-19}"
PER=$((USERS / NLOAD))
START_MS=$(( $(date +%s%3N) + 3000 ))
PIDS=()
FILES=()
sudo -n rm -f /tmp/ml_part_*.json /tmp/ml_*.log

CLK="$(getconf CLK_TCK)"

read_ticks_csv() {
  local out=""
  for p in "${WPIDS[@]}"; do
    local t
    t="$(awk '{print $14+$15}' "/proc/$p/stat")"
    out="${out:+${out},}${t}"
  done
  echo "$out"
}

for i in $(seq 0 $((NLOAD - 1))); do
  F="/tmp/ml_part_${i}.json"
  FILES+=("$F")
  OFF=$((i * PER))
  sudo -n prlimit --nofile=2500000:2500000 -- taskset -c "$MLOAD_CPUS" \
    /home/drakestapleton/work/omega-million/bin/mload \
    -target "$IPS" -ports "18800,18801" \
    -tokens /home/drakestapleton/work/million-users-challenge/seed/tokens.json \
    -users "$PER" -offset "$OFF" -ramp "$RAMP" -hold "$HOLD" \
    -start "$START_MS" -gzip -think-scale 2.5 -out "$F" >/tmp/ml_${i}.log 2>&1 &
  PIDS+=($!)
done

# Wait until exact START_MS so C0/T0 brackets active mload execution cleanly
python3 - "$START_MS" <<'PY'
import sys, time
target = int(sys.argv[1]) / 1000.0
dt = target - time.time()
if dt > 0:
    time.sleep(dt)
PY

C0="$(read_ticks_csv)"
T0="$(date +%s%N)"
M0=0
if [ "$MASTER_PID" -gt 0 ]; then
  M0="$(awk '{print $14+$15}' "/proc/$MASTER_PID/stat")"
fi

# Sample right at the ramp->hold boundary (RAMP_S) and +15s into hold (steady 100% conns)
python3 - "$START_MS" "$RAMP_S" <<'PY'
import sys, time
target = int(sys.argv[1]) / 1000.0 + float(sys.argv[2])
dt = target - time.time()
if dt > 0:
    time.sleep(dt)
PY

CH0="$(read_ticks_csv)"
TH0="$(date +%s%N)"

for p in "${PIDS[@]}"; do
  wait "$p" || true
done

C1="$(read_ticks_csv)"
T1="$(date +%s%N)"
M1=0
if [ "$MASTER_PID" -gt 0 ]; then
  M1="$(awk '{print $14+$15}' "/proc/$MASTER_PID/stat")"
fi

verify_pinning "POST"

/home/drakestapleton/work/omega-million/bin/mload -merge -out "$OUT" "${FILES[@]}"

python3 - "$OUT" "$CLK" "$C0" "$T0" "$CH0" "$TH0" "$C1" "$T1" "$MASTER_PID" "$M0" "$M1" "${WPIDS[@]}" <<'PY'
import json, re, sys

out_path = sys.argv[1]
clk = float(sys.argv[2])
c0 = [int(x) for x in sys.argv[3].split(",")]
t0 = int(sys.argv[4])
ch0 = [int(x) for x in sys.argv[5].split(",")]
th0 = int(sys.argv[6])
c1 = [int(x) for x in sys.argv[7].split(",")]
t1 = int(sys.argv[8])
mpid = int(sys.argv[9])
m0, m1 = int(sys.argv[10]), int(sys.argv[11])
wpids = [int(x) for x in sys.argv[12:]]
nw = len(wpids)

dt_all = (t1 - t0) / 1e9
dt_hold = (t1 - th0) / 1e9

d = json.load(open(out_path))
if d["pass"]:
    assert d["dials"] == d["users"], f"DIALS MISMATCH: dials={d['dials']} != users={d['users']}"

# Compute per-worker CPU% (overall & hold) and VmHWM
w_all_pcts = []
w_hold_pcts = []
w_hwm_kb = []
for i, p in enumerate(wpids):
    st = open(f"/proc/{p}/status").read()
    cpu = [l.split(":", 1)[1].strip() for l in st.splitlines() if l.startswith("Cpus_allowed_list:")][0]
    hwm_kb = int([l.split()[1] for l in st.splitlines() if l.startswith("VmHWM:")][0])
    all_pct = 100.0 * (c1[i] - c0[i]) / clk / dt_all
    hold_pct = 100.0 * (c1[i] - ch0[i]) / clk / dt_hold
    w_all_pcts.append(all_pct)
    w_hold_pcts.append(hold_pct)
    w_hwm_kb.append(hwm_kb)
    print(f"  WORKER[{i}] pid={p} cpu={cpu} all_cpu={all_pct:.2f}% hold_cpu={hold_pct:.2f}% VmHWM={hwm_kb} kB ({hwm_kb/1024:.2f} MiB) ticks_all={c1[i]-c0[i]} ticks_hold={c1[i]-ch0[i]}")

m_hwm_kb = 0
if mpid > 0:
    st = open(f"/proc/{mpid}/status").read()
    m_hwm_kb = int([l.split()[1] for l in st.splitlines() if l.startswith("VmHWM:")][0])
    m_pct = 100.0 * (m1 - m0) / clk / dt_all
    print(f"  MASTER    pid={mpid} all_cpu={m_pct:.2f}% VmHWM={m_hwm_kb} kB ({m_hwm_kb/1024:.2f} MiB) ticks={m1-m0}")

tot_hwm_kb = sum(w_hwm_kb)
all_avg_pct = sum(w_all_pcts) / nw
hold_avg_pct = sum(w_hold_pcts) / nw

# Parse shard logs for hold peak RPS and timeline at full 100% connections
by_t = {}
for idx in range(len(d.get("sources", []))):
    try:
        with open(f"/tmp/ml_{idx}.log") as f:
            for line in f:
                m = re.search(r"t=\s*(\d+)s users=(\d+) conns=(\d+) req/s=(\d+) fails=(\d+) p95=([\d.]+)ms p99=([\d.]+)ms", line)
                if m:
                    t = int(m.group(1))
                    by_t.setdefault(t, [0, 0, 0, 0, 0.0, 0.0])
                    by_t[t][0] += int(m.group(2))
                    by_t[t][1] += int(m.group(3))
                    by_t[t][2] += int(m.group(4))
                    by_t[t][3] += int(m.group(5))
                    by_t[t][4] = max(by_t[t][4], float(m.group(6)))
                    by_t[t][5] = max(by_t[t][5], float(m.group(7)))
    except FileNotFoundError:
        pass

hold_peak_rps = 0
full_conn_ticks = []
for t in sorted(by_t):
    u, c, r, fl, p95, p99 = by_t[t]
    if u == d["users"]:
        hold_peak_rps = max(hold_peak_rps, r)
    if c == d["users"]:
        full_conn_ticks.append((t, r, fl, p95, p99))

print(f"RESULT workers={nw} users={d['users']} dials={d['dials']} pass={d['pass']} dur={d['duration_s']:.3f}s rps={d['req_per_s']:.2f} hold_peak_rps={hold_peak_rps} reqs={d['reqs']} fails={d['fails']} err_pct={d['err_pct']:.4f}% p50={d['p50_ms']:.2f}ms p95={d['p95_ms']:.2f}ms p99={d['p99_ms']:.2f}ms max={d['max_ms']:.2f}ms conn_p95={d['connect_p95_ms']:.2f}ms conn_p99={d['connect_p99_ms']:.2f}ms")
print(f"CPU_AND_RAM all_avg={all_avg_pct:.2f}%_of_{nw}c hold_avg={hold_avg_pct:.2f}%_of_{nw}c dt_all={dt_all:.3f}s dt_hold={dt_hold:.3f}s workers_VmHWM={tot_hwm_kb/1024:.2f}MiB ({tot_hwm_kb*1024/d['users']:.1f}B/u) total_with_master={(tot_hwm_kb+m_hwm_kb)/1024:.2f}MiB")
if full_conn_ticks:
    rps_vals = [x[1] for x in full_conn_ticks]
    p99_vals = [x[4] for x in full_conn_ticks]
    print(f"FULL_CONNS ticks={len(full_conn_ticks)} t_range={full_conn_ticks[0][0]}s..{full_conn_ticks[-1][0]}s rps_min={min(rps_vals)} rps_avg={sum(rps_vals)/len(rps_vals):.0f} rps_max={max(rps_vals)} max_shard_p99={max(p99_vals):.1f}ms")
for ep in d.get("endpoints", []):
    print(f"  {ep['name']:22s} ok={ep['ok']:9d} fail={ep['fail']:5d} p95={ep['p95_ms']:6.2f}ms p99={ep['p99_ms']:6.2f}ms")
if d.get("errors"):
    print("  errors:", d["errors"])
PY

echo "=== DONE (cleanup via trap) ==="
