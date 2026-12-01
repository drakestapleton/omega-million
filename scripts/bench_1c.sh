#!/usr/bin/env bash
set -euo pipefail

BIN="${1:?usage: bench_1c.sh <server_bin> <users> <nload> <ramp> <hold> <out_json>}"
USERS="${2:?}"
NLOAD="${3:?}"
RAMP="${4:?}"
HOLD="${5:?}"
OUT="${6:?}"
BNAME="$(basename "$BIN")"
COMM="${BNAME:0:15}"

sudo -n pkill -x "$COMM" 2>/dev/null || true
sudo -n pkill -x omega-million 2>/dev/null || true
sudo -n pkill -x mload 2>/dev/null || true
sleep 0.5

PGPASSWORD=omega_muc_test psql -qX -h 127.0.0.1 -p 5432 -U drakestapleton -d postgres \
  -c "DROP DATABASE IF EXISTS feed_bench WITH (FORCE)" \
  -c "CREATE DATABASE feed_bench TEMPLATE feed_seed"

sudo -n prlimit --nofile=1500000:1500000 -- env \
  DATABASE_URL="postgres://drakestapleton:omega_muc_test@127.0.0.1:5432/feed_bench" \
  JWT_SECRET=million-users-challenge HOST=0.0.0.0 PORT=18800 EXTRA_PORT=18801 WORKERS=1 \
  "$BIN" >/tmp/bench_srv.log 2>&1 &
sleep 0.8

RPID="$(pgrep -n -x "$COMM")"
CPUS="$(awk '/Cpus_allowed_list:/{print $2}' "/proc/$RPID/status")"
NOF="$(awk '/Max open files/{print $4}' "/proc/$RPID/limits")"
echo "=== SERVER BIN=$BNAME PID=$RPID Cpus_allowed_list=$CPUS MaxOpenFiles=$NOF ==="

curl -sf http://127.0.0.1:18800/health >/dev/null
curl -sf http://127.0.0.1:18801/health >/dev/null

IPS="127.0.0.1,127.0.0.2,127.0.0.3,127.0.0.4,127.0.0.5,127.0.0.6,127.0.0.7,127.0.0.8,127.0.0.9,127.0.0.10,127.0.0.11,127.0.0.12,127.0.0.13,127.0.0.14,127.0.0.15,127.0.0.16"
PER=$((USERS / NLOAD))
START_MS=$(( $(date +%s%3N) + 3000 ))
PIDS=()
FILES=()
sudo -n rm -f /tmp/ml_part_*.json

CLK="$(getconf CLK_TCK)"
C0="$(awk '{print $14+$15}' "/proc/$RPID/stat")"
T0="$(date +%s%N)"

for i in $(seq 0 $((NLOAD - 1))); do
  F="/tmp/ml_part_${i}.json"
  FILES+=("$F")
  OFF=$((i * PER))
  sudo -n prlimit --nofile=1500000:1500000 -- taskset -c 4-19 \
    /home/drakestapleton/work/omega-million/bin/mload \
    -target "$IPS" -ports "18800,18801" \
    -tokens /home/drakestapleton/work/million-users-challenge/seed/tokens.json \
    -users "$PER" -offset "$OFF" -ramp "$RAMP" -hold "$HOLD" \
    -start "$START_MS" -gzip -think-scale 2.5 -out "$F" >/tmp/ml_${i}.log 2>&1 &
  PIDS+=($!)
done

for p in "${PIDS[@]}"; do
  wait "$p" || true
done

C1="$(awk '{print $14+$15}' "/proc/$RPID/stat")"
T1="$(date +%s%N)"
VMHWM="$(awk '/VmHWM:/{print $2" "$3}' "/proc/$RPID/status")"
CPUPCT="$(python3 -c "print(round(100.0 * ($C1 - $C0) / $CLK / (($T1 - $T0)/1e9), 2))")"

/home/drakestapleton/work/omega-million/bin/mload -merge -out "$OUT" "${FILES[@]}"
python3 - "$OUT" "$CPUS" "$VMHWM" "$CPUPCT" << 'PY'
import json, sys
d = json.load(open(sys.argv[1]))
print(f"RESULT users={d['users']} pass={d['pass']} rps={d['req_per_s']:.1f} reqs={d['reqs']} fails={d['fails']} err_pct={d['err_pct']:.4f}% p50={d['p50_ms']:.2f}ms p95={d['p95_ms']:.2f}ms p99={d['p99_ms']:.2f}ms max={d['max_ms']:.1f}ms dials={d['dials']} conn_p99={d['connect_p99_ms']:.2f}ms Cpus={sys.argv[2]} CPU%={sys.argv[4]}% VmHWM={sys.argv[3]}")
for ep in d.get("endpoints", []):
    print(f"  {ep['name']:22s} ok={ep['ok']:8d} fail={ep['fail']:5d} p95={ep['p95_ms']:6.2f}ms p99={ep['p99_ms']:6.2f}ms")
if d.get("errors"):
    print("  errors:", d["errors"])
assert d['dials'] == d['users'], f"DIALS MISMATCH: dials={d['dials']} != users={d['users']}"
PY

sudo -n kill "$RPID" 2>/dev/null || true
sleep 0.3
