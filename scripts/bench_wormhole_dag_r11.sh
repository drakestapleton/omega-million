#!/usr/bin/env bash
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
# Rung 11 Pillar 3a: OMSK01 Composable Capability-Bounded Skill DAG Benchmark
#   - 3-zone isolated zero-loopback (lo_delta=(0B,0B), MTU-1500 om_d11_br0, 10c, 100,000 DAGs, 1,000/1,000 rc=84/85/86/89)
set -euo pipefail

WORKERS="${WORKERS:-10}"
NLOAD="${NLOAD:-10}"
DAGS_PER_CLIENT="${DAGS_PER_CLIENT:-10000}"
BIN="${BIN:-/home/drakestapleton/work/om-r11-stage/spark-fabric/bin/wormhole_dag_r11}"
DATA="${DATA:-/home/drakestapleton/work/om-r10-stage/data}"
OUT_MD="${OUT_MD:-/home/drakestapleton/work/om-r11-stage/spark-fabric/receipts/bench_wormhole_dag_r11_3zone.md}"
COMM="wormhole_dag_r1"

cleanup() {
  set +e
  sudo -n pkill -x "$COMM" 2>/dev/null || true
  for ns in om_d11_app om_d11_lg; do
    sudo -n ip netns del "$ns" 2>/dev/null || true
  done
  sudo -n ip link del om_d11_br0 2>/dev/null || true
  for v in vd11_app vd11_lg; do
    sudo -n ip link del "$v" 2>/dev/null || true
  done
  rm -f /tmp/d11_part_*.json /tmp/d11_srv.log
}
trap cleanup EXIT
cleanup

mkdir -p "$(dirname "$OUT_MD")"

sudo -n ip link add om_d11_br0 type bridge
sudo -n ip link set om_d11_br0 mtu 1500 up

for pair in "om_d11_app veth_d11_app vd11_app" "om_d11_lg veth_d11_lg vd11_lg"; do
  read -r ns veth vbr <<< "$pair"
  sudo -n ip netns add "$ns"
  sudo -n ip link add "$veth" type veth peer name "$vbr"
  sudo -n ip link set "$veth" netns "$ns"
  sudo -n ip link set "$vbr" master om_d11_br0 mtu 1500 txqueuelen 10000 up
  sudo -n ip -n "$ns" link set lo up
  sudo -n ip -n "$ns" link set "$veth" mtu 1500 txqueuelen 10000 up
done

sudo -n ip -n om_d11_app addr add 10.91.1.2/24 dev veth_d11_app
sudo -n ip -n om_d11_lg addr add 10.91.1.200/24 dev veth_d11_lg
sudo -n ip netns exec om_d11_lg ping -c 1 -W 2 10.91.1.2 >/dev/null

read_iface_bytes() {
  local ns="$1" dev="$2"
  sudo -n ip -n "$ns" -s link show "$dev" | awk '/RX:/{getline; rx=$1} /TX:/{getline; tx=$1} END{print rx, tx}'
}

sudo -n ip netns exec om_d11_app env ST_HOST=10.91.1.2 ST_PORT=19320 WORKERS="$WORKERS" \
  "$BIN" server "$DATA/coevolved_256.sp2pack" "$DATA/basis_16.omb" "$DATA/heldout_genes.omz" >/tmp/d11_srv.log 2>&1 &
sleep 0.6

read -r LO_RX0 LO_TX0 < <(read_iface_bytes om_d11_app lo)
read -r VE_RX0 VE_TX0 < <(read_iface_bytes om_d11_app veth_d11_app)

PIDS=()
for i in $(seq 0 $((NLOAD - 1))); do
  NEG=0
  [ "$i" -eq 0 ] && NEG=1000
  sudo -n ip netns exec om_d11_lg taskset -c 10-19 env \
    ST_HOST=10.91.1.2 ST_PORT=19320 ST_DAGS="$DAGS_PER_CLIENT" ST_NEG="$NEG" \
    "$BIN" client "$DATA/coevolved_256.sp2pack" "$DATA/basis_16.omb" "$DATA/heldout_genes.omz" > "/tmp/d11_part_${i}.json" &
  PIDS+=($!)
done
for p in "${PIDS[@]}"; do
  wait "$p"
done

read -r LO_RX1 LO_TX1 < <(read_iface_bytes om_d11_app lo)
read -r VE_RX1 VE_TX1 < <(read_iface_bytes om_d11_app veth_d11_app)

RWX_CNT=0
RX_CNT=0
for p in $(pgrep -x "$COMM"); do
  rwx=$(sudo -n grep -c 'rwxp' "/proc/$p/maps" 2>/dev/null || true)
  rx=$(sudo -n grep -c 'omega_d11_dag_wx' "/proc/$p/maps" 2>/dev/null || true)
  RWX_CNT=$((RWX_CNT + rwx))
  RX_CNT=$((RX_CNT + rx))
done

python3 - "$OUT_MD" "$WORKERS" "$((LO_RX1 - LO_RX0))" "$((LO_TX1 - LO_TX0))" \
  "$((VE_RX1 - VE_RX0))" "$((VE_TX1 - VE_TX0))" "$RWX_CNT" "$RX_CNT" <<'PY'
import glob, json, sys
out_md = sys.argv[1]
workers, lo_rx, lo_tx, ve_rx, ve_tx, rwx_cnt, rx_cnt = map(int, sys.argv[2:9])
parts = [json.load(open(f)) for f in sorted(glob.glob("/tmp/d11_part_*.json"))]
dags = sum(p["dags_ok"] for p in parts)
errs = sum(p["errs"] for p in parts)
neg_t = sum(p["neg_tested"] for p in parts)
n84 = sum(p["neg_84_cycle"] for p in parts)
n85 = sum(p["neg_85_depth"] for p in parts)
n86 = sum(p["neg_86_cap"] for p in parts)
n89 = sum(p["neg_89_poison"] for p in parts)
pois = sum(p["poison_exec"] for p in parts)
max_ms = max(p["dur_ms"] for p in parts)
dps = (dags * 1000.0) / max(max_ms, 1)
s0, s1, s2, s3 = parts[0]["skill0"], parts[0]["skill1"], parts[0]["skill2"], parts[0]["skill3"]
dig = parts[0]["dag_exec_digest"]
for p in parts:
    assert p["dag_exec_digest"] == dig, f"digest mismatch: {p}"
summary = {
    "dags_ok": dags, "errs": errs, "dags_per_sec": round(dps, 1), "max_ms": max_ms,
    "lo_rx": lo_rx, "lo_tx": lo_tx, "ve_rx": ve_rx, "ve_tx": ve_tx,
    "rwx_cnt": rwx_cnt, "rx_cnt": rx_cnt,
    "neg_tested": neg_t, "neg_84": n84, "neg_85": n85, "neg_86": n86, "neg_89": n89, "poison_exec": pois,
    "skill0": s0, "skill1": s1, "skill2": s2, "skill3": s3, "dag_exec_digest": dig,
}
print("SPARK_3ZONE_DAG_JSON:", json.dumps(summary))
open(out_md, "w").write(json.dumps(summary, indent=2) + "\n")
assert lo_rx == 0 and lo_tx == 0
assert errs == 0 and dags == 100000
assert n84 == neg_t and n85 == neg_t and n86 == neg_t and n89 == neg_t and pois == 0
assert rwx_cnt == 0 and rx_cnt >= workers
PY
