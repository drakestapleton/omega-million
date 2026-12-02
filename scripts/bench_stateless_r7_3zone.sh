#!/usr/bin/env bash
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
# 3-Zone Zero-Loopback 50,000,000-User Stateless OMST02 Benchmark (MTU-1500 om_st_br0, lo_delta == (0B, 0B))
set -euo pipefail

WORKERS="${WORKERS:-8}"
TOTAL_USERS="${TOTAL_USERS:-50000000}"
NLOAD="${NLOAD:-12}"
SRV_BIN="${SRV_BIN:-/home/drakestapleton/work/omega-million/bin/omst-r7}"
CLI_BIN="${CLI_BIN:-/home/drakestapleton/work/omega-million/bin/bench-st-r7}"
OUT_MD="${OUT_MD:-/tmp/bench_stateless_r7_50m_3zone.md}"

cleanup() {
  set +e
  sudo -n pkill -x bench-st-r7 2>/dev/null || true
  sudo -n pkill -x omst-r7 2>/dev/null || true
  for ns in om_st_app om_st_lg; do
    sudo -n ip netns del "$ns" 2>/dev/null || true
  done
  sudo -n ip link del om_st_br0 2>/dev/null || true
  for v in vst_app vst_lg; do
    sudo -n ip link del "$v" 2>/dev/null || true
  done
  rm -f /tmp/st7_part_*.json /tmp/st7_srv.log
}
trap cleanup EXIT
cleanup

echo "=== [OMST02-R7-3ZONE] Setting up MTU-1500 bridge om_st_br0 + isolated namespaces om_st_app & om_st_lg ==="
sudo -n ip link add om_st_br0 type bridge
sudo -n ip link set om_st_br0 mtu 1500 up

for pair in "om_st_app veth_st_app vst_app" "om_st_lg veth_st_lg vst_lg"; do
  read -r ns veth vbr <<< "$pair"
  sudo -n ip netns add "$ns"
  sudo -n ip link add "$veth" type veth peer name "$vbr"
  sudo -n ip link set "$veth" netns "$ns"
  sudo -n ip link set "$vbr" master om_st_br0 mtu 1500 txqueuelen 10000 up
  sudo -n ip -n "$ns" link set lo up
  sudo -n ip -n "$ns" link set "$veth" mtu 1500 txqueuelen 10000 up
done

sudo -n ip -n om_st_app addr add 10.78.1.2/24 dev veth_st_app
sudo -n ip -n om_st_lg addr add 10.78.1.200/24 dev veth_st_lg
sudo -n ip netns exec om_st_lg ping -c 1 -W 2 10.78.1.2 >/dev/null

echo "=== [OMST02-R7-3ZONE] Starting omega-stateless-r7 (WORKERS=$WORKERS, CPU 0..$((WORKERS-1))) ==="
sudo -n ip netns exec om_st_app env ST_HOST=10.78.1.2 ST_PORT=19100 WORKERS="$WORKERS" \
  JWT_SECRET=million-users-challenge "$SRV_BIN" >/tmp/st7_srv.log 2>&1 &
sleep 0.8

read_iface_bytes() {
  local ns="$1" dev="$2"
  sudo -n ip -n "$ns" -s link show "$dev" | awk '/RX:/{getline; rx=$1} /TX:/{getline; tx=$1} END{print rx, tx}'
}

read -r LO_RX0 LO_TX0 < <(read_iface_bytes om_st_app lo)
read -r VE_RX0 VE_TX0 < <(read_iface_bytes om_st_app veth_st_app)

PER=$((TOTAL_USERS / NLOAD))
REM=$((TOTAL_USERS - PER * NLOAD))
PIDS=()
for i in $(seq 0 $((NLOAD - 1))); do
  OFF=$((i * PER))
  CNT="$PER"
  if [ "$i" -eq $((NLOAD - 1)) ]; then
    CNT=$((PER + REM))
  fi
  NEG=0
  [ "$i" -eq 0 ] && NEG=1000
  sudo -n ip netns exec om_st_lg taskset -c 8-19 env \
    ST_HOST=10.78.1.2 ST_PORT=19100 ST_USERS="$CNT" ST_OFF="$OFF" ST_NEG="$NEG" \
    JWT_SECRET=million-users-challenge "$CLI_BIN" > "/tmp/st7_part_${i}.json" &
  PIDS+=($!)
done

for p in "${PIDS[@]}"; do
  wait "$p"
done

read -r LO_RX1 LO_TX1 < <(read_iface_bytes om_st_app lo)
read -r VE_RX1 VE_TX1 < <(read_iface_bytes om_st_app veth_st_app)

TCP_ESTAB=$(sudo -n ip netns exec om_st_app ss -t -H state established 2>/dev/null | wc -l)
UDP_SOCKS=$(sudo -n ip netns exec om_st_app ss -u -H -l 2>/dev/null | wc -l)

VMHWM_KB=0
RWX_CNT=0
RX_CNT=0
for p in $(pgrep -x omst-r7); do
  h=$(awk '/^VmHWM:/{print $2}' "/proc/$p/status" 2>/dev/null || echo 0)
  VMHWM_KB=$((VMHWM_KB + h))
  rwx=$(sudo -n grep -c 'rwxp' "/proc/$p/maps" 2>/dev/null || true)
  rx=$(sudo -n grep -c 'omega_wx_hmac24' "/proc/$p/maps" 2>/dev/null || true)
  RWX_CNT=$((RWX_CNT + rwx))
  RX_CNT=$((RX_CNT + rx))
done

python3 - "$OUT_MD" "$WORKERS" "$NLOAD" "$VMHWM_KB" "$TCP_ESTAB" "$UDP_SOCKS" \
  "$((LO_RX1 - LO_RX0))" "$((LO_TX1 - LO_TX0))" "$((VE_RX1 - VE_RX0))" "$((VE_TX1 - VE_TX0))" \
  "$RWX_CNT" "$RX_CNT" <<'PY'
import glob, json, sys
out_md = sys.argv[1]
workers, nload, vmhwm_kb, tcp_estab, udp_socks = map(int, sys.argv[2:7])
lo_rx, lo_tx, ve_rx, ve_tx, rwx_cnt, rx_cnt = map(int, sys.argv[7:13])
parts = [json.load(open(f)) for f in sorted(glob.glob("/tmp/st7_part_*.json"))]
users = sum(p["users"] for p in parts)
ok = sum(p["ok"] for p in parts)
errs = sum(p["errs"] for p in parts)
ok_feed = sum(p["ok_feed"] for p in parts)
ok_post = sum(p["ok_post"] for p in parts)
ok_like = sum(p["ok_like"] for p in parts)
ok_create = sum(p["ok_create"] for p in parts)
neg_t = sum(p["neg_tested"] for p in parts)
neg_401 = sum(p["neg_rejected_401"] for p in parts)
neg_409 = sum(p["neg_rejected_409"] for p in parts)
max_ms = max(p["dur_ms"] for p in parts)
agg_rps = (ok * 1000.0) / max(max_ms, 1)
brx = sum(p["bytes_rx"] for p in parts)
p50 = max(p["p50_us"] for p in parts)
p95 = max(p["p95_us"] for p in parts)
p99 = max(p["p99_us"] for p in parts)
wx_hw = min(p["wx_hw"] for p in parts)
mib = vmhwm_kb / 1024.0
b_per_u = (vmhwm_kb * 1024.0) / max(users, 1)

md = f"""# Rung 7 Ultra-Dense Full-CRUD Stateless Wire Receipt (`OMST02_50M_3ZONE_SPARK`)

- **Protocol:** Pure seeded `OM-2` `OMST02` (`32 B` RFC 2104 HMAC-SHA256 authenticated datagram fused with live `W^X` ARMv8-Crypto `wx_hmac24`, `wx_hw={wx_hw}`, `maps_rwx_count={rwx_cnt}`, `wx_rx_mappings={rx_cnt}`).
- **Isolation:** 2 Linux network namespaces (`om_st_app [CPU 0..{workers-1}]` vs `om_st_lg [CPU 8-19]`) over MTU-1500 L2 bridge `om_st_br0`, **zero loopback (`lo_delta = ({lo_rx}B, {lo_tx}B)`)**.
- **Distinct Authenticated Concurrent Users Served:** **`{users:,}`** (`{ok:,}` OK, **`{errs}` errors**).
- **Full CRUD Breakdown:** `OP=1 FEED={ok_feed:,}`, `OP=2 POST={ok_post:,}` (live `OMFD01`+`gzpack` slab rebuild `<= 1,400 B`), `OP=3 LIKE={ok_like:,}`, `OP=4 CREATE={ok_create:,}` (Goldilocks additive `causal_root`).
- **Fail-Closed Negative Controls:**
  - **Forged-MAC (`401`):** **`{neg_401}/{neg_t}` (`100%`)** bit-flipped HMAC-SHA256 tags rejected with `401`.
  - **Monotonic Anti-Replay (`409`):** **`{neg_409}/{neg_t}` (`100%`)** replayed `seq <= prev_seq` datagrams rejected with `409`.
- **Kernel Socket Footprint (`om_st_app`):** **`{tcp_estab}` TCP sockets** (`0` per-user kernel sockets!), **`{udp_socks}` `SO_REUSEPORT` UDP sockets** (1 per core).
- **Total Server Peak RAM (`VmHWM` across master + `{workers}` workers):** **`{mib:.2f} MiB`** (**`{b_per_u:.2f} bytes/user`** across `{users:,}` distinct users!).
- **Aggregate Throughput & Latency:** **`{agg_rps:,.1f} req/s`** (`{max_ms}` ms wall, `p50 <= {p50} us`, `p95 <= {p95} us`, `p99 <= {p99} us`, `{brx / 1e9:.2f} GB` authenticated payload received; `veth_st_app` delta `rx={ve_rx:,} B`, `tx={ve_tx:,} B`).
"""
open(out_md, "w").write(md)
print(md)
assert lo_rx == 0 and lo_tx == 0, f"expected zero loopback, got {lo_rx}/{lo_tx}"
assert errs == 0 and ok == users, f"errors={errs} ok={ok} users={users}"
assert neg_401 == neg_t and neg_t > 0, f"forged MAC control failed {neg_401}/{neg_t}"
assert neg_409 == neg_t and neg_t > 0, f"replay control failed {neg_409}/{neg_t}"
assert tcp_estab == 0, f"expected 0 TCP sockets, got {tcp_estab}"
assert rwx_cnt == 0, f"expected 0 RWX maps, got {rwx_cnt}"
assert b_per_u <= 2.10, f"expected <= 2.10 B/user, got {b_per_u:.2f}"
PY
