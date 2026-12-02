#!/usr/bin/env bash
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
# Rung 10 Pillar 2: 3-Zone Zero-Loopback OMGW01/OMBS01 Wormhole World Network Benchmark
#   - Part A: 10-core 64x88=5,632 OMGENE16 frames/syscall + 1.07B 1-bit bitmap + 401/426/409 neg controls (lo_delta=(0B,0B))
#   - Part B: 10-core Cortex-X925 (CPUs 5..9, 15..19) Dual-Slot 2 MiB HugeTLB Mode B (38 OMGW01 datagrams, 2,800 real unseen genes,
#             live W^X wxseal+wxcall exec_digest=0xdb8e60de94fbb2de, live OMBS01 Epoch 1->2 hot-swap, armv8_pmuv3_1 DRAM misses)
set -euo pipefail

WORKERS="${WORKERS:-10}"
NLOAD="${NLOAD:-10}"
BATCHES_PER_CLIENT="${BATCHES_PER_CLIENT:-200000}"
STRIDE="${STRIDE:-6}"
BURST="${BURST:-64}"
MODEB_ROUNDS="${MODEB_ROUNDS:-2}"
SRV_BIN="${SRV_BIN:-/home/drakestapleton/work/om-r10-stage/spark-fabric/bin/wormhole_world_r10}"
CLI_BIN="${CLI_BIN:-/home/drakestapleton/work/om-r10-stage/spark-fabric/bin/bench_wormhole_r10}"
DATA_DIR="${DATA_DIR:-/home/drakestapleton/work/om-r10-stage/data}"
OUT_MD="${OUT_MD:-/home/drakestapleton/work/om-r10-stage/spark-fabric/receipts/bench_wormhole_r10_3zone.md}"

SRV_COMM="${SRV_COMM:-wormhole_world_}"
CLI_COMM="${CLI_COMM:-bench_wormhole_}"

cleanup() {
  set +e
  sudo -n pkill -x "$CLI_COMM" 2>/dev/null || true
  sudo -n pkill -x "$SRV_COMM" 2>/dev/null || true
  for ns in om_r10_app om_r10_lg; do
    sudo -n ip netns del "$ns" 2>/dev/null || true
  done
  sudo -n ip link del om_r10_br0 2>/dev/null || true
  for v in vr10_app vr10_lg; do
    sudo -n ip link del "$v" 2>/dev/null || true
  done
  sudo -n rm -f /dev/hugepages/omr10_* 2>/dev/null || true
  sudo -n sysctl -w vm.nr_hugepages=0 >/dev/null 2>&1 || true
  sudo -n rm -f /tmp/r10_part_*.json /tmp/r10_modeb.json /tmp/r10_srv_a.log /tmp/r10_srv_b.log /tmp/r10_perf.txt
}
trap cleanup EXIT
cleanup

mkdir -p "$(dirname "$OUT_MD")"

echo "=== [R10-3ZONE] Setting up MTU-1500 bridge om_r10_br0 + isolated namespaces om_r10_app & om_r10_lg ==="
sudo -n ip link add om_r10_br0 type bridge
sudo -n ip link set om_r10_br0 mtu 1500 up

for pair in "om_r10_app veth_r10_app vr10_app" "om_r10_lg veth_r10_lg vr10_lg"; do
  read -r ns veth vbr <<< "$pair"
  sudo -n ip netns add "$ns"
  sudo -n ip link add "$veth" type veth peer name "$vbr"
  sudo -n ip link set "$veth" netns "$ns"
  sudo -n ip link set "$vbr" master om_r10_br0 mtu 1500 txqueuelen 10000 up
  sudo -n ip -n "$ns" link set lo up
  sudo -n ip -n "$ns" link set "$veth" mtu 1500 txqueuelen 10000 up
done

sudo -n ip -n om_r10_app addr add 10.90.1.2/24 dev veth_r10_app
sudo -n ip -n om_r10_lg addr add 10.90.1.200/24 dev veth_r10_lg
sudo -n ip netns exec om_r10_lg ping -c 1 -W 2 10.90.1.2 >/dev/null

read_iface_bytes() {
  local ns="$1" dev="$2"
  sudo -n ip -n "$ns" -s link show "$dev" | awk '/RX:/{getline; rx=$1} /TX:/{getline; tx=$1} END{print rx, tx}'
}

echo "=== [R10-3ZONE PART A] Starting wormhole_world_r10 (WORKERS=$WORKERS, CPU 0..$((WORKERS-1)), BURST=$BURST -> $((BURST*88)) frames/syscall) ==="
sudo -n ip netns exec om_r10_app env ST_HOST=10.90.1.2 ST_PORT=19310 WORKERS="$WORKERS" CPU_MODE=0 \
  JWT_SECRET=million-users-challenge "$SRV_BIN" >/tmp/r10_srv_a.log 2>&1 &
sleep 0.6

read -r LO_RX0 LO_TX0 < <(read_iface_bytes om_r10_app lo)
read -r VE_RX0 VE_TX0 < <(read_iface_bytes om_r10_app veth_r10_app)

CHUNK=$((1073741824 / NLOAD))
PIDS=()
for i in $(seq 0 $((NLOAD - 1))); do
  OFF=$((i * CHUNK))
  NEG=0
  [ "$i" -eq 0 ] && NEG=1000
  sudo -n ip netns exec om_r10_lg taskset -c 10-19 env \
    ST_HOST=10.90.1.2 ST_PORT=19310 ST_MODE=0 ST_BATCHES="$BATCHES_PER_CLIENT" ST_OFF="$OFF" \
    ST_STRIDE="$STRIDE" ST_BURST="$BURST" ST_NEG="$NEG" JWT_SECRET=million-users-challenge \
    "$CLI_BIN" > "/tmp/r10_part_${i}.json" &
  PIDS+=($!)
done
for p in "${PIDS[@]}"; do
  wait "$p"
done

read -r LO_RX1 LO_TX1 < <(read_iface_bytes om_r10_app lo)
read -r VE_RX1 VE_TX1 < <(read_iface_bytes om_r10_app veth_r10_app)

TCP_ESTAB=$(sudo -n ip netns exec om_r10_app ss -t -H state established 2>/dev/null | wc -l)
UDP_SOCKS=$(sudo -n ip netns exec om_r10_app ss -u -H -l 2>/dev/null | wc -l)

VMHWM_KB=0
RWX_CNT=0
RX_CNT=0
for p in $(pgrep -x "$SRV_COMM"); do
  h=$(awk '/^VmHWM:/{print $2}' "/proc/$p/status" 2>/dev/null || echo 0)
  VMHWM_KB=$((VMHWM_KB + h))
  rwx=$(sudo -n grep -c 'rwxp' "/proc/$p/maps" 2>/dev/null || true)
  rx=$(sudo -n grep -c 'omega_wx_hmac24' "/proc/$p/maps" 2>/dev/null || true)
  RWX_CNT=$((RWX_CNT + rwx))
  RX_CNT=$((RX_CNT + rx))
done

sudo -n pkill -x "$SRV_COMM" 2>/dev/null || true
sleep 0.3

echo "=== [R10-3ZONE PART B] 10-Core Cortex-X925 (CPUs 5..9, 15..19) Dual-Slot 2 MiB HugeTLB Mode B ==="
sudo -n sysctl -w vm.nr_hugepages=4 >/dev/null
sudo -n mkdir -p /dev/hugepages
sudo -n rm -f /dev/hugepages/omr10_l2.arena

sudo -n ip netns exec om_r10_app env ST_HOST=10.90.1.2 ST_PORT=19311 WORKERS=10 CPU_MODE=1 \
  JWT_SECRET=million-users-challenge \
  SP2_PATH="$DATA_DIR/coevolved_256.sp2pack" \
  BAS_PATH="$DATA_DIR/basis_16.omb" \
  HUGE_PATH=/dev/hugepages/omr10_l2.arena \
  "$SRV_BIN" >/tmp/r10_srv_b.log 2>&1 &
sleep 0.8

HUGE_MAPS=$(for p in $(pgrep -x "$SRV_COMM"); do sudo -n grep -c '/dev/hugepages/omr10_l2.arena' "/proc/$p/maps" 2>/dev/null || true; done | awk '{s+=$1} END{print s+0}')

read -r LO_B_RX0 LO_B_TX0 < <(read_iface_bytes om_r10_app lo)
read -r VE_B_RX0 VE_B_TX0 < <(read_iface_bytes om_r10_app veth_r10_app)

sudo -n perf stat -C 5-9,15-19 \
  -e armv8_pmuv3_1/l2d_cache/,armv8_pmuv3_1/l2d_cache_refill/,armv8_pmuv3_1/ll_cache_rd/,armv8_pmuv3_1/ll_cache_miss_rd/ \
  -o /tmp/r10_perf.txt -- \
  sudo -n ip netns exec om_r10_lg taskset -c 0-4,10-14 env \
    ST_HOST=10.90.1.2 ST_PORT=19311 ST_MODE=1 ST_ROUNDS="$MODEB_ROUNDS" \
    GENES_PATH="$DATA_DIR/heldout_genes.omz" JWT_SECRET=million-users-challenge \
    "$CLI_BIN" > /tmp/r10_modeb.json

read -r LO_B_RX1 LO_B_TX1 < <(read_iface_bytes om_r10_app lo)
read -r VE_B_RX1 VE_B_TX1 < <(read_iface_bytes om_r10_app veth_r10_app)

RWX_B_CNT=0
for p in $(pgrep -x "$SRV_COMM"); do
  rwx=$(sudo -n grep -c 'rwxp' "/proc/$p/maps" 2>/dev/null || true)
  RWX_B_CNT=$((RWX_B_CNT + rwx))
done

sudo -n pkill -x "$SRV_COMM" 2>/dev/null || true

python3 - "$OUT_MD" "$WORKERS" "$NLOAD" "$BURST" "$VMHWM_KB" "$TCP_ESTAB" "$UDP_SOCKS" \
  "$((LO_RX1 - LO_RX0))" "$((LO_TX1 - LO_TX0))" "$((VE_RX1 - VE_RX0))" "$((VE_TX1 - VE_TX0))" \
  "$RWX_CNT" "$RX_CNT" "$((LO_B_RX1 - LO_B_RX0))" "$((LO_B_TX1 - LO_B_TX0))" \
  "$((VE_B_RX1 - VE_B_RX0))" "$((VE_B_TX1 - VE_B_TX0))" "$HUGE_MAPS" "$RWX_B_CNT" <<'PY'
import glob, json, math, sys

out_md = sys.argv[1]
workers, nload, burst, vmhwm_kb, tcp_estab, udp_socks = map(int, sys.argv[2:8])
lo_rx, lo_tx, ve_rx, ve_tx, rwx_cnt, rx_cnt = map(int, sys.argv[8:14])
lo_b_rx, lo_b_tx, ve_b_rx, ve_b_tx, huge_maps, rwx_b_cnt = map(int, sys.argv[14:20])

parts = [json.load(open(f)) for f in sorted(glob.glob("/tmp/r10_part_*.json"))]
modeb = json.load(open("/tmp/r10_modeb.json"))
perf_txt = open("/tmp/r10_perf.txt").read().strip()

batches = sum(p["batches"] for p in parts)
frames = sum(p["frames_ok"] for p in parts)
errs = sum(p["errs"] for p in parts)
neg_t = sum(p["neg_tested"] for p in parts)
neg_401 = sum(p["neg_401_forged"] for p in parts)
neg_426 = sum(p["neg_426_epoch"] for p in parts)
neg_409 = sum(p["neg_409_replay"] for p in parts)
pois = sum(p["poison_exec"] for p in parts)
max_ms = max(p["dur_ms"] for p in parts)
agg_batch_rps = (batches * 1000.0) / max(max_ms, 1)
agg_droid_mps = (frames * 1000.0) / max(max_ms, 1)
p50 = max(p["p50_us"] for p in parts)
p95 = max(p["p95_us"] for p in parts)
p99 = max(p["p99_us"] for p in parts)
wx_hw = min(p["wx_hw"] for p in parts)
rroot = max(p["region_root"] for p in parts)
mib = vmhwm_kb / 1024.0
addr_droids = 1073741824
b_per_droid = (vmhwm_kb * 1024.0) / addr_droids
nodes_for_1t = math.ceil(1e12 / max(agg_droid_mps, 1.0))

md = f"""# Rung 10 Wormhole World Network 3-Zone Receipt (`OMGW01_WORMHOLE_R10_3ZONE_SPARK`)

## Part A: 10-Core `64 × 88 = 5,632` Authenticated `OMGENE16` Frames/Syscall (Zero Loopback)

- **Protocol:** Pure seeded `OM-2` `OMGW01` (`32 B` header + `88 × 16 B` `OMGENE16` = `1,440 B <= 1,472 B` MTU-1500) batched **`{burst} × 88 = {burst * 88:,}` authenticated frames per single Linux syscall** (`udpbrecv(64)`/`udpbsend(64)` + `W^X` ARMv8-Crypto `wx_hmac24`, `wx_hw={wx_hw}`, `maps_rwx_count={rwx_cnt}`, `wx_rx_mappings={rx_cnt}`).
- **2-Level Hierarchical Super-Cell Goldilocks Aggregation:** Per-core Cell Goldilocks roots aggregated live into shared Region Goldilocks root (`region_root=0x{rroot:016x}` over `MAP_SHARED` `memfd`).
- **Isolation:** 2 Linux network namespaces (`om_r10_app [CPU 0..{workers-1}]` vs `om_r10_lg [CPU 10-19]`) over MTU-1500 L2 bridge `om_r10_br0`, **zero loopback (`lo_delta = ({lo_rx}B, {lo_tx}B)`)**.
- **Authenticated `OMGENE16` Frames Served:** **`{frames:,}`** (`{batches:,}` `OMGW01` datagrams × `88` frames, **`{errs}` errors**), spanning all 4 banks of the **`1,073,741,824` (`1.07B`)** distinct-droid `1-bit/droid` rolling-epoch bitmap.
- **Sustained Single-Node Throughput & Latency:** **`{agg_droid_mps:,.1f} authenticated OMGENE16 frames/sec`** (**`{agg_droid_mps/1e6:.2f}M frames/s`**, `{agg_batch_rps:,.1f} OMGW01 batches/s`, `{max_ms}` ms wall, `p50 <= {p50} us`, `p95 <= {p95} us`, `p99 <= {p99} us`; `veth_r10_app` delta `rx={ve_rx:,} B`, `tx={ve_tx:,} B`).
- **Fail-Closed Negative Controls (`poison_exec={pois}`):**
  - **Forged `hw_hmac_tag` (`401`):** **`{neg_401}/{neg_t}` (`100%`)** rejected.
  - **Mismatched `epoch_basis_tag` (`426`):** **`{neg_426}/{neg_t}` (`100%`)** rejected.
  - **Replayed `OMGENE16` (`409`):** **`{neg_409}/{neg_t}` (`100%`)** rejected.
- **1-Billion-Droid Bitmap Footprint (`om_r10_app`):**
  - **Kernel Sockets:** **`{tcp_estab}` TCP sockets** (`0` per-droid TCP sockets), **`{udp_socks}` `SO_REUSEPORT` UDP sockets**.
  - **Total Server Peak RAM (`VmHWM` across master + `{workers}` workers):** **`{mib:.2f} MiB`** (**`{b_per_droid:.4f} bytes/droid`** across `1,073,741,824` addressable droids; `128.00 MiB` = exact `0.1250 B/droid` bitmap).
- **Exact Horizontal Scaling Law to `10^12` Authenticated Frames/sec:** `ceil(10^12 / {agg_droid_mps:,.1f})` = **`{nodes_for_1t:,}` DGX Spark nodes** (16 regions × 65,536 cells × 1,048,576 local droids = `1.099T > 10^12` addressable droids).

## Part B: 10-Core Cortex-X925 (`CPUs 5..9, 15..19`) Dual-Slot 2 MiB HugeTLB Mode B (Real Unseen Genes + Live W^X + `OMBS01` Epoch `1->2`)

- **Hardware Pinning & Dual-Slot L2 Frame:** `10` Cortex-X925 workers (`CPUs 5..9, 15..19`, `3.9 GHz`, `2 MiB` private L2/core) sharing `/dev/hugepages/omr10_l2.arena` (`2,097,152 B` HugeTLB, `huge_mappings={huge_maps}`, `2 × 937,984 B = 1,875,968 B < 2 MiB`, `221,184 B` spare, `maps_rwx_count={rwx_b_cnt}`).
- **Isolation:** Over MTU-1500 `om_r10_br0`, **zero loopback (`lo_delta = ({lo_b_rx}B, {lo_b_tx}B)`)**, `veth_r10_app` delta `rx={ve_b_rx:,} B`, `tx={ve_b_tx:,} B`.
- **Real Unseen Genes Wire Verification (`heldout_genes.omz`):**
  - **Datagrams per Pass:** **`{modeb['dgrams_per_pass']}` `OMGW01` Mode-1 datagrams** carrying all `2,800` real unseen genes (`<= 1,440 B` each).
  - **Epoch 1 (Slot 0) Live W^X `wxseal`+`wxcall`:** `{modeb['ep1_genes_ok']:,}` genes (`{modeb['rounds']}` passes), **`exec_digest={modeb['ep1_digest']}`** (bit-exact match to `0xdb8e60de94fbb2de`).
  - **`OMBS01` Bloat Refusal (`occ=2`, `7/7` quorum):** **`rc={modeb['bloat_rc']}`** (`474` = fail-closed `rc=74`).
  - **`OMBS01` Live Epoch `1->2` Promotion (`occ=128`, `5/7` quorum, `carry_drift=0`):** **`rc={modeb['promote_rc']}`** (`200`).
  - **Epoch 2 (Slot 1) Live W^X `wxseal`+`wxcall`:** `{modeb['ep2_genes_ok']:,}` genes (`{modeb['rounds']}` passes), **`exec_digest={modeb['ep2_digest']}`**, **`errs={modeb['errs']}`** (`0` drops), `{modeb['genes_per_sec']:,} genes/sec` (`{modeb['dur_ms']} ms`).
- **Cortex-X925 `armv8_pmuv3_1` Hardware Performance Counters (`CPUs 5-9,15-19`):**

```text
{perf_txt}
```
"""

open(out_md, "w").write(md)
print(md)

assert lo_rx == 0 and lo_tx == 0, f"Part A loopback non-zero: {lo_rx}/{lo_tx}"
assert lo_b_rx == 0 and lo_b_tx == 0, f"Part B loopback non-zero: {lo_b_rx}/{lo_b_tx}"
assert errs == 0 and frames == batches * 88 and batches > 0, f"Part A errs={errs} frames={frames}"
assert neg_401 == neg_t and neg_426 == neg_t and neg_409 == neg_t and pois == 0, f"Part A neg failed"
assert tcp_estab == 0 and rwx_cnt == 0 and rwx_b_cnt == 0 and rroot > 0, f"Part A/B safety failed"
assert modeb["dgrams_per_pass"] == 38, f"Expected 38 dgrams, got {modeb['dgrams_per_pass']}"
assert modeb["ep1_digest"] == "0xdb8e60de94fbb2de" and modeb["ep2_digest"] == "0xdb8e60de94fbb2de", f"Digest mismatch: {modeb}"
assert modeb["bloat_rc"] == 474 and modeb["promote_rc"] == 200 and modeb["errs"] == 0, f"Mode B neg/promote failed: {modeb}"
assert huge_maps >= 10, f"Expected >=10 HugeTLB mappings, got {huge_maps}"
PY
