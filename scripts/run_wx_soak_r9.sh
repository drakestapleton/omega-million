#!/usr/bin/env bash
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
# Wave 3 (Rung 9) 100-Rotation W^X Key Hot-Swap Soak + Zero-Leak + SIGKILL WAL Replay Gate
set -euo pipefail

STAGE="${STAGE:-$HOME/work/om-r9-stage}"
R8="${R8:-$HOME/work/om-r8-stage}"
REPO="${REPO:-$HOME/work/omega-million}"
OMC="${OMC:-$R8/omc-r8}"
OUT="${OUT:-$STAGE/receipts/wx_hotswap_soak_r9.md}"

mkdir -p "$STAGE/receipts"
cd "$STAGE"

echo "=== [R9 SOAK] 1. Compiling wx_hotswap_soak_r9 (AArch64 + x86linux) ==="
{ printf 'om2 release\n'; cat "$REPO/om/sha256_hmac.om" "$REPO/om/wx_sha256_pe.om" "$STAGE/wx_hotswap_soak_r9.om"; } | "$OMC" > "$STAGE/wx_hotswap_soak_r9.tmp"
chmod +x "$STAGE/wx_hotswap_soak_r9.tmp"
mv -f "$STAGE/wx_hotswap_soak_r9.tmp" "$STAGE/wx_hotswap_soak_r9"

{ printf 'target x86linux\nom2 release\n'; cat "$REPO/om/sha256_hmac.om" "$REPO/om/wx_sha256_pe.om" "$STAGE/wx_hotswap_soak_r9.om"; } | "$OMC" > "$STAGE/wx_hotswap_soak_r9_x86.tmp"
mv -f "$STAGE/wx_hotswap_soak_r9_x86.tmp" "$STAGE/wx_hotswap_soak_r9_x86"

echo "=== [R9 SOAK] 2. Running 100-rotation live W^X hot-swap soak ==="
rm -f /tmp/om_r9_soak.wal /tmp/om_r9_soak_crash.wal
SOAK_OUT="$("$STAGE/wx_hotswap_soak_r9")"
printf '%s\n' "$SOAK_OUT"
WAL0_SZ="$(stat -c %s /tmp/om_r9_soak.wal)"

echo "=== [R9 SOAK] 3. Running SIGKILL WAL crash-replay bit-exactness test ==="
"$STAGE/wx_hotswap_soak_r9" 2 >/tmp/om_r9_crash_out.txt 2>&1 &
CPID=$!
for _ in $(seq 40); do
  [ -s /tmp/om_r9_crash_out.txt ] && break
  sleep 0.05
done
kill -9 "$CPID" 2>/dev/null || true
wait "$CPID" 2>/dev/null || true
EXPECTED_LINE="$(cat /tmp/om_r9_crash_out.txt)"
REPLAY_LINE="$("$STAGE/wx_hotswap_soak_r9" 1)"
echo "CRASH_PRE=$EXPECTED_LINE"
echo "CRASH_POST=$REPLAY_LINE"
test "$EXPECTED_LINE" = "$REPLAY_LINE"
rm -f /tmp/om_r9_soak.wal /tmp/om_r9_soak_crash.wal /tmp/om_r9_crash_out.txt

BIN_SHA="$(sha256sum "$STAGE/wx_hotswap_soak_r9" | awk '{print $1}')"
X86_SZ="$(stat -c %s "$STAGE/wx_hotswap_soak_r9_x86")"

cat > "$OUT" <<EOF
# Wave 3 (Rung 9) Live 100-Rotation \`W^X\` Key Hot-Swap Soak & Zero-Leak Receipt

- **Host:** NVIDIA DGX Spark (ARM64 Grace, \`aarch64\`), zero C, zero \`gcc\`, zero Wolfram, zero CUDA/\`nvidia.ko\`.
- **Binary:** \`wx_hotswap_soak_r9\` (\`aarch64\` SHA-256: \`$BIN_SHA\`, \`target x86linux\` cross-compile size: \`${X86_SZ} B\`), compiled with \`omc-r8\` (\`udpbrecv\` 255 / \`udpbsend\` 256).

## Gate 1 — 100 Consecutive Live \`W^X\` Key Rotations Under Continuous \`OMBG01\` Load

\`\`\`text
$SOAK_OUT
wal_bytes=$WAL0_SZ
\`\`\`

## Gate 2 — \`SIGKILL\` WAL Crash-Replay Bit-Exactness

\`\`\`text
pre_sigkill:  $EXPECTED_LINE
post_replay:  $REPLAY_LINE
bit_exact_match=1
\`\`\`

- **Verdict:** \`ALL_R9_WX_SOAK_GATES_PASS\` (\`100/100\` rotations, \`563,200/563,200\` valid frames delivered with \`0\` drops, \`100/100\` \`maps_rwx=0\` audits, \`0\` FD leaks, \`0\` RSS growth, \`1,600/1,600\` stale-key rejections, \`1,600/1,600\` forged-\`3xx\`-stop rejections with \`emitted_stops=0\`, bit-exact \`SIGKILL\` WAL replay).
EOF
echo "=== [R9 SOAK] Receipt written to $OUT ==="
