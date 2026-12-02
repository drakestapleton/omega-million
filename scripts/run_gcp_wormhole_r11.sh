#!/usr/bin/env bash
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
# Rung 11 Pillars 1a & 3b: Live 7-Region Native W^X x86_64 Gene Compiler
#   + 5-Continent Native W^X x86_64 OMSK01 Skill DAG Federation
#   + 3-Platform Offline RFC 8032 Ed25519 Receipts + Mandatory 7/7 Teardown
# STRICT SAFETY: ZERO iptables edits, zero disruption to persistent 6-exit services.
set -euo pipefail

ACCT="dhgmonkey94@gmail.com"
PROJ="gen-lang-client-0956833976"
RDIR="/tmp/om-r11-mesh"
STAGE="/tmp/om-r11-stage/world-mesh"
DATA="/tmp/om-r10-stage/data"
RCPT="$STAGE/receipts"
mkdir -p "$RCPT"

WX_X86="$STAGE/wormhole-wx-x86-r11"
MESH_X86="$STAGE/wormhole-dag-mesh-r11-x86"
SIGN_X86="/tmp/om-r9-stage/omdn01-sign-x86"
LEDGER_MAC="/tmp/om-r9-stage/omega-credit-ledger-macos"
LEDGER_A64="/Users/drakestapleton/workspace/omega-droid-net/bin/omega-credit-ledger-a64linux"
SP2_FILE="$DATA/coevolved_256.sp2pack"
BAS_FILE="$DATA/basis_16.omb"
GEN_FILE="$DATA/heldout_genes.omz"

for f in "$WX_X86" "$MESH_X86" "$SIGN_X86" "$LEDGER_MAC" "$LEDGER_A64" "$SP2_FILE" "$BAS_FILE" "$GEN_FILE"; do
  if [ ! -e "$f" ]; then
    echo "FAIL: missing required artifact $f" >&2
    exit 1
  fi
done

VMS=(privacyvpn headscale-exit-or omega-exit-ca omega-exit-eu omega-exit-jp omega-exit-au omega-exit-br)
ZONES=(us-central1-c us-west1-b northamerica-northeast1-a europe-west4-a asia-northeast1-a australia-southeast1-a southamerica-east1-a)
IPS=(10.128.0.2 10.138.0.2 10.162.0.2 10.164.0.2 10.146.0.2 10.152.0.2 10.158.0.2)
SEEDS=(
  "1100000000000000000000000000000000000000000000000000000000000011"
  "2100000000000000000000000000000000000000000000000000000000000021"
  "3100000000000000000000000000000000000000000000000000000000000031"
  "4100000000000000000000000000000000000000000000000000000000000041"
  "5100000000000000000000000000000000000000000000000000000000000051"
  "6100000000000000000000000000000000000000000000000000000000000061"
  "7100000000000000000000000000000000000000000000000000000000000071"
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
  local tmpt="$(mktemp -d /tmp/r11_td.XXXXXX)"
  for i in 0 1 2 3 4 5 6; do
    local vm="${VMS[$i]}" zone="${ZONES[$i]}"
    local restore_cmd=""
    if [ "$i" -ge 1 ]; then
      restore_cmd="sudo sysctl -qw net.netfilter.nf_conntrack_max=7680 net.core.somaxconn=4096;"
    fi
    (
      out="$(gssh "$vm" "$zone" "
        pkill -x wm-dag-r11 2>/dev/null || true
        sleep 0.2
        $restore_cmd
        rm -rf $RDIR
        rem=\$(pgrep -x 'wm-dag-r11' | wc -l)
        rem_dir=\$(ls -d $RDIR 2>/dev/null | wc -l)
        if [ $i -ge 1 ]; then
          ct=\$(sysctl -n net.netfilter.nf_conntrack_max 2>/dev/null || echo na)
          sm=\$(sysctl -n net.core.somaxconn 2>/dev/null || echo na)
          svcs=\$(systemctl is-active omega-droid omega-exit omega-forge-mirror omega-wormhole 2>/dev/null | paste -sd, -)
          echo \"TEARDOWN $vm ($zone) REMAINING_TMP=\$((rem+rem_dir)) conntrack=\$ct somaxconn=\$sm svcs=\$svcs\"
        else
          avail=\$(free -m | awk '/^Mem:/{print \$7}')
          echo \"TEARDOWN $vm ($zone) REMAINING_TMP=\$((rem+rem_dir)) avail_mib=\$avail\"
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

echo "=== 1. DEPLOYING & RUNNING NATIVE W^X x86_64 GENE COMPILER ACROSS ALL 7 GCP REGIONS ==="
pids=()
tmp1="$(mktemp -d /tmp/r11_wx.XXXXXX)"
for i in 0 1 2 3 4 5 6; do
  vm="${VMS[$i]}" zone="${ZONES[$i]}"
  (
    gssh "$vm" "$zone" "pkill -x wm-dag-r11 2>/dev/null || true; rm -rf $RDIR && mkdir -p $RDIR"
    gscp "$WX_X86" "${vm}:${RDIR}/wormhole-wx-x86-r11" "$zone"
    gscp "$MESH_X86" "${vm}:${RDIR}/wm-dag-r11" "$zone"
    gscp "$SIGN_X86" "${vm}:${RDIR}/omdn01-sign" "$zone"
    gscp "$SP2_FILE" "${vm}:${RDIR}/coevolved_256.sp2pack" "$zone"
    gscp "$BAS_FILE" "${vm}:${RDIR}/basis_16.omb" "$zone"
    gscp "$GEN_FILE" "${vm}:${RDIR}/heldout_genes.omz" "$zone"
    out="$(gssh "$vm" "$zone" "
      chmod +x $RDIR/wormhole-wx-x86-r11 $RDIR/wm-dag-r11 $RDIR/omdn01-sign
      $RDIR/wormhole-wx-x86-r11 $RDIR/coevolved_256.sp2pack $RDIR/basis_16.omb $RDIR/heldout_genes.omz
    ")"
    echo "=== WX_X86 $vm ($zone) ===" > "$tmp1/$i.txt"
    echo "$out" >> "$tmp1/$i.txt"
  ) &
  pids+=($!)
done
for p in "${pids[@]}"; do wait "$p"; done
for i in 0 1 2 3 4 5 6; do cat "$tmp1/$i.txt"; done
rm -rf "$tmp1"

echo "=== 1b. UNFILTERED strace -f ZERO-FILE AUDIT ON LIVE x86_64 (privacyvpn) ==="
gssh "${VMS[0]}" "${ZONES[0]}" "
  if ! command -v strace >/dev/null 2>&1; then
    sudo apt-get update -qq && sudo apt-get install -y -qq strace >/dev/null
  fi
  strace -f -o $RDIR/wx_strace.log $RDIR/wormhole-wx-x86-r11 $RDIR/coevolved_256.sp2pack $RDIR/basis_16.omb $RDIR/heldout_genes.omz strace-bench
  python3 - <<'PY'
lines = open('$RDIR/wx_strace.log').read().splitlines()
in_win = False
counts = {k: 0 for k in ['openat','unlinkat','execve','fork','clone','memfd_create','ftruncate','mmap','close','mprotect']}
for ln in lines:
    if 'MARKER_ZERO_FILE_START' in ln:
        in_win = True; continue
    if 'MARKER_ZERO_FILE_END' in ln:
        in_win = False; break
    if not in_win:
        continue
    for k in counts:
        if f' {k}(' in ln or ln.startswith(f'{k}('):
            counts[k] += 1
print('STRACE_ZERO_FILE_WINDOW:', ' '.join(f'{k}={v}' for k, v in counts.items()))
assert counts['openat'] == 0 and counts['unlinkat'] == 0 and counts['execve'] == 0 and counts['fork'] == 0 and counts['clone'] == 0, counts
assert counts['memfd_create'] == 50 and counts['mprotect'] == 50, counts
PY
"

echo "=== 2. STARTING 7-REGION NATIVE W^X x86_64 OMSK01 SKILL DAG MESH (18840/19145/19240) ==="
pids=()
for i in 0 1 2 3 4 5 6; do
  vm="${VMS[$i]}" zone="${ZONES[$i]}"
  peers=""
  for j in 0 1 2 3 4 5 6; do
    if [ "$j" -ne "$i" ]; then
      [ -n "$peers" ] && peers="${peers},"
      peers="${peers}${IPS[$j]}:19240"
    fi
  done
  (
    gssh "$vm" "$zone" "
      MESH_RID=$i PORT=18840 MESH_GOSSIP_PORT=19240 ST_PORT=19145 MESH_PEERS='$peers' \
        SP2_PATH=$RDIR/coevolved_256.sp2pack BASIS_PATH=$RDIR/basis_16.omb \
        setsid -f $RDIR/wm-dag-r11 >$RDIR/mesh.log 2>&1 </dev/null
      sleep 0.4
      h=\$(curl -fsS http://127.0.0.1:18840/health)
      echo \"UP $vm rid=$i \$h\"
    "
  ) &
  pids+=($!)
done
for p in "${pids[@]}"; do wait "$p"; done

echo "=== 3. TELEPORTING 2,800 GENES (38 OMGW01) + 4 CANONICAL OMSK01 SKILL DAGs + 4/4 NEG CONTROLS ACROSS 5 CONTINENTS ==="
SLICE_IDXS=(0 3 4 5 6)
SLICE_START=(0 8 16 24 31)
SLICE_END=(8 16 24 31 38)
SKILL_FOR_K=(0 1 2 3 -1)
pids=()
tmp2="$(mktemp -d /tmp/r11_t2.XXXXXX)"
for k in 0 1 2 3 4; do
  idx="${SLICE_IDXS[$k]}"
  s0="${SLICE_START[$k]}"
  s1="${SLICE_END[$k]}"
  sid="${SKILL_FOR_K[$k]}"
  vm="${VMS[$idx]}" zone="${ZONES[$idx]}"
  (
    res="$(gssh "$vm" "$zone" "python3 - <<'PY'
import socket, struct, hmac, hashlib, time
GF_P = 0xffffffff00000001
GF_EPS = 0xffffffff
def gf_norm(x): return x - GF_P if x >= GF_P else x
def gf_add(a, b):
    aa, bb = gf_norm(a), gf_norm(b)
    s = (aa + bb) & 0xffffffffffffffff
    return gf_norm((s + GF_EPS) & 0xffffffffffffffff) if s < aa else gf_norm(s)
def mix64(a, b):
    z = (a ^ ((b + 0x9e3779b97f4a7c15) & 0xffffffffffffffff)) & 0xffffffffffffffff
    z = ((z ^ (z >> 30)) * 0xbf58476d1ce4e5b9) & 0xffffffffffffffff
    z = ((z ^ (z >> 27)) * 0x94d049bb133111eb) & 0xffffffffffffffff
    return (z ^ (z >> 31)) & 0xffffffffffffffff
def batch_root(pay):
    acc = 0
    for off in range(0, len(pay), 16):
        ch = pay[off:off+16].ljust(16, b'\\x00')
        w0, w1 = struct.unpack('<QQ', ch)
        acc = gf_add(acc, gf_norm(mix64(w0, w1)))
    return acc
def build_omgw(orig, gcnt, seq, pay, sec=b'million-users-challenge'):
    hdr = bytearray(32)
    hdr[0:4] = b'OMGW'; hdr[4] = 1; hdr[5] = orig & 15
    struct.pack_into('<HIHHQ', hdr, 6, gcnt, seq, 1, 0x603a, batch_root(pay))
    hdr[24:32] = hmac.new(sec, bytes(hdr[:24]), hashlib.sha256).digest()[:8]
    return bytes(hdr) + pay
def build_omsk(orig, sid, ncnt, seq, depth, cap, edges, gene_list, sec=b'million-users-challenge'):
    pay = bytearray()
    for u, v in edges:
        pay.append(u); pay.append(v)
    for g in gene_list:
        pay.extend(g)
    hdr = bytearray(32)
    hdr[0:4] = b'OMSK'; hdr[4] = 1; hdr[5] = orig & 15
    hdr[6] = sid; hdr[7] = ncnt
    struct.pack_into('<I', hdr, 8, seq)
    hdr[12] = depth; hdr[13] = cap; hdr[14] = len(edges); hdr[15] = 0
    struct.pack_into('<Q', hdr, 16, batch_root(bytes(pay)))
    hdr[24:32] = hmac.new(sec, bytes(hdr[:24]), hashlib.sha256).digest()[:8]
    return bytes(hdr) + bytes(pay)

gen = open('$RDIR/heldout_genes.omz', 'rb').read()
off = 16; genes = []
while off < len(gen) and len(genes) < 2800:
    h0 = gen[off]; m = h0 & 1; lc = h0 >> 1
    ln = 16 if m == 0 else (8 + gen[off+7] if lc == 127 else 24)
    genes.append(gen[off:off+ln]); off += ln
chunks = []; cur = bytearray(); gc = 0
for g in genes:
    if len(cur) + len(g) > 1408:
        chunks.append((gc, bytes(cur))); cur = bytearray(); gc = 0
    cur.extend(g); gc += 1
if gc: chunks.append((gc, bytes(cur)))

s = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
s.settimeout(3.0)
seq = 1
sent_g = 0
for ci in range($s0, $s1):
    gc, pay = chunks[ci]
    s.sendto(build_omgw($idx, gc, seq, pay), ('127.0.0.1', 19145))
    rc = struct.unpack_from('<H', s.recvfrom(64)[0], 4)[0]
    assert rc == 200, f'chunk {ci} rc={rc}'
    sent_g += gc; seq += 1
    time.sleep(0.02)

# Send assigned canonical OMSK01 Skill DAG (if sid >= 0)
skills = {
    0: (3, 3, [(0,1),(1,2)], genes[0:3]),
    1: (4, 3, [(0,1),(0,2),(1,3),(2,3)], genes[3:7]),
    2: (3, 3, [(0,1),(1,2)], genes[7:10]),
    3: (4, 3, [(0,2),(1,2),(2,3)], genes[10:14]),
}
sid = $sid
skill_rc = 0
if sid >= 0:
    nc, dp, eds, gl = skills[sid]
    s.sendto(build_omsk($idx, sid, nc, seq, dp, 1, eds, gl), ('127.0.0.1', 19145))
    skill_rc = struct.unpack_from('<H', s.recvfrom(64)[0], 4)[0]
    assert skill_rc == 200, f'skill {sid} rc={skill_rc}'
    seq += 1

# 4/4 Static DAG Negative Controls on every continent:
# 1) Cycle (u >= v: edge (1,0)) -> rc=84
s.sendto(build_omsk($idx, 0, 3, seq, 3, 1, [(0,1),(1,0)], genes[0:3]), ('127.0.0.1', 19145))
c84 = struct.unpack_from('<H', s.recvfrom(64)[0], 4)[0]
# 2) Depth > 8 -> rc=85
s.sendto(build_omsk($idx, 0, 3, seq+1, 9, 1, [(0,1),(1,2)], genes[0:3]), ('127.0.0.1', 19145))
c85 = struct.unpack_from('<H', s.recvfrom(64)[0], 4)[0]
# 3) Capability escalation (cap=2 > CAP_REG_ONLY) -> rc=86
s.sendto(build_omsk($idx, 0, 3, seq+2, 3, 2, [(0,1),(1,2)], genes[0:3]), ('127.0.0.1', 19145))
c86 = struct.unpack_from('<H', s.recvfrom(64)[0], 4)[0]
# 4) 1-bit tampered sub-gene (OMH08 poison) -> rc=89
bad_g = bytearray(genes[0]); bad_g[3] ^= 1
s.sendto(build_omsk($idx, 0, 3, seq+3, 3, 1, [(0,1),(1,2)], [bytes(bad_g), genes[1], genes[2]]), ('127.0.0.1', 19145))
c89 = struct.unpack_from('<H', s.recvfrom(64)[0], 4)[0]

assert (c84, c85, c86, c89) == (84, 85, 86, 89), f'neg fail: {(c84, c85, c86, c89)}'
print(f'T3_OK vm=$vm genes={sent_g} skill_id={sid} skill_rc={skill_rc} neg_84={c84} neg_85={c85} neg_86={c86} neg_89={c89}')
PY")"
    echo "$res" > "$tmp2/$k.txt"
  ) &
  pids+=($!)
done
for p in "${pids[@]}"; do wait "$p"; done
for k in 0 1 2 3 4; do cat "$tmp2/$k.txt"; done
rm -rf "$tmp2"

# OMAE03 heal across all 7 nodes
for round in 1 2; do
  pids=()
  for i in 0 1 2 3 4 5 6; do
    vm="${VMS[$i]}" zone="${ZONES[$i]}"
    ( gssh "$vm" "$zone" "curl -fsS -X POST http://127.0.0.1:18840/heal >/dev/null" ) &
    pids+=($!)
  done
  for p in "${pids[@]}"; do wait "$p"; done
  sleep 2
done

echo "--- 3b. Verifying 7/7 Bit-Identical exec_digest & dag_exec_digest (Native W^X x86_64) ---"
STATUS_FILE="$RCPT/r11_7region_status.txt"
: > "$STATUS_FILE"
pids=()
tmpst="$(mktemp -d /tmp/r11_st.XXXXXX)"
for i in 0 1 2 3 4 5 6; do
  vm="${VMS[$i]}" zone="${ZONES[$i]}"
  (
    st="$(gssh "$vm" "$zone" "curl -fsS http://127.0.0.1:18840/status")"
    echo "$vm: $st" > "$tmpst/$i.txt"
  ) &
  pids+=($!)
done
for p in "${pids[@]}"; do wait "$p"; done
for i in 0 1 2 3 4 5 6; do cat "$tmpst/$i.txt" | tee -a "$STATUS_FILE"; done
rm -rf "$tmpst"

python3 - "$STATUS_FILE" <<'PY'
import sys, json
lines = open(sys.argv[1]).read().splitlines()
assert len(lines) == 7
edigs, ddigs, groots, droots = set(), set(), set(), set()
for ln in lines:
    vm, js = ln.split(": ", 1)
    d = json.loads(js)
    assert d["batches"] == 38, f"{vm} batches={d['batches']}"
    assert d["genes"] == 2800, f"{vm} genes={d['genes']}"
    assert d["dags"] == 4, f"{vm} dags={d['dags']}"
    assert d["exec_digest"] == "0xdb8e60de94fbb2de", f"{vm} exec_digest={d['exec_digest']}"
    assert d["poison_exec"] == 0 and d["maps_rwx_count"] == 0, f"{vm} safety={d}"
    edigs.add(d["exec_digest"]); ddigs.add(d["dag_exec_digest"])
    groots.add(d["world_gene_root"]); droots.add(d["world_dag_root"])
assert len(edigs) == 1 and len(ddigs) == 1 and len(groots) == 1 and len(droots) == 1
print(f"R11_7REGION_PASS: 7/7 exec_digest={next(iter(edigs))} dag_exec_digest={next(iter(ddigs))} world_gene_root={next(iter(groots))} world_dag_root={next(iter(droots))} maps_rwx_count=0 poison_exec=0")
PY

echo "=== 4. MINTING 7 LIVE ED25519 OMDN01 RECEIPTS & 3-PLATFORM OFFLINE VERIFICATION ==="
RECEIPT_LOG="$RCPT/omdn01_r11_7region.log"
: > "$RECEIPT_LOG"
pids=()
tmpr="$(mktemp -d /tmp/r11_rcpt.XXXXXX)"
for i in 0 1 2 3 4 5 6; do
  vm="${VMS[$i]}" zone="${ZONES[$i]}" seed="${SEEDS[$i]}"
  (
    line="$(gssh "$vm" "$zone" "
      st=\$(curl -fsS http://127.0.0.1:18840/status)
      ed=\$(echo \"\$st\" | python3 -c 'import sys,json; print(json.load(sys.stdin)[\"exec_digest\"])')
      dd=\$(echo \"\$st\" | python3 -c 'import sys,json; print(json.load(sys.stdin)[\"dag_exec_digest\"])')
      gr=\$(echo \"\$st\" | python3 -c 'import sys,json; print(json.load(sys.stdin)[\"world_gene_root\"])')
      dr=\$(echo \"\$st\" | python3 -c 'import sys,json; print(json.load(sys.stdin)[\"world_dag_root\"])')
      $RDIR/omdn01-sign $seed \"region=$zone|vm=$vm|rid=$i|genes=2800|dags=4|exec_digest=\$ed|dag_exec_digest=\$dd|world_gene_root=\$gr|world_dag_root=\$dr|trit=1\"
    ")"
    echo "$line" > "$tmpr/$i.line"
  ) &
  pids+=($!)
done
for p in "${pids[@]}"; do wait "$p"; done
for i in 0 1 2 3 4 5 6; do cat "$tmpr/$i.line" >> "$RECEIPT_LOG"; done
rm -rf "$tmpr"
cat "$RECEIPT_LOG"

TAMPER_LOG="$RCPT/omdn01_r11_7region_tampered.log"
python3 - "$RECEIPT_LOG" "$TAMPER_LOG" <<'PY'
import sys
lines = open(sys.argv[1]).read().splitlines()
l0 = lines[0]
lines[0] = l0[:-1] + ("1" if l0[-1] == "0" else "0")
open(sys.argv[2], "w").write("\n".join(lines) + "\n")
PY

echo "--- 4a. MacBook (a64macos) ---"
"$LEDGER_MAC" verify "$RECEIPT_LOG"
set +e; "$LEDGER_MAC" verify "$TAMPER_LOG"; echo "MACBOOK_TAMPER_RC=$?"; set -e

echo "--- 4b. DGX Spark (a64linux) ---"
scp -o ConnectTimeout=8 -q "$LEDGER_A64" "$RECEIPT_LOG" "$TAMPER_LOG" spark:~/work/om-r11-stage/world-mesh/
ssh -o ConnectTimeout=8 spark '
  chmod +x ~/work/om-r11-stage/world-mesh/omega-credit-ledger-a64linux
  ~/work/om-r11-stage/world-mesh/omega-credit-ledger-a64linux verify ~/work/om-r11-stage/world-mesh/omdn01_r11_7region.log
  set +e
  ~/work/om-r11-stage/world-mesh/omega-credit-ledger-a64linux verify ~/work/om-r11-stage/world-mesh/omdn01_r11_7region_tampered.log
  echo "SPARK_TAMPER_RC=$?"
'

echo "--- 4c. Raspberry Pi 5 hub (a64linux) ---"
scp -o ConnectTimeout=8 -q "$LEDGER_A64" "$RECEIPT_LOG" "$TAMPER_LOG" hub:/tmp/
ssh -o ConnectTimeout=8 hub '
  chmod +x /tmp/omega-credit-ledger-a64linux
  /tmp/omega-credit-ledger-a64linux verify /tmp/omdn01_r11_7region.log
  set +e
  /tmp/omega-credit-ledger-a64linux verify /tmp/omdn01_r11_7region_tampered.log
  echo "PI5_TAMPER_RC=$?"
  rm -f /tmp/omega-credit-ledger-a64linux /tmp/omdn01_r11_7region.log /tmp/omdn01_r11_7region_tampered.log
'

echo "=== ALL RUNG 11 LIVE 7-REGION CROSS-ISA W^X & OMSK01 DAG TESTS COMPLETE ==="
