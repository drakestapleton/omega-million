#!/usr/bin/env bash
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
# Rung 7 Live 7-Region / 5-Continent GCP OMNET Singularity Mesh Benchmark
# STRICT SAFETY: zero iptables edits, zero service disruptions, mandatory 7/7 teardown.
set -euo pipefail

HERE="$(cd "$(dirname "$0")/.." && pwd)"
RECEIPTS="$HERE/receipts"
mkdir -p "$RECEIPTS"

ACCT="dhgmonkey94@gmail.com"
PROJ="gen-lang-client-0956833976"
RDIR="/tmp/om-r7-mesh"

MESH_BIN="${MESH_BIN:-/tmp/omega-mesh-r7-x86}"
MLOAD_X86="${MLOAD_X86:-/tmp/mload-x86}"
MLOAD_MAC="${MLOAD_MAC:-/tmp/mload-mac}"
BST_X86="${BST_X86:-/tmp/bench-stateless-x86}"

for f in "$MESH_BIN" "$MLOAD_X86" "$MLOAD_MAC" "$BST_X86"; do
  if [ ! -x "$f" ]; then
    echo "FAIL: missing executable $f" >&2
    exit 1
  fi
done

VMS=(privacyvpn headscale-exit-or omega-exit-ca omega-exit-eu omega-exit-jp omega-exit-au omega-exit-br)
ZONES=(us-central1-c us-west1-b northamerica-northeast1-a europe-west4-a asia-northeast1-a australia-southeast1-a southamerica-east1-a)
IPS=(10.128.0.2 10.138.0.2 10.162.0.2 10.164.0.2 10.146.0.2 10.152.0.2 10.158.0.2)
ACTIVE_IDXS=(0 3 4 5 6)
EXIT_IDXS=(1 2 3 4 5 6)

gssh() {
  local vm="$1" zone="$2" cmd="$3"
  gcloud --account="$ACCT" --project="$PROJ" compute ssh "$vm" --zone="$zone" --quiet --command="$cmd"
}

gscp() {
  local src="$1" dst="$2" zone="$3"
  gcloud --account="$ACCT" --project="$PROJ" compute scp --zone="$zone" --quiet "$src" "$dst"
}

teardown() {
  echo "=== MANDATORY 7/7 TEARDOWN & HEALTH VERIFICATION ==="
  local pids=()
  for i in 0 1 2 3 4 5 6; do
    local vm="${VMS[$i]}" zone="${ZONES[$i]}"
    local restore_cmd=""
    if [ "$i" -ge 1 ]; then
      restore_cmd="sudo sysctl -qw net.netfilter.nf_conntrack_max=7680 net.core.somaxconn=4096;"
    fi
    (
      out="$(gssh "$vm" "$zone" "
        pkill -x omega-mesh-r7 2>/dev/null || true
        pkill -x mload-x86 2>/dev/null || true
        pkill -x bst-r7 2>/dev/null || true
        pkill -x bench-stateless 2>/dev/null || true
        sleep 0.3
        $restore_cmd
        rm -rf $RDIR
        rem=\$(pgrep -x 'omega-mesh-r7|mload-x86|bst-r7|bench-stateless' | wc -l)
        ct=\$(sysctl -n net.netfilter.nf_conntrack_max 2>/dev/null || echo na)
        sm=\$(sysctl -n net.core.somaxconn 2>/dev/null || echo na)
        avail=\$(free -m | awk '/^Mem:/{print \$7}')
        svcs=\$(systemctl is-active omega-droid omega-exit omega-forge-mirror 2>/dev/null | paste -sd, -)
        echo \"TEARDOWN $vm REMAINING=\$rem conntrack=\$ct somaxconn=\$sm avail_mib=\$avail svcs=\$svcs\"
      " 2>&1 || echo "TEARDOWN_ERR $vm")"
      echo "$out"
    ) &
    pids+=($!)
  done
  for p in "${pids[@]}"; do wait "$p" || true; done
}
trap teardown EXIT

echo "=== 0. DEPLOYING RUNG 7 BINARIES TO ALL 7 GCP OMNET NODES ==="
# Generate lightweight 10,000-user tokens.json locally
TOK_FILE="/tmp/r7_tokens_10k.json"
python3 -c '
import json
toks = [{"username": f"u{i}", "token": f"t{i}"} for i in range(10000)]
with open("/tmp/r7_tokens_10k.json", "w") as f:
    json.dump(toks, f, separators=(",", ":"))
'

pids=()
for i in 0 1 2 3 4 5 6; do
  vm="${VMS[$i]}"
  zone="${ZONES[$i]}"
  (
    gssh "$vm" "$zone" "pkill -x omega-mesh-r7 2>/dev/null || true; pkill -x bst-r7 2>/dev/null || true; pkill -x bench-stateless 2>/dev/null || true; pkill -x mload-x86 2>/dev/null || true; rm -rf $RDIR && mkdir -p $RDIR"
    gscp "$MESH_BIN" "${vm}:${RDIR}/omega-mesh-r7" "$zone"
    if [ "$i" -eq 0 ] || [ "$i" -ge 3 ]; then
      gscp "$MLOAD_X86" "${vm}:${RDIR}/mload-x86" "$zone"
      gscp "$BST_X86" "${vm}:${RDIR}/bst-r7" "$zone"
      gscp "$TOK_FILE" "${vm}:${RDIR}/tokens.json" "$zone"
    fi
    gssh "$vm" "$zone" "chmod +x $RDIR/omega-mesh-r7 $RDIR/mload-x86 $RDIR/bst-r7 2>/dev/null || true"
    echo "DEPLOYED $vm ($zone)"
  ) &
  pids+=($!)
done
for p in "${pids[@]}"; do wait "$p"; done

echo "=== 1. STARTING 7-REGION / 5-CONTINENT OMEGA-MESH-R7 CLUSTER ==="
pids=()
for i in 0 1 2 3 4 5 6; do
  vm="${VMS[$i]}"
  zone="${ZONES[$i]}"
  peers=""
  for j in 0 1 2 3 4 5 6; do
    if [ "$j" -ne "$i" ]; then
      [ -n "$peers" ] && peers="${peers},"
      peers="${peers}${IPS[$j]}:19200"
    fi
  done
  tune_cmd=""
  if [ "$i" -eq 0 ] || [ "$i" -ge 3 ]; then
    tune_cmd="sudo sysctl -qw net.core.somaxconn=16384 net.netfilter.nf_conntrack_max=65536 2>/dev/null || true;"
  fi
  (
    gssh "$vm" "$zone" "
      $tune_cmd
      ulimit -n 65536 2>/dev/null || true
      rm -f $RDIR/mesh.wal $RDIR/mesh.log
      MESH_RID=$i PORT=18800 EXTRA_PORT=18801 MESH_GOSSIP_PORT=19200 ST_PORT=19100 MESH_PEERS='$peers' MESH_WAL=$RDIR/mesh.wal \
        setsid -f $RDIR/omega-mesh-r7 >$RDIR/mesh.log 2>&1 </dev/null
      sleep 0.5
      curl -fsS http://127.0.0.1:18800/health
      echo \" [$vm rid=$i]\"
    "
  ) &
  pids+=($!)
done
for p in "${pids[@]}"; do wait "$p"; done

poll_all_status() {
  local label="$1"
  echo "--- STATUS ($label) ---"
  local pids=()
  local tmpd
  tmpd="$(mktemp -d /tmp/r7_st.XXXXXX)"
  for i in 0 1 2 3 4 5 6; do
    local vm="${VMS[$i]}" zone="${ZONES[$i]}"
    (
      st="$(gssh "$vm" "$zone" "curl -fsS http://127.0.0.1:18800/mesh/status; echo -n ' avail_mib='; free -m | awk '/^Mem:/{print \$7}'" 2>&1 || echo "ERR")"
      echo "$vm: $st" > "$tmpd/$i.txt"
    ) &
    pids+=($!)
  done
  for p in "${pids[@]}"; do wait "$p"; done
  for i in 0 1 2 3 4 5 6; do cat "$tmpd/$i.txt"; done
  rm -rf "$tmpd"
}

trigger_heal_all() {
  local pids=()
  for i in 0 1 2 3 4 5 6; do
    local vm="${VMS[$i]}" zone="${ZONES[$i]}"
    ( gssh "$vm" "$zone" "curl -fsS -X POST http://127.0.0.1:18800/mesh/heal >/dev/null" ) &
    pids+=($!)
  done
  for p in "${pids[@]}"; do wait "$p"; done
}

poll_all_status "INITIAL_SEED"

if [ "${SKIP_TEST_A:-0}" = "0" ]; then
echo "=== 2. TEST A: 50,000 GLOBAL TCP USERS (10,000/CONTINENT x 5, mload -gzip -think-scale 2.5) ==="
START_MS=$(( ($(date +%s) + 12) * 1000 ))
echo "Synchronized start_ms=$START_MS"
pids=()
off=0
for idx in "${ACTIVE_IDXS[@]}"; do
  vm="${VMS[$idx]}"
  zone="${ZONES[$idx]}"
  (
    gssh "$vm" "$zone" "
      ulimit -n 65536 2>/dev/null || true
      $RDIR/mload-x86 -target 127.0.0.1 -ports 18800,18801 -users 10000 -offset $off \
        -ramp 20s -hold 30s -gzip -think-scale 2.5 -start $START_MS \
        -tokens $RDIR/tokens.json -out $RDIR/mload_50k.json
    "
    gscp "${vm}:${RDIR}/mload_50k.json" "$RECEIPTS/gcp_omnet_r7_5cont_50k_${vm}.json" "$zone"
    echo "TEST_A_DONE $vm"
  ) &
  pids+=($!)
  off=$((off + 10000))
done
for p in "${pids[@]}"; do wait "$p"; done

"$MLOAD_MAC" -merge -out "$RECEIPTS/gcp_omnet_r7_5cont_50k_merged.json" \
  "$RECEIPTS/gcp_omnet_r7_5cont_50k_privacyvpn.json" \
  "$RECEIPTS/gcp_omnet_r7_5cont_50k_omega-exit-eu.json" \
  "$RECEIPTS/gcp_omnet_r7_5cont_50k_omega-exit-jp.json" \
  "$RECEIPTS/gcp_omnet_r7_5cont_50k_omega-exit-au.json" \
  "$RECEIPTS/gcp_omnet_r7_5cont_50k_omega-exit-br.json"

python3 - "$RECEIPTS" <<'PYEOF'
import json, sys
rc = sys.argv[1]
m = json.load(open(f"{rc}/gcp_omnet_r7_5cont_50k_merged.json"))
print(f"MERGED_50K: users={m['users']} pass={m['pass']} reqs={m['reqs']} fails={m['fails']} err_pct={m['err_pct']:.4f}% p50={m['p50_ms']:.2f}ms p95={m['p95_ms']:.2f}ms p99={m['p99_ms']:.2f}ms max={m['max_ms']:.2f}ms rps={m['req_per_s']:.1f}")
for ep in m["endpoints"]:
    print(f"  EP {ep['name']}: ok={ep['ok']} fail={ep['fail']} p95={ep['p95_ms']:.2f}ms p99={ep['p99_ms']:.2f}ms")
for vm in ["privacyvpn","omega-exit-eu","omega-exit-jp","omega-exit-au","omega-exit-br"]:
    d = json.load(open(f"{rc}/gcp_omnet_r7_5cont_50k_{vm}.json"))
    print(f"  NODE {vm}: users={d['users']} pass={d['pass']} fails={d['fails']} p50={d['p50_ms']:.2f}ms p95={d['p95_ms']:.2f}ms p99={d['p99_ms']:.2f}ms")
PYEOF

trigger_heal_all
sleep 3
poll_all_status "AFTER_TEST_A_50K_TCP"
fi

echo "=== 3. TEST B: 500,000 GLOBAL OMST02 AUTHENTICATED USERS (100k/CONTINENT x 5) ==="
pids=()
off=0
tmpb="$(mktemp -d /tmp/r7_tb.XXXXXX)"
for idx in "${ACTIVE_IDXS[@]}"; do
  vm="${VMS[$idx]}"
  zone="${ZONES[$idx]}"
  (
    res="$(gssh "$vm" "$zone" "
      timeout 300 env ST_HOST=127.0.0.1 ST_PORT=19100 ST_USERS=100000 ST_OFF=$off ST_NEG=200 $RDIR/bst-r7
    ")"
    echo "$vm: $res" > "$tmpb/$idx.txt"
    echo "TEST_B_DONE $vm: $res"
  ) &
  pids+=($!)
  off=$((off + 100000))
done
for p in "${pids[@]}"; do wait "$p"; done
for idx in "${ACTIVE_IDXS[@]}"; do cat "$tmpb/$idx.txt"; done
rm -rf "$tmpb"

echo "--- Replay 409 negative control + 0 kernel TCP sockets check on privacyvpn ---"
gssh "privacyvpn" "us-central1-c" "
  ST_HOST=127.0.0.1 ST_PORT=19100 ST_USERS=10 ST_OFF=0 ST_NEG=0 $RDIR/bst-r7 || true
  tcp_19100=\$(ss -tan state established '( sport = :19100 )' | tail -n +2 | wc -l)
  echo \"OMST02_KERNEL_TCP_SOCKETS=\$tcp_19100\"
"

echo "--- Draining cross-continent OMDL01 + OMAE01 anti-entropy (6s) ---"
trigger_heal_all
sleep 3
trigger_heal_all
sleep 3
poll_all_status "AFTER_TEST_B_500K_OMST02"

echo "=== 4. TEST C: LIVE CONTINENTAL PARTITION-HEAL (ASIA JP) + BIT-FLIP TAMPER CONTROL ==="
echo "--- 4a. Partitioning Asia (omega-exit-jp drop=1) ---"
gssh "omega-exit-jp" "asia-northeast1-a" "curl -fsS -X POST 'http://127.0.0.1:18800/mesh/partition?drop=1'; echo"

echo "--- 4b. Sending concurrent writes across NA, EU, AU, BR AND isolated JP ---"
pids=()
for idx in "${ACTIVE_IDXS[@]}"; do
  vm="${VMS[$idx]}"
  zone="${ZONES[$idx]}"
  (
    gssh "$vm" "$zone" "
      for k in 1 2 3 4 5; do
        curl -fsS -X POST http://127.0.0.1:18800/posts >/dev/null
        curl -fsS -X POST http://127.0.0.1:18800/posts/\$((k + $idx * 10))/like >/dev/null
      done
    "
  ) &
  pids+=($!)
done
for p in "${pids[@]}"; do wait "$p"; done
sleep 2
poll_all_status "DURING_ASIA_PARTITION"

echo "--- 4c. Unpartitioning Asia (omega-exit-jp drop=0) + Triggering OMAE01 Anti-Entropy Heal ---"
gssh "omega-exit-jp" "asia-northeast1-a" "curl -fsS -X POST 'http://127.0.0.1:18800/mesh/partition?drop=0'; echo"
trigger_heal_all
sleep 3
trigger_heal_all
sleep 2
poll_all_status "AFTER_OMAE01_PARTITION_HEAL"

echo "--- 4d. Tamper Negative Control (1 bit-flipped OMDL01 datagram to US-Central:19200) ---"
gssh "privacyvpn" "us-central1-c" "
  python3 -c '
import socket
pkt = bytearray(b\"OMDL\" + bytes(44))
pkt[4] = 1
pkt[36] ^= 0xFF
s = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
s.sendto(pkt, (\"10.128.0.2\", 19200))
'
  sleep 0.5
  echo -n 'US_AFTER_TAMPER: '
  curl -fsS http://127.0.0.1:18800/mesh/status; echo
"

echo "=== ALL RUNG 7 LIVE 5-CONTINENT TESTS COMPLETE ==="
