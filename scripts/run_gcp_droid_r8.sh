#!/usr/bin/env bash
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
# Rung 8 Live 7-Region / 5-Continent Non-English OMDW01/OMBG01 Droid Fabric Benchmark
# STRICT SAFETY: zero iptables edits, zero service disruptions, mandatory 7/7 teardown.
set -euo pipefail

ACCT="dhgmonkey94@gmail.com"
PROJ="gen-lang-client-0956833976"
RDIR="/tmp/om-r8-mesh"

MESH_BIN="${MESH_BIN:-/tmp/omega-droid-mesh-r8-x86}"
BENCH_BIN="${BENCH_BIN:-/tmp/bench-droid-r8-x86}"

for f in "$MESH_BIN" "$BENCH_BIN"; do
  if [ ! -x "$f" ]; then
    echo "FAIL: missing executable $f" >&2
    exit 1
  fi
done

VMS=(privacyvpn headscale-exit-or omega-exit-ca omega-exit-eu omega-exit-jp omega-exit-au omega-exit-br)
ZONES=(us-central1-c us-west1-b northamerica-northeast1-a europe-west4-a asia-northeast1-a australia-southeast1-a southamerica-east1-a)
IPS=(10.128.0.2 10.138.0.2 10.162.0.2 10.164.0.2 10.146.0.2 10.152.0.2 10.158.0.2)
ACTIVE_IDXS=(0 3 4 5 6)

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
        pkill -x omega-droid-r8 2>/dev/null || true
        pkill -x bench-droid-r8 2>/dev/null || true
        sleep 0.3
        $restore_cmd
        rm -rf $RDIR
        rem=\$(pgrep -x 'omega-droid-r8|bench-droid-r8' | wc -l)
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

echo "=== 0. DEPLOYING RUNG 8 DROID FABRIC BINARIES TO ALL 7 GCP OMNET NODES ==="
pids=()
for i in 0 1 2 3 4 5 6; do
  vm="${VMS[$i]}"
  zone="${ZONES[$i]}"
  (
    gssh "$vm" "$zone" "pkill -x omega-droid-r8 2>/dev/null || true; pkill -x bench-droid-r8 2>/dev/null || true; rm -rf $RDIR && mkdir -p $RDIR"
    gscp "$MESH_BIN" "${vm}:${RDIR}/omega-droid-r8" "$zone"
    if [ "$i" -eq 0 ] || [ "$i" -ge 3 ]; then
      gscp "$BENCH_BIN" "${vm}:${RDIR}/bench-droid-r8" "$zone"
    fi
    gssh "$vm" "$zone" "chmod +x $RDIR/omega-droid-r8 $RDIR/bench-droid-r8 2>/dev/null || true"
    echo "DEPLOYED $vm ($zone)"
  ) &
  pids+=($!)
done
for p in "${pids[@]}"; do wait "$p"; done

echo "=== 1. STARTING 7-REGION / 5-CONTINENT OMEGA-DROID-R8 FABRIC ==="
pids=()
for i in 0 1 2 3 4 5 6; do
  vm="${VMS[$i]}"
  zone="${ZONES[$i]}"
  peers=""
  for j in 0 1 2 3 4 5 6; do
    if [ "$j" -ne "$i" ]; then
      [ -n "$peers" ] && peers="${peers},"
      peers="${peers}${IPS[$j]}:19220"
    fi
  done
  (
    gssh "$vm" "$zone" "
      rm -f $RDIR/fabric.wal $RDIR/fabric.log
      MESH_RID=$i PORT=18820 MESH_GOSSIP_PORT=19220 ST_PORT=19120 MESH_PEERS='$peers' MESH_WAL=$RDIR/fabric.wal \
        setsid -f $RDIR/omega-droid-r8 >$RDIR/fabric.log 2>&1 </dev/null
      sleep 0.4
      curl -fsS http://127.0.0.1:18820/health
      echo \" [$vm rid=$i]\"
    "
  ) &
  pids+=($!)
done
for p in "${pids[@]}"; do wait "$p"; done

poll_all() {
  local label="$1"
  echo "--- STATUS ($label) ---"
  local pids=()
  local tmpd
  tmpd="$(mktemp -d /tmp/r8_st.XXXXXX)"
  for i in 0 1 2 3 4 5 6; do
    local vm="${VMS[$i]}" zone="${ZONES[$i]}"
    (
      st="$(gssh "$vm" "$zone" "curl -fsS http://127.0.0.1:18820/fabric/status; echo -n ' avail_mib='; free -m | awk '/^Mem:/{print \$7}'" 2>&1 || echo "ERR")"
      echo "$vm: $st" > "$tmpd/$i.txt"
    ) &
    pids+=($!)
  done
  for p in "${pids[@]}"; do wait "$p"; done
  for i in 0 1 2 3 4 5 6; do cat "$tmpd/$i.txt"; done
  rm -rf "$tmpd"
}

heal_all() {
  local pids=()
  for i in 0 1 2 3 4 5 6; do
    local vm="${VMS[$i]}" zone="${ZONES[$i]}"
    ( gssh "$vm" "$zone" "curl -fsS -X POST http://127.0.0.1:18820/fabric/heal >/dev/null" ) &
    pids+=($!)
  done
  for p in "${pids[@]}"; do wait "$p"; done
}

echo "=== 2. PHASE 1: 5-CONTINENT OMBG01 88-FRAME COALESCED DROID SWARM (220,000 FRAMES + 750 FORGED/REPLAYED 3XX STOPS) ==="
pids=()
tmp1="$(mktemp -d /tmp/r8_p1.XXXXXX)"
for idx in "${ACTIVE_IDXS[@]}"; do
  vm="${VMS[$idx]}"
  zone="${ZONES[$idx]}"
  (
    res="$(gssh "$vm" "$zone" "ST_HOST=127.0.0.1 ST_PORT=19120 D8_BATCHES=500 D8_SEQ0=1 D8_NEG=100 D8_REP=50 $RDIR/bench-droid-r8")"
    echo "$vm: $res" > "$tmp1/$idx.txt"
  ) &
  pids+=($!)
done
for p in "${pids[@]}"; do wait "$p"; done
for idx in "${ACTIVE_IDXS[@]}"; do cat "$tmp1/$idx.txt"; done
rm -rf "$tmp1"

heal_all
sleep 3
heal_all
sleep 2
poll_all "AFTER_PHASE_1_220K_OMBG01"

echo "=== 3. PHASE 2: CASCADING 2-CONTINENT PARTITION (ASIA JP + SOUTH AMERICA BR) + OMAE02 MERKLE-DELTA HEAL ==="
gssh "omega-exit-jp" "asia-northeast1-a" "curl -fsS -X POST 'http://127.0.0.1:18820/fabric/partition?drop=1'; echo"
gssh "omega-exit-br" "southamerica-east1-a" "curl -fsS -X POST 'http://127.0.0.1:18820/fabric/partition?drop=1'; echo"

pids=()
for idx in 0 3 5; do
  vm="${VMS[$idx]}" zone="${ZONES[$idx]}"
  ( gssh "$vm" "$zone" "ST_HOST=127.0.0.1 ST_PORT=19120 D8_BATCHES=50 D8_SEQ0=1000 D8_NEG=0 D8_REP=0 $RDIR/bench-droid-r8 >/dev/null" ) &
  pids+=($!)
done
( gssh "omega-exit-jp" "asia-northeast1-a" "ST_HOST=127.0.0.1 ST_PORT=19120 D8_BATCHES=40 D8_SEQ0=1000 D8_NEG=0 D8_REP=0 $RDIR/bench-droid-r8 >/dev/null" ) &
pids+=($!)
( gssh "omega-exit-br" "southamerica-east1-a" "ST_HOST=127.0.0.1 ST_PORT=19120 D8_BATCHES=30 D8_SEQ0=1000 D8_NEG=0 D8_REP=0 $RDIR/bench-droid-r8 >/dev/null" ) &
pids+=($!)
for p in "${pids[@]}"; do wait "$p"; done
sleep 2
poll_all "DURING_2CONT_PARTITION_JP_AND_BR"

echo "--- Stage 1 Heal: Unpartition Asia (omega-exit-jp drop=0) while BR stays partitioned ---"
gssh "omega-exit-jp" "asia-northeast1-a" "curl -fsS -X POST 'http://127.0.0.1:18820/fabric/partition?drop=0'; echo"
heal_all
sleep 3
poll_all "AFTER_STAGE1_HEAL_JP_REJOINED"

echo "--- Stage 2 Heal: Unpartition South America (omega-exit-br drop=0) -> 7/7 Full Convergence ---"
gssh "omega-exit-br" "southamerica-east1-a" "curl -fsS -X POST 'http://127.0.0.1:18820/fabric/partition?drop=0'; echo"
heal_all
sleep 3
heal_all
sleep 2
poll_all "AFTER_STAGE2_HEAL_7_OF_7_CONVERGED"

echo "=== 4. PHASE 3: BYZANTINE PEER QUARANTINE (5 FORGED OMBG01+301-STOP PACKETS CLAIMING rid=7) ==="
gssh "privacyvpn" "us-central1-c" "
  python3 -c '
import socket, struct
s = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
for k in range(5):
    pkt = bytearray(b\"OMBG\" + bytes(44))
    pkt[4] = 1
    pkt[5] = 7
    struct.pack_into(\"<H\", pkt, 6, 1)
    struct.pack_into(\"<HBB\", pkt, 32, 301, 2, 1)
    pkt[24] ^= 0xFF
    s.sendto(pkt, (\"10.128.0.2\", 19220))
'
  sleep 0.5
  echo -n 'US_AFTER_BYZ_QUARANTINE: '
  curl -fsS http://127.0.0.1:18820/fabric/status; echo
"

echo "=== ALL RUNG 8 LIVE 5-CONTINENT DROID FABRIC TESTS COMPLETE ==="
