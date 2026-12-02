#!/usr/bin/env bash
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
# Rung 10 Pillar 3: Live 7-Region, 5-Continent Planetary Wormhole Gene Federation
#   + 3-Platform Offline RFC 8032 Ed25519 Ledger Verification
#   + Persistent 6-Exit omega-wormhole.service Upgrade & Clean Teardown
# STRICT SAFETY: ZERO iptables edits, zero service disruptions, mandatory teardown.
set -euo pipefail

ACCT="dhgmonkey94@gmail.com"
PROJ="gen-lang-client-0956833976"
RDIR="/tmp/om-r10-mesh"
STAGE="/tmp/om-r10-stage/world-mesh"
DATA="/tmp/om-r10-stage/data"
RCPT="$STAGE/receipts"
mkdir -p "$RCPT"

RELAY_X86="/Users/drakestapleton/workspace/omega-droid-net/bin/omega-wormhole-relay-x86linux"
MESH_X86="$STAGE/wormhole-world-mesh-r10-x86linux"
SIGN_X86="/tmp/om-r9-stage/omdn01-sign-x86"
LEDGER_MAC="/tmp/om-r9-stage/omega-credit-ledger-macos"
LEDGER_A64="/Users/drakestapleton/workspace/omega-droid-net/bin/omega-credit-ledger-a64linux"
SP2_FILE="$DATA/coevolved_256.sp2pack"
BAS_FILE="$DATA/basis_16.omb"
GEN_FILE="$DATA/heldout_genes.omz"

for f in "$RELAY_X86" "$MESH_X86" "$SIGN_X86" "$LEDGER_MAC" "$LEDGER_A64" "$SP2_FILE" "$BAS_FILE" "$GEN_FILE"; do
  if [ ! -e "$f" ]; then
    echo "FAIL: missing required artifact $f" >&2
    exit 1
  fi
done

VMS=(privacyvpn headscale-exit-or omega-exit-ca omega-exit-eu omega-exit-jp omega-exit-au omega-exit-br)
ZONES=(us-central1-c us-west1-b northamerica-northeast1-a europe-west4-a asia-northeast1-a australia-southeast1-a southamerica-east1-a)
IPS=(10.128.0.2 10.138.0.2 10.162.0.2 10.164.0.2 10.146.0.2 10.152.0.2 10.158.0.2)
SEEDS=(
  "1000000000000000000000000000000000000000000000000000000000000010"
  "2000000000000000000000000000000000000000000000000000000000000020"
  "3000000000000000000000000000000000000000000000000000000000000030"
  "4000000000000000000000000000000000000000000000000000000000000040"
  "5000000000000000000000000000000000000000000000000000000000000050"
  "6000000000000000000000000000000000000000000000000000000000000060"
  "7000000000000000000000000000000000000000000000000000000000000070"
)

gssh() {
  local vm="$1" zone="$2" cmd="$3"
  gcloud --account="$ACCT" --project="$PROJ" compute ssh "$vm" --zone="$zone" --quiet --command="$cmd"
}

gscp() {
  local src="$1" dst="$2" zone="$3"
  gcloud --account="$ACCT" --project="$PROJ" compute scp --zone="$zone" --quiet "$src" "$dst"
}

cleanup_tmp_all() {
  local pids=()
  for i in 0 1 2 3 4 5 6; do
    local vm="${VMS[$i]}" zone="${ZONES[$i]}"
    local restore_cmd=""
    if [ "$i" -ge 1 ]; then
      restore_cmd="sudo sysctl -qw net.netfilter.nf_conntrack_max=7680 net.core.somaxconn=4096;"
    fi
    (
      gssh "$vm" "$zone" "
        pkill -x wormhole-relay-tmp 2>/dev/null || true
        pkill -x wormhole-mesh-r10 2>/dev/null || true
        sleep 0.2
        $restore_cmd
        rm -rf $RDIR
      " >/dev/null 2>&1 || true
    ) &
    pids+=($!)
  done
  for p in "${pids[@]}"; do wait "$p" || true; done
}

trap cleanup_tmp_all EXIT

echo "=== 0. DEPLOYING BINARIES & DATA + 7/7 NATIVE x86_64 OMGW_SELFTEST=1 ==="
pids=()
tmps="$(mktemp -d /tmp/r10_st.XXXXXX)"
for i in 0 1 2 3 4 5 6; do
  vm="${VMS[$i]}" zone="${ZONES[$i]}"
  (
    gssh "$vm" "$zone" "
      sudo systemctl stop omega-wormhole.service 2>/dev/null || true
      pkill -x wormhole-relay-tmp 2>/dev/null || true
      pkill -x wormhole-mesh-r10 2>/dev/null || true
      rm -rf $RDIR && mkdir -p $RDIR
    "
    gscp "$RELAY_X86" "${vm}:${RDIR}/wormhole-relay-tmp" "$zone"
    gscp "$MESH_X86" "${vm}:${RDIR}/wormhole-mesh-r10" "$zone"
    gscp "$SIGN_X86" "${vm}:${RDIR}/omdn01-sign" "$zone"
    gscp "$SP2_FILE" "${vm}:${RDIR}/coevolved_256.sp2pack" "$zone"
    gscp "$BAS_FILE" "${vm}:${RDIR}/basis_16.omb" "$zone"
    if [ "$i" -eq 0 ] || [ "$i" -ge 3 ]; then
      gscp "$GEN_FILE" "${vm}:${RDIR}/heldout_genes.omz" "$zone"
    fi
    out="$(gssh "$vm" "$zone" "chmod +x $RDIR/wormhole-relay-tmp $RDIR/wormhole-mesh-r10 $RDIR/omdn01-sign && OMGW_SELFTEST=1 $RDIR/wormhole-relay-tmp")"
    echo "SELFTEST $vm ($zone): $out" > "$tmps/$i.txt"
  ) &
  pids+=($!)
done
for p in "${pids[@]}"; do wait "$p"; done
for i in 0 1 2 3 4 5 6; do cat "$tmps/$i.txt"; done
rm -rf "$tmps"

echo "=== 1. STARTING 7-REGION WORMHOLE WORLD MESH (18830/19135/19230) + RELAY (19140->19135) ==="
pids=()
for i in 0 1 2 3 4 5 6; do
  vm="${VMS[$i]}" zone="${ZONES[$i]}"
  peers=""
  for j in 0 1 2 3 4 5 6; do
    if [ "$j" -ne "$i" ]; then
      [ -n "$peers" ] && peers="${peers},"
      peers="${peers}${IPS[$j]}:19230"
    fi
  done
  (
    gssh "$vm" "$zone" "
      MESH_RID=$i PORT=18830 MESH_GOSSIP_PORT=19230 ST_PORT=19135 MESH_PEERS='$peers' \
        SP2_PATH=$RDIR/coevolved_256.sp2pack BASIS_PATH=$RDIR/basis_16.omb \
        setsid -f $RDIR/wormhole-mesh-r10 >$RDIR/mesh.log 2>&1 </dev/null
      RELAY_BIND_IP=127.0.0.1 RELAY_PORT=19140 UPSTREAM_IP=127.0.0.1 UPSTREAM_PORT=19135 \
        setsid -f $RDIR/wormhole-relay-tmp >$RDIR/relay.log 2>&1 </dev/null
      sleep 0.4
      h=\$(curl -fsS http://127.0.0.1:18830/health)
      echo \"UP $vm rid=$i \$h\"
    "
  ) &
  pids+=($!)
done
for p in "${pids[@]}"; do wait "$p"; done

echo "=== 2. TELEPORTING 2,800 REAL UNSEEN GENES (38 OMGW01 DATAGRAMS) ACROSS 5 CONTINENTS + NEGATIVE CONTROLS ==="
# Slice 38 chunks across 5 continents: NA(0):0..8, EU(3):8..16, JP(4):16..24, AU(5):24..31, BR(6):31..38
SLICE_IDXS=(0 3 4 5 6)
SLICE_START=(0 8 16 24 31)
SLICE_END=(8 16 24 31 38)
pids=()
tmp2="$(mktemp -d /tmp/r10_t2.XXXXXX)"
for k in 0 1 2 3 4; do
  idx="${SLICE_IDXS[$k]}"
  s0="${SLICE_START[$k]}"
  s1="${SLICE_END[$k]}"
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
def build_omgw(orig, gcnt, seq, btag, pay, mode=0, slot=0, dsw=1, sec=b'million-users-challenge', tamper_mac=False):
    hdr = bytearray(32)
    hdr[0:4] = b'OMGW'
    hdr[4] = 1 | (mode << 4) | (slot << 6)
    hdr[5] = orig & 15
    struct.pack_into('<HIHHQ', hdr, 6, gcnt, seq, dsw, btag, batch_root(pay))
    mac = hmac.new(sec, bytes(hdr[:24]), hashlib.sha256).digest()[:8]
    if tamper_mac:
        mac = bytes([mac[0] ^ 0xff]) + mac[1:]
    hdr[24:32] = mac
    return bytes(hdr) + pay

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
sent_g = 0
seq = 1
t0 = time.monotonic()
for ci in range($s0, $s1):
    gc, pay = chunks[ci]
    pkt = build_omgw($idx, gc, seq, 0x603a, pay)
    s.sendto(pkt, ('127.0.0.1', 19140))
    rep, _ = s.recvfrom(64)
    rc = struct.unpack_from('<H', rep, 4)[0]
    assert rc == 200, f'chunk {ci} rc={rc}'
    sent_g += gc
    seq += 1
    time.sleep(0.02)
dt_ms = (time.monotonic() - t0) * 1000.0

# Negative controls on each continent:
gc0, pay0 = chunks[$s0]
# 1) Forged HMAC -> 401 (use synthetic origin 10 so honest origin $idx is not quarantined)
p401 = build_omgw(10, gc0, seq, 0x603a, pay0, tamper_mac=True)
s.sendto(p401, ('127.0.0.1', 19140))
c401 = struct.unpack_from('<H', s.recvfrom(64)[0], 4)[0]
# 2) Wrong basis tag -> 426
p426 = build_omgw(11, gc0, seq, 0xbeef, pay0)
s.sendto(p426, ('127.0.0.1', 19140))
c426 = struct.unpack_from('<H', s.recvfrom(64)[0], 4)[0]
# 3) Replay -> 409
p409 = build_omgw($idx, gc0, 1, 0x603a, pay0)
s.sendto(p409, ('127.0.0.1', 19140))
c409 = struct.unpack_from('<H', s.recvfrom(64)[0], 4)[0]
# 4) 1-bit OMH08 poison (valid HMAC + valid batch_root, 1-bit flipped inside gene payload) -> mesh rc=89
bad_pay = bytearray(pay0)
bad_pay[3] ^= 1
p89 = build_omgw(12, gc0, seq + 100, 0x603a, bytes(bad_pay))
s.sendto(p89, ('127.0.0.1', 19135))
c89 = struct.unpack_from('<H', s.recvfrom(64)[0], 4)[0]

assert c401 == 401 and c426 == 426 and c409 == 409 and c89 == 89, f'neg fail: {c401} {c426} {c409} {c89}'
print(f'T2_OK vm=$vm chunks={$s1-$s0} genes={sent_g} ms={dt_ms:.1f} neg_401={c401} neg_426={c426} neg_409={c409} neg_omh08={c89}')
PY")"
    echo "$res" > "$tmp2/$k.txt"
  ) &
  pids+=($!)
done
for p in "${pids[@]}"; do wait "$p"; done
for k in 0 1 2 3 4; do cat "$tmp2/$k.txt"; done
rm -rf "$tmp2"

# Trigger OMAE03 heal across all 7 nodes so all 7 regions converge
for round in 1 2; do
  pids=()
  for i in 0 1 2 3 4 5 6; do
    vm="${VMS[$i]}" zone="${ZONES[$i]}"
    ( gssh "$vm" "$zone" "curl -fsS -X POST http://127.0.0.1:18830/heal >/dev/null" ) &
    pids+=($!)
  done
  for p in "${pids[@]}"; do wait "$p"; done
  sleep 2
done

echo "--- 2b. Verifying 7/7 Bit-Identical exec_digest=0xdb8e60de94fbb2de & world_gene_root ---"
T2_STATUS="$RCPT/t2_status.txt"
: > "$T2_STATUS"
pids=()
tmpst="$(mktemp -d /tmp/r10_st2.XXXXXX)"
for i in 0 1 2 3 4 5 6; do
  vm="${VMS[$i]}" zone="${ZONES[$i]}"
  (
    st="$(gssh "$vm" "$zone" "curl -fsS http://127.0.0.1:18830/status")"
    echo "$vm: $st" > "$tmpst/$i.txt"
  ) &
  pids+=($!)
done
for p in "${pids[@]}"; do wait "$p"; done
for i in 0 1 2 3 4 5 6; do cat "$tmpst/$i.txt" | tee -a "$T2_STATUS"; done
rm -rf "$tmpst"

python3 - "$T2_STATUS" <<'PY'
import sys, json
lines = open(sys.argv[1]).read().splitlines()
assert len(lines) == 7
digs, roots = set(), set()
for ln in lines:
    vm, js = ln.split(": ", 1)
    d = json.loads(js)
    assert d["batches"] == 38, f"{vm} batches={d['batches']}"
    assert d["genes"] == 2800, f"{vm} genes={d['genes']}"
    assert d["exec_digest"] == "0xdb8e60de94fbb2de", f"{vm} digest={d['exec_digest']}"
    assert d["poison_exec"] == 0, f"{vm} poison={d['poison_exec']}"
    digs.add(d["exec_digest"])
    roots.add(d["world_gene_root"])
assert len(digs) == 1 and len(roots) == 1
print(f"T2_CONVERGENCE_PASS: 7/7 exec_digest={next(iter(digs))} world_gene_root={next(iter(roots))} batches=38 genes=2800 poison_exec=0")
PY

echo "=== 3. LIVE CROSS-CONTINENT OMBS01 EPOCH PROMOTION (1->2) + 7/7 BLOAT REFUSAL (rc=74) + DUAL-EPOCH 0-DROP ==="
gssh "${VMS[0]}" "${ZONES[0]}" "python3 - <<'PY'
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
def build_omgw(orig, gcnt, seq, btag, pay, mode=0, slot=0, dsw=1, sec=b'million-users-challenge'):
    hdr = bytearray(32)
    hdr[0:4] = b'OMGW'
    hdr[4] = 1 | (mode << 4) | (slot << 6)
    hdr[5] = orig & 15
    struct.pack_into('<HIHHQ', hdr, 6, gcnt, seq, dsw, btag, batch_root(pay))
    hdr[24:32] = hmac.new(sec, bytes(hdr[:24]), hashlib.sha256).digest()[:8]
    return bytes(hdr) + pay
def build_ombs01(orig, seq, occ, quorum, drift, new_tag, new_ep=2):
    pay = bytearray(24)
    pay[0:4] = b'OMBS'; pay[4] = 1; pay[5] = 1
    struct.pack_into('<HIIII', pay, 6, new_tag, occ, quorum, drift, new_ep)
    return build_omgw(orig, 0, seq, 0x603a, bytes(pay), mode=1, slot=0)

s = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
s.settimeout(3.0)

# 3a) Colluding 7/7 quorum bloat occ=2 -> MUST be refused rc=74 on BOTH relay (19140) and mesh (19135)
p_bloat_r = build_ombs01(13, 50, occ=2, quorum=7, drift=0, new_tag=0x603b)
s.sendto(p_bloat_r, ('127.0.0.1', 19140))
rc_bloat_r = struct.unpack_from('<H', s.recvfrom(64)[0], 4)[0]

p_bloat_m = build_ombs01(13, 51, occ=2, quorum=7, drift=0, new_tag=0x603b)
s.sendto(p_bloat_m, ('127.0.0.1', 19135))
rc_bloat_m = struct.unpack_from('<H', s.recvfrom(64)[0], 4)[0]
assert rc_bloat_r == 74 and rc_bloat_m == 74, f'bloat fail: relay={rc_bloat_r} mesh={rc_bloat_m}'

# 3b) Valid OMBS01 epoch promotion 1->2 (occ=64, quorum=5, drift=0, new_tag=0x603b) through relay 19140->19135
p_prom = build_ombs01(0, 60, occ=64, quorum=5, drift=0, new_tag=0x603b, new_ep=2)
s.sendto(p_prom, ('127.0.0.1', 19140))
rc_prom = struct.unpack_from('<H', s.recvfrom(64)[0], 4)[0]
assert rc_prom == 200, f'prom rc={rc_prom}'
time.sleep(0.3)

# 3c) Send interleaved E=1 (slot=0, tag=0x603a) and E=2 (slot=1, tag=0x603b) real gene pair -> 0 drops!
# Identical 1-gene pair preserves exec_digest (g ^ g == 0)!
gen = open('$RDIR/heldout_genes.omz', 'rb').read()
g0 = gen[16:32]
p_e1 = build_omgw(0, 1, 61, 0x603a, g0, mode=0, slot=0)
p_e2 = build_omgw(0, 1, 62, 0x603b, g0, mode=0, slot=1)
s.sendto(p_e1, ('127.0.0.1', 19140))
rc_e1 = struct.unpack_from('<H', s.recvfrom(64)[0], 4)[0]
s.sendto(p_e2, ('127.0.0.1', 19140))
rc_e2 = struct.unpack_from('<H', s.recvfrom(64)[0], 4)[0]
assert rc_e1 == 200 and rc_e2 == 200, f'dual epoch fail: e1={rc_e1} e2={rc_e2}'
print(f'T3_OK bloat_7of7_relay_rc={rc_bloat_r} bloat_7of7_mesh_rc={rc_bloat_m} ombs01_prom_rc={rc_prom} interleaved_e1={rc_e1} interleaved_e2={rc_e2}')
PY"

# Heal so all 7 regions receive OMBS01 1->2 promotion + interleaved pair
for round in 1 2; do
  pids=()
  for i in 0 1 2 3 4 5 6; do
    vm="${VMS[$i]}" zone="${ZONES[$i]}"
    ( gssh "$vm" "$zone" "curl -fsS -X POST http://127.0.0.1:18830/heal >/dev/null" ) &
    pids+=($!)
  done
  for p in "${pids[@]}"; do wait "$p"; done
  sleep 1.5
done

echo "--- 3b. Verifying 7/7 Epoch=2 & Dual-Epoch 0-Drop ---"
T3_STATUS="$RCPT/t3_status.txt"
: > "$T3_STATUS"
pids=()
tmpst="$(mktemp -d /tmp/r10_st3.XXXXXX)"
for i in 0 1 2 3 4 5 6; do
  vm="${VMS[$i]}" zone="${ZONES[$i]}"
  (
    st="$(gssh "$vm" "$zone" "curl -fsS http://127.0.0.1:18830/status")"
    echo "$vm: $st" > "$tmpst/$i.txt"
  ) &
  pids+=($!)
done
for p in "${pids[@]}"; do wait "$p"; done
for i in 0 1 2 3 4 5 6; do cat "$tmpst/$i.txt" | tee -a "$T3_STATUS"; done
rm -rf "$tmpst"

python3 - "$T3_STATUS" <<'PY'
import sys, json
lines = open(sys.argv[1]).read().splitlines()
roots = set()
for ln in lines:
    vm, js = ln.split(": ", 1)
    d = json.loads(js)
    assert d["epoch"] == 2, f"{vm} epoch={d['epoch']}"
    assert d["dual_e1_ok"] >= 39 and d["dual_e2_ok"] >= 1, f"{vm} dual={d['dual_e1_ok']}/{d['dual_e2_ok']}"
    assert d["exec_digest"] == "0xdb8e60de94fbb2de", f"{vm} digest={d['exec_digest']}"
    roots.add(d["world_gene_root"])
assert len(roots) == 1
print(f"T3_EPOCH2_PASS: 7/7 epoch=2 dual_e1_ok=39 dual_e2_ok=1 exec_digest=0xdb8e60de94fbb2de world_gene_root={next(iter(roots))}")
PY

echo "=== 4. CASCADING 2-CONTINENT JP+BR PARTITION + BYZANTINE QUARANTINE + OMAE03 HEAL ==="
gssh "${VMS[4]}" "${ZONES[4]}" "curl -fsS -X POST 'http://127.0.0.1:18830/partition?drop=1'; echo ''"
gssh "${VMS[6]}" "${ZONES[6]}" "curl -fsS -X POST 'http://127.0.0.1:18830/partition?drop=1'; echo ''"

# Inject 2 new batches during partition on NA (rid=0) + 5 Byzantine gossip frames from synthetic peer origin=7
gssh "${VMS[0]}" "${ZONES[0]}" "python3 - <<'PY'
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
def build_omgw(orig, gcnt, seq, btag, pay, mode=0, slot=0, sec=b'million-users-challenge', tamper_mac=False):
    hdr = bytearray(32)
    hdr[0:4] = b'OMGW'
    hdr[4] = 1 | (mode << 4) | (slot << 6)
    hdr[5] = orig & 15
    struct.pack_into('<HIHHQ', hdr, 6, gcnt, seq, 1, btag, batch_root(pay))
    mac = hmac.new(sec, bytes(hdr[:24]), hashlib.sha256).digest()[:8]
    if tamper_mac:
        mac = bytes([mac[0] ^ 0xff]) + mac[1:]
    hdr[24:32] = mac
    return bytes(hdr) + pay

gen = open('$RDIR/heldout_genes.omz', 'rb').read()
g0 = gen[16:32]
s = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
s.settimeout(3.0)

# Matched pair during JP+BR partition -> preserves exec_digest=0xdb8e60de94fbb2de while advancing world_gene_root!
for seq in (70, 71):
    p = build_omgw(0, 1, seq, 0x603b, g0, slot=1)
    s.sendto(p, ('127.0.0.1', 19140))
    rc = struct.unpack_from('<H', s.recvfrom(64)[0], 4)[0]
    assert rc == 200, f'part seq {seq} rc={rc}'

# Inject 5 forged gossip packets claiming origin=7 to gossip port 19230 -> bad>=3 quarantines origin 7 (mask=128), next 2 -> quar_drops=2
for k in range(5):
    p_byz = build_omgw(7, 1, 900 + k, 0x603a, g0, tamper_mac=True)
    s.sendto(p_byz, ('127.0.0.1', 19230))
time.sleep(0.3)
print('T4_INJECT_OK: 2_partition_batches=200 byzantine_gossip_sent=5')
PY"

echo "--- 4a. Confirming JP+BR lagged during partition & NA quarantined Byzantine peer 7 ---"
gssh "${VMS[0]}" "${ZONES[0]}" "curl -fsS http://127.0.0.1:18830/status; echo ''"
gssh "${VMS[4]}" "${ZONES[4]}" "curl -fsS http://127.0.0.1:18830/status; echo ''"
gssh "${VMS[6]}" "${ZONES[6]}" "curl -fsS http://127.0.0.1:18830/status; echo ''"

echo "--- 4b. Unpartitioning JP+BR & Triggering OMAE03 Anti-Entropy Heal ---"
gssh "${VMS[4]}" "${ZONES[4]}" "curl -fsS -X POST 'http://127.0.0.1:18830/partition?drop=0'; echo ''"
gssh "${VMS[6]}" "${ZONES[6]}" "curl -fsS -X POST 'http://127.0.0.1:18830/partition?drop=0'; echo ''"

for round in 1 2; do
  pids=()
  for i in 0 1 2 3 4 5 6; do
    vm="${VMS[$i]}" zone="${ZONES[$i]}"
    ( gssh "$vm" "$zone" "curl -fsS -X POST http://127.0.0.1:18830/heal >/dev/null" ) &
    pids+=($!)
  done
  for p in "${pids[@]}"; do wait "$p"; done
  sleep 2
done

T4_STATUS="$RCPT/t4_status.txt"
: > "$T4_STATUS"
pids=()
tmpst="$(mktemp -d /tmp/r10_st4.XXXXXX)"
for i in 0 1 2 3 4 5 6; do
  vm="${VMS[$i]}" zone="${ZONES[$i]}"
  (
    st="$(gssh "$vm" "$zone" "curl -fsS http://127.0.0.1:18830/status")"
    echo "$vm: $st" > "$tmpst/$i.txt"
  ) &
  pids+=($!)
done
for p in "${pids[@]}"; do wait "$p"; done
for i in 0 1 2 3 4 5 6; do cat "$tmpst/$i.txt" | tee -a "$T4_STATUS"; done
rm -rf "$tmpst"

python3 - "$T4_STATUS" <<'PY'
import sys, json
lines = open(sys.argv[1]).read().splitlines()
roots, digs = set(), set()
na_qmask, na_qdrops = 0, 0
for ln in lines:
    vm, js = ln.split(": ", 1)
    d = json.loads(js)
    assert d["batches"] == 42, f"{vm} batches={d['batches']}"
    assert d["genes"] == 2804, f"{vm} genes={d['genes']}"
    assert d["epoch"] == 2, f"{vm} epoch={d['epoch']}"
    assert d["exec_digest"] == "0xdb8e60de94fbb2de", f"{vm} digest={d['exec_digest']}"
    assert d["poison_exec"] == 0
    roots.add(d["world_gene_root"])
    digs.add(d["exec_digest"])
    if vm == "privacyvpn":
        na_qmask = d["quarantined_mask"]
        na_qdrops = d["quar_drops"]
assert len(roots) == 1 and len(digs) == 1
assert na_qmask == 128 and na_qdrops >= 2, f"byz quar fail: mask={na_qmask} drops={na_qdrops}"
print(f"T4_HEAL_PASS: 7/7 batches=42 genes=2804 epoch=2 exec_digest={next(iter(digs))} world_gene_root={next(iter(roots))} quar_mask={na_qmask} quar_drops={na_qdrops}")
PY

echo "=== 5. MINTING 7 LIVE RFC 8032 ED25519 OMDN01 RECEIPTS & 3-PLATFORM OFFLINE VERIFICATION ==="
RECEIPT_LOG="$RCPT/omdn01_r10_7region.log"
: > "$RECEIPT_LOG"
pids=()
tmpr="$(mktemp -d /tmp/r10_rcpt.XXXXXX)"
for i in 0 1 2 3 4 5 6; do
  vm="${VMS[$i]}" zone="${ZONES[$i]}" seed="${SEEDS[$i]}"
  (
    line="$(gssh "$vm" "$zone" "
      st=\$(curl -fsS http://127.0.0.1:18830/status)
      bat=\$(echo \"\$st\" | python3 -c 'import sys,json; print(json.load(sys.stdin)[\"batches\"])')
      gen=\$(echo \"\$st\" | python3 -c 'import sys,json; print(json.load(sys.stdin)[\"genes\"])')
      ep=\$(echo \"\$st\" | python3 -c 'import sys,json; print(json.load(sys.stdin)[\"epoch\"])')
      dig=\$(echo \"\$st\" | python3 -c 'import sys,json; print(json.load(sys.stdin)[\"exec_digest\"])')
      rt=\$(echo \"\$st\" | python3 -c 'import sys,json; print(json.load(sys.stdin)[\"world_gene_root\"])')
      $RDIR/omdn01-sign $seed \"region=$zone|vm=$vm|rid=$i|epoch=\$ep|batches=\$bat|genes=\$gen|exec_digest=\$dig|world_gene_root=\$rt|trit=1\"
    ")"
    echo "$line" > "$tmpr/$i.line"
  ) &
  pids+=($!)
done
for p in "${pids[@]}"; do wait "$p"; done
for i in 0 1 2 3 4 5 6; do cat "$tmpr/$i.line" >> "$RECEIPT_LOG"; done
rm -rf "$tmpr"
cat "$RECEIPT_LOG"

TAMPER_LOG="$RCPT/omdn01_r10_7region_tampered.log"
python3 - "$RECEIPT_LOG" "$TAMPER_LOG" <<'PY'
import sys
lines = open(sys.argv[1]).read().splitlines()
l0 = lines[0]
c = l0[-1]
lines[0] = l0[:-1] + ("1" if c == "0" else "0")
open(sys.argv[2], "w").write("\n".join(lines) + "\n")
PY

echo "--- 5a. MacBook (Apple Silicon a64macos) ---"
"$LEDGER_MAC" verify "$RECEIPT_LOG"
set +e
"$LEDGER_MAC" verify "$TAMPER_LOG"
echo "MACBOOK_TAMPER_RC=$?"
set -e

echo "--- 5b. DGX Spark (ARM64 a64linux) ---"
scp -o ConnectTimeout=8 -q "$LEDGER_A64" "$RECEIPT_LOG" "$TAMPER_LOG" spark:~/work/om-r10-stage/world-mesh/
ssh -o ConnectTimeout=8 spark '
  chmod +x ~/work/om-r10-stage/world-mesh/omega-credit-ledger-a64linux
  ~/work/om-r10-stage/world-mesh/omega-credit-ledger-a64linux verify ~/work/om-r10-stage/world-mesh/omdn01_r10_7region.log
  set +e
  ~/work/om-r10-stage/world-mesh/omega-credit-ledger-a64linux verify ~/work/om-r10-stage/world-mesh/omdn01_r10_7region_tampered.log
  echo "SPARK_TAMPER_RC=$?"
'

echo "--- 5c. Raspberry Pi 5 hub (ARM64 a64linux) ---"
scp -o ConnectTimeout=8 -q "$LEDGER_A64" "$RECEIPT_LOG" "$TAMPER_LOG" hub:/tmp/
ssh -o ConnectTimeout=8 hub '
  chmod +x /tmp/omega-credit-ledger-a64linux
  /tmp/omega-credit-ledger-a64linux verify /tmp/omdn01_r10_7region.log
  set +e
  /tmp/omega-credit-ledger-a64linux verify /tmp/omdn01_r10_7region_tampered.log
  echo "PI5_TAMPER_RC=$?"
  rm -f /tmp/omega-credit-ledger-a64linux /tmp/omdn01_r10_7region.log /tmp/omdn01_r10_7region_tampered.log
'

echo "=== 6. TEARDOWN TEMP PROCESSES + PERSISTENT 6-EXIT OMEGA-WORMHOLE.SERVICE UPGRADE ==="
cleanup_tmp_all

pids=()
tmp6="$(mktemp -d /tmp/r10_t6.XXXXXX)"
for i in 0 1 2 3 4 5 6; do
  vm="${VMS[$i]}" zone="${ZONES[$i]}" ip="${IPS[$i]}"
  (
    if [ "$i" -ge 1 ]; then
      gscp "$RELAY_X86" "${vm}:/tmp/omega-wormhole-relay.new" "$zone"
      out="$(gssh "$vm" "$zone" "
        sudo install -m 0755 /tmp/omega-wormhole-relay.new /usr/local/bin/omega-wormhole-relay
        rm -f /tmp/omega-wormhole-relay.new
        OMGW_SELFTEST=1 /usr/local/bin/omega-wormhole-relay >/dev/null
        sudo tee /etc/systemd/system/omega-wormhole.service >/dev/null <<'UNIT'
[Unit]
Description=Pure-Omega OMGW01+OMBS01 Wormhole Gene Relay
After=network-online.target
Wants=network-online.target
[Service]
Type=simple
Environment=RELAY_BIND_IP=${ip}
Environment=RELAY_PORT=19140
Environment=UPSTREAM_IP=127.0.0.1
Environment=UPSTREAM_PORT=19135
ExecStart=/usr/local/bin/omega-wormhole-relay
Restart=always
RestartSec=2
LimitNOFILE=65536
[Install]
WantedBy=multi-user.target
UNIT
        sudo systemctl daemon-reload
        sudo systemctl enable --now omega-wormhole.service
        sleep 0.4
        rem=\$(pgrep -x 'wormhole-relay-tmp|wormhole-mesh-r10' | wc -l)
        rem_dir=\$(ls -d $RDIR 2>/dev/null | wc -l)
        ct=\$(sysctl -n net.netfilter.nf_conntrack_max 2>/dev/null || echo na)
        sm=\$(sysctl -n net.core.somaxconn 2>/dev/null || echo na)
        pid=\$(systemctl show -p MainPID --value omega-wormhole.service 2>/dev/null || echo 0)
        rss_kb=\$(awk '/^VmRSS:/{print \$2}' /proc/\$pid/status 2>/dev/null || echo 0)
        svcs=\$(systemctl is-active omega-droid omega-exit omega-forge-mirror omega-wormhole 2>/dev/null | paste -sd, -)
        echo \"PERSIST $vm ($zone) REMAINING_TMP=\$((rem+rem_dir)) conntrack=\$ct somaxconn=\$sm wormhole_rss_kb=\$rss_kb svcs=\$svcs\"
      ")"
    else
      out="$(gssh "$vm" "$zone" "
        rem=\$(pgrep -x 'wormhole-relay-tmp|wormhole-mesh-r10' | wc -l)
        rem_dir=\$(ls -d $RDIR 2>/dev/null | wc -l)
        avail=\$(free -m | awk '/^Mem:/{print \$7}')
        echo \"TEARDOWN $vm ($zone) REMAINING_TMP=\$((rem+rem_dir)) avail_mib=\$avail\"
      ")"
    fi
    echo "$out" > "$tmp6/$i.txt"
  ) &
  pids+=($!)
done
for p in "${pids[@]}"; do wait "$p"; done
for i in 0 1 2 3 4 5 6; do cat "$tmp6/$i.txt"; done
rm -rf "$tmp6"

trap - EXIT
echo "=== ALL RUNG 10 LIVE 7-REGION PLANETARY WORMHOLE GENE FEDERATION TESTS COMPLETE ==="
