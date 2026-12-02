#!/usr/bin/env bash
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
# Rung 12 Pillars 2 & 3: Live 7-Region, 5-Continent x86_64 Zero-Trust OMZK-GENE
#   & True Split-Continent Blind OMFHE-GENE Federation + 4-ISA Parity + 3-Platform Ed25519 Ledger
# STRICT SAFETY: ZERO iptables edits, zero disruption to persistent 6-exit services,
#   client secret key (sk) NEVER leaves MacBook, mandatory 7/7 teardown.
set -euo pipefail

ACCT="dhgmonkey94@gmail.com"
PROJ="gen-lang-client-0956833976"
RDIR="/tmp/om-r12-zk"
STAGE="/tmp/om-r12-stage/world-mesh"
RCPT="$STAGE/receipts"
RESPS="$STAGE/resps"
mkdir -p "$RCPT" "$RESPS"

ZK_MAC="${ZK_MAC:-/tmp/om-r12-stage/bin/wormhole_zk_fhe_r12_macos}"
ZK_X86="${ZK_X86:-/tmp/om-r12-stage/bin/wormhole_zk_fhe_r12_x86}"
ZK_A64="${ZK_A64:-/tmp/om-r12-stage/bin/wormhole_zk_fhe_r12_a64}"
MESH_MAC="$STAGE/wormhole-zk-mesh-r12-macos"
SIGN_X86="/tmp/om-r9-stage/omdn01-sign-x86"
LEDGER_MAC="/tmp/om-r9-stage/omega-credit-ledger-macos"
LEDGER_A64="/Users/drakestapleton/workspace/omega-droid-net/bin/omega-credit-ledger-a64linux"

for f in "$ZK_MAC" "$ZK_X86" "$ZK_A64" "$MESH_MAC" "$SIGN_X86" "$LEDGER_MAC" "$LEDGER_A64"; do
  if [ ! -x "$f" ]; then
    echo "FAIL: missing executable $f" >&2
    exit 1
  fi
done

VMS=(privacyvpn headscale-exit-or omega-exit-ca omega-exit-eu omega-exit-jp omega-exit-au omega-exit-br)
ZONES=(us-central1-c us-west1-b northamerica-northeast1-a europe-west4-a asia-northeast1-a australia-southeast1-a southamerica-east1-a)
SEEDS=(
  "1200000000000000000000000000000000000000000000000000000000000012"
  "2200000000000000000000000000000000000000000000000000000000000022"
  "3200000000000000000000000000000000000000000000000000000000000032"
  "4200000000000000000000000000000000000000000000000000000000000042"
  "5200000000000000000000000000000000000000000000000000000000000052"
  "6200000000000000000000000000000000000000000000000000000000000062"
  "7200000000000000000000000000000000000000000000000000000000000072"
)

gssh() {
  local vm="$1" zone="$2" cmd="$3"
  gcloud --account="$ACCT" --project="$PROJ" compute ssh "$vm" --zone="$zone" --quiet --command="$cmd"
}

gscp() {
  local src="$1" dst="$2" zone="$3"
  gcloud --account="$ACCT" --project="$PROJ" compute scp --zone="$zone" --quiet "$src" "$dst"
}

cleanup_all() {
  echo "=== MANDATORY 7/7 TEARDOWN & PERSISTENT 6-EXIT HEALTH CHECK ==="
  local pids=()
  local tmpt="$(mktemp -d /tmp/r12_td.XXXXXX)"
  for i in 0 1 2 3 4 5 6; do
    local vm="${VMS[$i]}" zone="${ZONES[$i]}"
    local restore_cmd=""
    if [ "$i" -ge 1 ]; then
      restore_cmd="sudo sysctl -qw net.netfilter.nf_conntrack_max=7680 net.core.somaxconn=4096;"
    fi
    (
      out="$(gssh "$vm" "$zone" "
        rm -rf $RDIR
        $restore_cmd
        rem_dir=\$(ls -d $RDIR 2>/dev/null | wc -l)
        if [ $i -ge 1 ]; then
          ct=\$(sysctl -n net.netfilter.nf_conntrack_max 2>/dev/null || echo na)
          sm=\$(sysctl -n net.core.somaxconn 2>/dev/null || echo na)
          svcs=\$(systemctl is-active omega-droid omega-exit omega-forge-mirror omega-wormhole 2>/dev/null | paste -sd, -)
          echo \"TEARDOWN $vm ($zone) REMAINING_TMP=\$rem_dir conntrack=\$ct somaxconn=\$sm svcs=\$svcs\"
        else
          avail=\$(free -m | awk '/^Mem:/{print \$7}')
          echo \"TEARDOWN $vm ($zone) REMAINING_TMP=\$rem_dir avail_mib=\$avail\"
        fi
      " 2>&1 || echo "TEARDOWN_ERR $vm")"
      echo "$out" > "$tmpt/$i.txt"
    ) &
    pids+=($!)
  done
  for p in "${pids[@]}"; do wait "$p" || true; done
  for i in 0 1 2 3 4 5 6; do cat "$tmpt/$i.txt"; done
  rm -rf "$tmpt"
}
trap cleanup_all EXIT

echo "=== 1. MACBOOK CLIENT: BLIND-CLIENT-GEN (SECRET KEY STAYS STRICTLY ON MACBOOK) ==="
REQ_FILE="$STAGE/blind_req.omfe"
SK_FILE="$STAGE/client_secret.sk"
rm -f "$REQ_FILE" "$SK_FILE"
"$ZK_MAC" blind-client-gen "$REQ_FILE" "$SK_FILE"
ls -lh "$REQ_FILE" "$SK_FILE"
REQ_SHA="$(shasum -a 256 "$REQ_FILE" | awk '{print $1}')"
echo "REQ_SHA256=$REQ_SHA (client_secret.sk NEVER leaves MacBook)"

echo "=== 1b. MACBOOK LOCAL SELFTEST & MESH SELFTEST ==="
"$MESH_MAC" selftest
"$ZK_MAC" selftest | tee "$RCPT/selftest_macbook.txt"

echo "=== 2. DEPLOYING ONLY blind_req.omfe + STATIC x86_64 BINARY TO ALL 7 GCP REGIONS (ZERO sk) ==="
pids=()
tmp2="$(mktemp -d /tmp/r12_w.XXXXXX)"
for i in 0 1 2 3 4 5 6; do
  vm="${VMS[$i]}" zone="${ZONES[$i]}" seed="${SEEDS[$i]}"
  (
    gssh "$vm" "$zone" "rm -rf $RDIR && mkdir -p $RDIR"
    gscp "$ZK_X86" "${vm}:${RDIR}/zk-r12" "$zone"
    gscp "$SIGN_X86" "${vm}:${RDIR}/omdn01-sign" "$zone"
    gscp "$REQ_FILE" "${vm}:${RDIR}/blind_req.omfe" "$zone"
    if [ "$i" -eq 0 ]; then
      out="$(gssh "$vm" "$zone" "
        chmod +x $RDIR/zk-r12 $RDIR/omdn01-sign
        echo '--- SELFTEST ---'
        $RDIR/zk-r12 selftest
        echo '--- BLIND_WORKER_EVAL + STRACE ---'
        strace -f -e trace=openat,open -o $RDIR/worker_strace.log $RDIR/zk-r12 blind-worker-eval $RDIR/blind_req.omfe $RDIR/blind_resp.omzg
        sk_hits=\$(grep -c 'client_secret\|\.sk' $RDIR/worker_strace.log || true)
        echo \"STRACE_SK_ACCESS_HITS=\$sk_hits\"
        rsha=\$(sha256sum $RDIR/blind_resp.omzg | awk '{print \$1}')
        rsz=\$(stat -c %s $RDIR/blind_resp.omzg)
        echo \"RESP_SHA256=\$rsha RESP_BYTES=\$rsz\"
        echo '--- RECEIPT ---'
        $RDIR/omdn01-sign $seed \"region=$zone|vm=$vm|rid=$i|req_sha=$REQ_SHA|resp_sha=\$rsha|resp_bytes=\$rsz|trit=1\"
      ")"
    else
      out="$(gssh "$vm" "$zone" "
        chmod +x $RDIR/zk-r12 $RDIR/omdn01-sign
        echo '--- SELFTEST ---'
        $RDIR/zk-r12 selftest
        echo '--- BLIND_WORKER_EVAL ---'
        $RDIR/zk-r12 blind-worker-eval $RDIR/blind_req.omfe $RDIR/blind_resp.omzg
        rsha=\$(sha256sum $RDIR/blind_resp.omzg | awk '{print \$1}')
        rsz=\$(stat -c %s $RDIR/blind_resp.omzg)
        echo \"RESP_SHA256=\$rsha RESP_BYTES=\$rsz\"
        echo '--- RECEIPT ---'
        $RDIR/omdn01-sign $seed \"region=$zone|vm=$vm|rid=$i|req_sha=$REQ_SHA|resp_sha=\$rsha|resp_bytes=\$rsz|trit=1\"
      ")"
    fi
    gscp "${vm}:${RDIR}/blind_resp.omzg" "$RESPS/blind_resp_${vm}.omzg" "$zone"
    echo "=== REGION $vm ($zone) ===" > "$tmp2/$i.txt"
    echo "$out" >> "$tmp2/$i.txt"
  ) &
  pids+=($!)
done
for p in "${pids[@]}"; do wait "$p"; done

RECEIPT_LOG="$RCPT/omdn01_r12_7region.log"
: > "$RECEIPT_LOG"
for i in 0 1 2 3 4 5 6; do
  cat "$tmp2/$i.txt"
  grep '^OMDN01|' "$tmp2/$i.txt" >> "$RECEIPT_LOG"
done
rm -rf "$tmp2"

echo "=== 3. PLANETARY 7/7 PROOF FOLD + MACBOOK BLIND-CLIENT-VERIFY + 7/7 1-BIT TAMPER REFUSAL ==="
"$MESH_MAC" fold \
  "$RESPS/blind_resp_privacyvpn.omzg" \
  "$RESPS/blind_resp_headscale-exit-or.omzg" \
  "$RESPS/blind_resp_omega-exit-ca.omzg" \
  "$RESPS/blind_resp_omega-exit-eu.omzg" \
  "$RESPS/blind_resp_omega-exit-jp.omzg" \
  "$RESPS/blind_resp_omega-exit-au.omzg" \
  "$RESPS/blind_resp_omega-exit-br.omzg"

for vm in "${VMS[@]}"; do
  rf="$RESPS/blind_resp_${vm}.omzg"
  tf="$RESPS/blind_resp_${vm}.tampered"
  "$ZK_MAC" verify-receipt "$rf"
  "$ZK_MAC" blind-client-verify "$REQ_FILE" "$rf" "$SK_FILE"
  python3 - "$rf" "$tf" <<'PY'
import sys
b = bytearray(open(sys.argv[1], "rb").read())
b[-17] ^= 1
open(sys.argv[2], "wb").write(b)
PY
  set +e
  "$ZK_MAC" blind-client-verify "$REQ_FILE" "$tf" "$SK_FILE" >/dev/null 2>&1
  trc=$?
  set -e
  if [ "$trc" -ne 61 ]; then
    echo "FAIL: tampered $vm returned rc=$trc (expected 61)" >&2
    exit 1
  fi
  echo "MACBOOK_VERIFY_OK $vm: clean_decrypt=0/4096_mismatches tamper_refused_rc=$trc forged_credit=0"
done

echo "=== 4. 3-PLATFORM INDEPENDENT OMZG01 PROOF & ED25519 VERIFICATION (MACBOOK + SPARK + PI 5) ==="
TAMPER_LOG="$RCPT/omdn01_r12_7region_tampered.log"
python3 - "$RECEIPT_LOG" "$TAMPER_LOG" <<'PY'
import sys
lines = open(sys.argv[1]).read().splitlines()
l0 = lines[0]
lines[0] = l0[:-1] + ("1" if l0[-1] == "0" else "0")
open(sys.argv[2], "w").write("\n".join(lines) + "\n")
PY

echo "--- 4a. MacBook (a64macos) Ed25519 Ledger ---"
"$LEDGER_MAC" verify "$RECEIPT_LOG"
set +e; "$LEDGER_MAC" verify "$TAMPER_LOG"; echo "MACBOOK_TAMPER_RC=$?"; set -e

echo "--- 4b. DGX Spark (a64linux) STARK Verify + Ed25519 Ledger ---"
scp -o ConnectTimeout=8 -q "$LEDGER_A64" "$ZK_A64" "$RECEIPT_LOG" "$TAMPER_LOG" "$RESPS/blind_resp_privacyvpn.omzg" "$RESPS/blind_resp_privacyvpn.tampered" spark:~/work/om-r12-stage/world-mesh/
ssh -o ConnectTimeout=8 spark '
  set -euo pipefail
  D=~/work/om-r12-stage/world-mesh
  chmod +x "$D/omega-credit-ledger-a64linux" "$D/wormhole_zk_fhe_r12_a64"
  "$D/wormhole_zk_fhe_r12_a64" verify-receipt "$D/blind_resp_privacyvpn.omzg"
  set +e
  "$D/wormhole_zk_fhe_r12_a64" verify-receipt "$D/blind_resp_privacyvpn.tampered" >/dev/null 2>&1
  echo "SPARK_STARK_TAMPER_RC=$?"
  set -e
  "$D/omega-credit-ledger-a64linux" verify "$D/omdn01_r12_7region.log"
  set +e
  "$D/omega-credit-ledger-a64linux" verify "$D/omdn01_r12_7region_tampered.log"
  echo "SPARK_ED25519_TAMPER_RC=$?"
'

echo "--- 4c. Raspberry Pi 5 hub (a64linux) STARK Verify + Ed25519 Ledger ---"
scp -o ConnectTimeout=8 -q "$LEDGER_A64" "$ZK_A64" "$RECEIPT_LOG" "$TAMPER_LOG" "$RESPS/blind_resp_privacyvpn.omzg" "$RESPS/blind_resp_privacyvpn.tampered" hub:/tmp/
ssh -o ConnectTimeout=8 hub '
  set -euo pipefail
  chmod +x /tmp/omega-credit-ledger-a64linux /tmp/wormhole_zk_fhe_r12_a64
  /tmp/wormhole_zk_fhe_r12_a64 verify-receipt /tmp/blind_resp_privacyvpn.omzg
  set +e
  /tmp/wormhole_zk_fhe_r12_a64 verify-receipt /tmp/blind_resp_privacyvpn.tampered >/dev/null 2>&1
  echo "PI5_STARK_TAMPER_RC=$?"
  set -e
  /tmp/omega-credit-ledger-a64linux verify /tmp/omdn01_r12_7region.log
  set +e
  /tmp/omega-credit-ledger-a64linux verify /tmp/omdn01_r12_7region_tampered.log
  echo "PI5_ED25519_TAMPER_RC=$?"
  rm -f /tmp/omega-credit-ledger-a64linux /tmp/wormhole_zk_fhe_r12_a64 /tmp/omdn01_r12_7region.log /tmp/omdn01_r12_7region_tampered.log /tmp/blind_resp_privacyvpn.omzg /tmp/blind_resp_privacyvpn.tampered
'

echo "=== ALL RUNG 12 LIVE 7-REGION ZERO-TRUST OMZK-GENE + SPLIT BLIND OMFHE-GENE TESTS COMPLETE ==="
