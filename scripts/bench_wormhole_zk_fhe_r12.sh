#!/usr/bin/env bash
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
# Rung 12 Pillar 1: 3-Local-ISA Bit-Exact OMZK-GENE + OMFHE-GENE Parity & Physical Gigabit LAN Split Blind Compute
#   - MacBook (Darwin/arm64) + DGX Spark (ARMv9.2) + Raspberry Pi 5 hub (ARMv8.2)
#   - True Gigabit LAN Split Blind Compute: Spark client keeps sk strictly local -> Pi 5 hub runs blind-worker-eval
#     with ZERO sk -> Spark verifies OMZG01 STARK before decryption (0/4,096 mismatches) & rejects 1-bit tamper rc=61.
set -euo pipefail

MAC_BIN="${MAC_BIN:-/tmp/om-r12-stage/bin/wormhole_zk_fhe_r12_macos}"
SPARK_BIN="${SPARK_BIN:-/home/drakestapleton/work/om-r12-stage/bin/wormhole_zk_fhe_r12_a64}"
PI5_DIR="${PI5_DIR:-/home/drake/work/om-r12-stage}"
OUT_DIR="${OUT_DIR:-/tmp/om-r12-stage/logs}"
mkdir -p "$OUT_DIR"

echo "=== [1/4] Apple Silicon MacBook (a64macos) selftest ==="
"$MAC_BIN" selftest | tee "$OUT_DIR/mac_selftest.txt"

echo "=== [2/4] DGX Spark (a64linux ARMv9.2) selftest ==="
ssh -o ConnectTimeout=8 spark "$SPARK_BIN selftest" | tee "$OUT_DIR/spark_selftest.txt"

echo "=== [3/4] Stage a64linux binary to Pi 5 hub & run ARMv8.2 selftest ==="
scp -o ConnectTimeout=8 spark:"$SPARK_BIN" /tmp/om-r12-stage/bin/wormhole_zk_fhe_r12_a64
ssh -o ConnectTimeout=8 hub "mkdir -p $PI5_DIR"
scp -o ConnectTimeout=8 /tmp/om-r12-stage/bin/wormhole_zk_fhe_r12_a64 hub:"$PI5_DIR/wormhole_zk_fhe_r12_a64"
ssh -o ConnectTimeout=8 hub "chmod +x $PI5_DIR/wormhole_zk_fhe_r12_a64 && $PI5_DIR/wormhole_zk_fhe_r12_a64 selftest" | tee "$OUT_DIR/pi5_selftest.txt"

echo "=== [4/4] True Physical Gigabit LAN Split Blind Compute (Spark client keeps sk -> Pi 5 hub blind worker -> Spark verify+decrypt) ==="
# Step 4a: Spark client generates req.omfe (ZERO sk!) and keeps sk.bin strictly on Spark
ssh -o ConnectTimeout=8 spark "
  set -euo pipefail
  mkdir -p ~/work/om-r12-stage/lan
  rm -f ~/work/om-r12-stage/lan/*
  $SPARK_BIN blind-client-gen ~/work/om-r12-stage/lan/req.omfe ~/work/om-r12-stage/lan/sk.bin
  ls -la ~/work/om-r12-stage/lan/
" | tee "$OUT_DIR/lan_client_gen.txt"

# Step 4b: Transfer ONLY req.omfe (NEVER sk.bin!) to Pi 5 hub
scp -o ConnectTimeout=8 spark:~/work/om-r12-stage/lan/req.omfe /tmp/om-r12-stage/lan_req.omfe
scp -o ConnectTimeout=8 /tmp/om-r12-stage/lan_req.omfe hub:"$PI5_DIR/req.omfe"

# Step 4c: Pi 5 hub runs blind-worker-eval with ZERO sk.bin present on Pi 5!
ssh -o ConnectTimeout=8 hub "
  set -euo pipefail
  rm -f $PI5_DIR/sk.bin $PI5_DIR/resp.omzg
  test ! -e $PI5_DIR/sk.bin
  $PI5_DIR/wormhole_zk_fhe_r12_a64 blind-worker-eval $PI5_DIR/req.omfe $PI5_DIR/resp.omzg
  ls -la $PI5_DIR/resp.omzg
" | tee "$OUT_DIR/lan_pi5_worker.txt"

# Step 4d: Transfer resp.omzg back to Spark; Spark verifies OMZG01 STARK BEFORE decrypting & checks 1-bit tamper rc=61
scp -o ConnectTimeout=8 hub:"$PI5_DIR/resp.omzg" /tmp/om-r12-stage/lan_resp.omzg
scp -o ConnectTimeout=8 /tmp/om-r12-stage/lan_resp.omzg spark:~/work/om-r12-stage/lan/resp.omzg
ssh -o ConnectTimeout=8 spark "
  set -euo pipefail
  $SPARK_BIN blind-client-verify ~/work/om-r12-stage/lan/req.omfe ~/work/om-r12-stage/lan/resp.omzg ~/work/om-r12-stage/lan/sk.bin
  $SPARK_BIN verify-receipt ~/work/om-r12-stage/lan/resp.omzg
  python3 -c '
d = bytearray(open(\"/home/drakestapleton/work/om-r12-stage/lan/resp.omzg\", \"rb\").read())
d[500] ^= 1
open(\"/home/drakestapleton/work/om-r12-stage/lan/resp_tampered.omzg\", \"wb\").write(d)
'
  set +e
  $SPARK_BIN blind-client-verify ~/work/om-r12-stage/lan/req.omfe ~/work/om-r12-stage/lan/resp_tampered.omzg ~/work/om-r12-stage/lan/sk.bin
  RC_CV=\$?
  $SPARK_BIN verify-receipt ~/work/om-r12-stage/lan/resp_tampered.omzg
  RC_VR=\$?
  set -e
  echo \"LAN_TAMPER_RC_CV=\$RC_CV LAN_TAMPER_RC_VR=\$RC_VR\"
  test \"\$RC_CV\" -eq 61 && test \"\$RC_VR\" -eq 61
" | tee "$OUT_DIR/lan_spark_verify.txt"

# Also verify Pi 5 response publicly on MacBook (ZERO sk!)
"$MAC_BIN" verify-receipt /tmp/om-r12-stage/lan_resp.omzg | tee "$OUT_DIR/lan_mac_pub_verify.txt"

# Assert 3-node bit-exact parity
python3 - "$OUT_DIR" <<'PY'
import re, sys
d = sys.argv[1]
def parse(p):
    t = open(p).read()
    out = {}
    for k in ["fhe_ct_sha256", "stark_trace_merkle_root", "stark_proof_sha256", "stark_pow_nonce", "receipt_bytes"]:
        m = re.search(rf"^{k}=(\S+)", t, re.M)
        assert m, f"missing {k} in {p}"
        out[k] = m.group(1)
    assert "R12_WORMHOLE_ZK_FHE SELFTEST PASS" in t
    return out
m, s, p5 = parse(f"{d}/mac_selftest.txt"), parse(f"{d}/spark_selftest.txt"), parse(f"{d}/pi5_selftest.txt")
assert m == s == p5, f"3-node parity mismatch:\nmac={m}\nspark={s}\npi5={p5}"
print("3_LOCAL_ISA_PARITY PASS:", m)
PY
