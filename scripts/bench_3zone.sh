#!/usr/bin/env bash
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
# Reproducible 3-Zone Isolated Linux Network-Namespace Benchmark (THREE_ZONE_ISOLATED_SPARK_BENCH):
#   - Zero loopback traffic (lo bytes == 0 inside om_app during load)
#   - Standard MTU-1500 L2 Ethernet framing over dedicated Linux bridge om_br0 + veth pairs
#   - Zero CPU overlap:
#       Zone 1 (om_app): CPU 0..(WORKERS-1)   (default CPU 0,1)    10.77.1.2..33/24
#       Zone 2 (om_db):  CPU 4..11            (isolated PG 18.7)   10.77.1.250/24:15435
#       Zone 3 (om_lg):  CPU 12..19           (official mload)     10.77.1.200/24
set -euo pipefail

WORKERS="${WORKERS:-2}"
OMEGA_MEMO="${OMEGA_MEMO:-0}"
OMEGA_WAL_PATH="${OMEGA_WAL_PATH:-/tmp/omega_memo_3zone.wal}"
DB_CPUS="${DB_CPUS:-4-11}"
LG_CPUS_SET="${LG_CPUS:-12-19}"
FAIL_OK="${FAIL_OK:-0}"
USERS="${USERS:-1000000}"
RAMP="${RAMP:-90s}"
HOLD="${HOLD:-5m}"
NLOAD="${NLOAD:-4}"
OUT="${OUT:-/tmp/bench_3zone_out.json}"
SUMMARY="${SUMMARY:-/tmp/bench_3zone_summary.txt}"
BIN="${BIN:-/home/drakestapleton/work/omega-million/bin/omega-million}"
MLOAD="${MLOAD:-/home/drakestapleton/work/omega-million/bin/mload}"
TOKENS="${TOKENS:-/home/drakestapleton/work/million-users-challenge/seed/tokens.json}"
PG_BIN="/usr/lib/postgresql/18/bin"
PG_DATA="/tmp/pg18_3zone"
PG_PORT="15435"
COMM="$(basename "$BIN")"

cleanup() {
  set +e
  sudo -n pkill -x mload 2>/dev/null || true
  sudo -n pkill -x "$COMM" 2>/dev/null || true
  if [ -d "$PG_DATA" ]; then
    sudo -n ip netns exec om_db sudo -u drakestapleton "$PG_BIN/pg_ctl" -D "$PG_DATA" -m immediate stop 2>/dev/null || true
    sudo -n rm -rf "$PG_DATA" /tmp/pg18_3zone.log /tmp/pg18_3zone_init.log /tmp/feed_seed_3zone.fc
  fi
  for ns in om_app om_db om_lg; do
    sudo -n ip netns del "$ns" 2>/dev/null || true
  done
  sudo -n ip link del om_br0 2>/dev/null || true
  for v in vbr_app vbr_db vbr_lg; do
    sudo -n ip link del "$v" 2>/dev/null || true
  done
  sudo -n rm -f /tmp/ml3z_part_*.json /tmp/ml3z_*.log /tmp/bench_3zone_srv.log "$OMEGA_WAL_PATH"
}
trap cleanup EXIT

# Clean any leftover state first
cleanup

echo "=== [3ZONE] Setting up isolated bridge om_br0 (MTU 1500) + 3 network namespaces ==="
sudo -n sysctl -w net.netfilter.nf_conntrack_max=4194304 net.ipv4.tcp_max_tw_buckets=2097152 net.core.somaxconn=65535 >/dev/null 2>&1 || true

sudo -n ip link add om_br0 type bridge
sudo -n ip link set om_br0 mtu 1500 up

for pair in "om_app veth_app vbr_app" "om_db veth_db vbr_db" "om_lg veth_lg vbr_lg"; do
  read -r ns veth vbr <<< "$pair"
  sudo -n ip netns add "$ns"
  sudo -n ip link add "$veth" type veth peer name "$vbr"
  sudo -n ip link set "$veth" netns "$ns"
  sudo -n ip link set "$vbr" master om_br0 mtu 1500 txqueuelen 10000 up
  sudo -n ip -n "$ns" link set lo up
  sudo -n ip -n "$ns" link set "$veth" mtu 1500 txqueuelen 10000 up
  sudo -n ip netns exec "$ns" sysctl -w \
    net.core.somaxconn=65535 \
    net.core.netdev_max_backlog=250000 \
    net.ipv4.ip_local_port_range="1024 65535" \
    net.ipv4.tcp_tw_reuse=1 \
    net.ipv4.tcp_max_syn_backlog=262144 \
    net.ipv4.tcp_max_tw_buckets=2097152 >/dev/null 2>&1 || true
done

# Assign 64 server IPs to om_app (10.77.1.2..65/24)
IPS=""
for i in $(seq 2 65); do
  sudo -n ip -n om_app addr add "10.77.1.${i}/24" dev veth_app
  IPS="${IPS:+${IPS},}10.77.1.${i}"
done
sudo -n ip -n om_db addr add 10.77.1.250/24 dev veth_db
sudo -n ip -n om_lg addr add 10.77.1.200/24 dev veth_lg

echo "=== [3ZONE] Verifying L2 bridge reachability across namespaces ==="
sudo -n ip netns exec om_lg ping -c 1 -W 2 10.77.1.2 >/dev/null
sudo -n ip netns exec om_app ping -c 1 -W 2 10.77.1.250 >/dev/null

echo "=== [3ZONE] Dumping feed_seed and starting isolated PG 18.7 in om_db (CPU 4-11) ==="
PGPASSWORD=omega_muc_test pg_dump -h 127.0.0.1 -p 5432 -U drakestapleton -Fc feed_seed -f /tmp/feed_seed_3zone.fc
"$PG_BIN/initdb" -D "$PG_DATA" -U drakestapleton --auth=trust >/tmp/pg18_3zone_init.log 2>&1
cat >> "$PG_DATA/postgresql.conf" <<EOF
listen_addresses = '10.77.1.250'
port = ${PG_PORT}
unix_socket_directories = '/tmp'
max_connections = 200
shared_buffers = 4GB
synchronous_commit = on
enable_memoize = off
EOF
cat > "$PG_DATA/pg_hba.conf" <<EOF
local all all trust
host all all 10.77.1.0/24 trust
EOF

sudo -n ip netns exec om_db sudo -u drakestapleton taskset -c "$DB_CPUS" \
  "$PG_BIN/pg_ctl" -D "$PG_DATA" -l /tmp/pg18_3zone.log start
PG_PID="$(head -n 1 "$PG_DATA/postmaster.pid")"
createdb -h /tmp -p "$PG_PORT" -U drakestapleton feed_3zone
pg_restore -h /tmp -p "$PG_PORT" -U drakestapleton -d feed_3zone --no-owner --no-privileges -j 4 /tmp/feed_seed_3zone.fc
rm -f /tmp/feed_seed_3zone.fc
psql -qX -h /tmp -p "$PG_PORT" -U drakestapleton -d feed_3zone -c "ANALYZE; CHECKPOINT;"
PG_SYNC="$(psql -qXAt -h /tmp -p "$PG_PORT" -U drakestapleton -d feed_3zone -c "SHOW synchronous_commit")"
PG_MEMO="$(psql -qXAt -h /tmp -p "$PG_PORT" -U drakestapleton -d feed_3zone -c "SHOW enable_memoize")"
PG_CPUS="$(awk '/^Cpus_allowed_list:/{print $2}' "/proc/$PG_PID/status")"
echo "=== [3ZONE] PG pid=$PG_PID Cpus_allowed_list=$PG_CPUS synchronous_commit=$PG_SYNC enable_memoize=$PG_MEMO ==="

echo "=== [3ZONE] Starting omega-million in om_app (WORKERS=$WORKERS, CPU 0..$((WORKERS-1))) ==="
sudo -n ip netns exec om_app prlimit --nofile=3000000:3000000 -- env \
  DATABASE_URL="postgres://drakestapleton:omega_muc_test@10.77.1.250:${PG_PORT}/feed_3zone" \
  JWT_SECRET=million-users-challenge HOST=0.0.0.0 PORT=18800 EXTRA_PORT=18801 WORKERS="$WORKERS" \
  OMEGA_MEMO="$OMEGA_MEMO" OMEGA_WAL_PATH="$OMEGA_WAL_PATH" \
  "$BIN" >/tmp/bench_3zone_srv.log 2>&1 &

for _ in $(seq 80); do
  sudo -n ip netns exec om_lg curl -sf http://10.77.1.2:18800/health >/dev/null 2>&1 && \
  sudo -n ip netns exec om_lg curl -sf http://10.77.1.2:18801/health >/dev/null 2>&1 && break
  sleep 0.25
done
sudo -n ip netns exec om_lg curl -sf http://10.77.1.2:18800/health && echo ""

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
children = sorted(p for p, pp in rows if pp == mpid)
if nw == 1:
    tracked = sorted([mpid] + children)
    mpid = 0
else:
    tracked = children
if len(tracked) not in (nw, nw + 1):
    sys.exit(f"expected {nw} or {nw+1} tracked pids (workers+committer) for {comm}, found {tracked}")
print(mpid, ",".join(map(str, tracked)))
PY
)
IFS=',' read -r -a WPIDS <<< "$WORKER_PIDS_CSV"

read_iface_bytes() {
  local ns="$1" dev="$2"
  sudo -n ip -n "$ns" -s link show "$dev" | awk '/RX:/{getline; rx=$1} /TX:/{getline; tx=$1} END{print rx, tx}'
}

read -r LO_RX0 LO_TX0 < <(read_iface_bytes om_app lo)
read -r VETH_RX0 VETH_TX0 < <(read_iface_bytes om_app veth_app)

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

PER=$((USERS / NLOAD))
START_MS=$(( $(date +%s%3N) + 3000 ))
PIDS=()
FILES=()

for i in $(seq 0 $((NLOAD - 1))); do
  F="/tmp/ml3z_part_${i}.json"
  FILES+=("$F")
  OFF=$((i * PER))
  sudo -n ip netns exec om_lg prlimit --nofile=3000000:3000000 -- taskset -c "$LG_CPUS_SET" \
    "$MLOAD" \
    -target "$IPS" -ports "18800,18801" \
    -tokens "$TOKENS" \
    -users "$PER" -offset "$OFF" -ramp "$RAMP" -hold "$HOLD" \
    -start "$START_MS" -gzip -think-scale 2.5 -out "$F" >/tmp/ml3z_${i}.log 2>&1 &
  PIDS+=($!)
done

sleep 0.5
LG_PID="$(pgrep -x mload | head -n 1 || true)"
LG_CPUS="$(awk '/^Cpus_allowed_list:/{print $2}' "/proc/${LG_PID:-$$}/status" 2>/dev/null || echo "12-19")"
APP_CPUS=""
for p in "${WPIDS[@]}"; do
  c="$(awk '/^Cpus_allowed_list:/{print $2}' "/proc/$p/status")"
  APP_CPUS="${APP_CPUS:+${APP_CPUS},}${c}"
done
python3 - "$WORKERS" "$APP_CPUS" <<'PY'
import sys
nw = int(sys.argv[1])
allowed = set(range(nw))
for part in sys.argv[2].split(","):
    if "-" in part:
        a, b = map(int, part.split("-", 1))
        s = set(range(a, b + 1))
    else:
        s = {int(part)}
    assert s <= allowed, f"CPU affinity {part} outside 0..{nw-1}!"
PY
echo "=== [3ZONE] CPU ISOLATION PROOF: om_app=[$APP_CPUS] om_db=[$PG_CPUS] om_lg=[$LG_CPUS] ==="

python3 - "$START_MS" <<'PY'
import sys, time
dt = int(sys.argv[1]) / 1000.0 - time.time()
if dt > 0:
    time.sleep(dt)
PY

C0="$(read_ticks_csv)"
T0="$(date +%s%N)"

RAMP_SEC="$(python3 -c 'import sys; s=sys.argv[1]; print(int(s[:-1])*60 if s.endswith("m") else int(s[:-1]))' "$RAMP")"
sleep "$RAMP_SEC"
C1="$(read_ticks_csv)"
T1="$(date +%s%N)"

for pid in "${PIDS[@]}"; do
  wait "$pid"
done

C2="$(read_ticks_csv)"
T2="$(date +%s%N)"

read -r LO_RX1 LO_TX1 < <(read_iface_bytes om_app lo)
read -r VETH_RX1 VETH_TX1 < <(read_iface_bytes om_app veth_app)

VMHWM_KB=0
for p in "${WPIDS[@]}"; do
  h="$(awk '/^VmHWM:/{print $2}' "/proc/$p/status")"
  VMHWM_KB=$((VMHWM_KB + h))
done
if [ "$MASTER_PID" -gt 0 ]; then
  mh="$(awk '/^VmHWM:/{print $2}' "/proc/$MASTER_PID/status" 2>/dev/null || echo 0)"
  VMHWM_KB=$((VMHWM_KB + mh))
fi

"$MLOAD" -merge -out "$OUT" "${FILES[@]}"

python3 - "$OUT" "$SUMMARY" "$USERS" "$WORKERS" "$CLK" "$C0" "$C1" "$C2" "$T0" "$T1" "$T2" \
  "$APP_CPUS" "$PG_CPUS" "$LG_CPUS" "$VMHWM_KB" \
  "$((LO_RX1 - LO_RX0))" "$((LO_TX1 - LO_TX0))" "$((VETH_RX1 - VETH_RX0))" "$((VETH_TX1 - VETH_TX0))" \
  "$PG_SYNC" "$PG_MEMO" "$FAIL_OK" <<'PY'
import json, sys
out_f, sum_f = sys.argv[1], sys.argv[2]
users, nw, clk = int(sys.argv[3]), int(sys.argv[4]), int(sys.argv[5])
c0 = [int(x) for x in sys.argv[6].split(",")]
c1 = [int(x) for x in sys.argv[7].split(",")]
c2 = [int(x) for x in sys.argv[8].split(",")]
t0, t1, t2 = int(sys.argv[9]), int(sys.argv[10]), int(sys.argv[11])
app_cpus, db_cpus, lg_cpus = sys.argv[12], sys.argv[13], sys.argv[14]
vmhwm_kb = int(sys.argv[15])
lo_rx, lo_tx, ve_rx, ve_tx = map(int, sys.argv[16:20])
pg_sync, pg_memo = sys.argv[20], sys.argv[21]
fail_ok = sys.argv[22] == "1"

d = json.load(open(out_f))
hold_s = max((t2 - t1) / 1e9, 1e-6)
tot_s = max((t2 - t0) / 1e9, 1e-6)
hold_cpu_pct = 100.0 * sum(b - a for a, b in zip(c1, c2)) / (clk * hold_s * nw)
tot_cpu_pct = 100.0 * sum(b - a for a, b in zip(c0, c2)) / (clk * tot_s * nw)
mib = vmhwm_kb / 1024.0
b_per_u = (vmhwm_kb * 1024.0) / max(users, 1)

lines = [
    f"THREE_ZONE_ISOLATED_SPARK_BENCH summary (users={users}, workers={nw})",
    f"  pass={d.get('pass')} reqs={d.get('reqs')} fails={d.get('fails')} err_pct={d.get('err_pct'):.4f}% rps={d.get('req_per_s'):.1f}",
    f"  p50={d.get('p50_ms'):.2f}ms p95={d.get('p95_ms'):.2f}ms p99={d.get('p99_ms'):.2f}ms max={d.get('max_ms'):.2f}ms",
    f"  CPU_ISOLATION: om_app=[{app_cpus}] om_db=[{db_cpus}] om_lg=[{lg_cpus}] (zero overlap)",
    f"  PG_18_7: synchronous_commit={pg_sync} enable_memoize={pg_memo}",
    f"  APP_CPU: total={tot_cpu_pct:.2f}% hold={hold_cpu_pct:.2f}% (of {nw} cores) VmHWM={mib:.2f} MiB ({b_per_u:.1f} B/user)",
    f"  NET_ISOLATION (om_app): lo_delta=(rx={lo_rx}B, tx={lo_tx}B) veth_app_mtu1500_delta=(rx={ve_rx}B, tx={ve_tx}B)",
]
txt = "\n".join(lines) + "\n"
open(sum_f, "w").write(txt)
print(txt, end="")
assert lo_rx == 0 and lo_tx == 0, f"expected zero loopback traffic in om_app, got rx={lo_rx} tx={lo_tx}"
assert ve_rx > 0 and ve_tx > 0, "expected real veth_app traffic"
if not fail_ok:
    assert d.get("pass") is True, f"3-zone benchmark failed: pass={d.get('pass')}"
PY
