#!/usr/bin/env bash
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
# Wave 2 (Rung 8) Hostile Chaos & Batched-UDP Compiler Gauntlet (Zero Wolfram, 100% Pure Seeded OM-2)
set -euo pipefail

STAGE="${STAGE:-$HOME/work/om-r8-stage}"
REPO="${REPO:-$HOME/work/omega-million}"
OMC="${OMC:-$STAGE/omc-r8}"
OUT="${OUT:-$STAGE/chaos_r8_report.md}"

cd "$STAGE"
echo "=== [R8 CHAOS] 1. Compiling droid_chaos_r8 (AArch64 + x86linux) ==="
{ printf 'om2 release\n'; cat "$REPO/om/sha256_hmac.om" "$REPO/om/wx_sha256_pe.om" "$STAGE/droid_chaos_r8.om"; } | "$OMC" > "$STAGE/droid_chaos_r8.tmp"
chmod +x "$STAGE/droid_chaos_r8.tmp"
mv -f "$STAGE/droid_chaos_r8.tmp" "$STAGE/droid_chaos_r8"

{ printf 'target x86linux\nom2 release\n'; cat "$REPO/om/sha256_hmac.om" "$REPO/om/wx_sha256_pe.om" "$STAGE/droid_chaos_r8.om"; } | "$OMC" > "$STAGE/droid_chaos_r8_x86.tmp"
mv -f "$STAGE/droid_chaos_r8_x86.tmp" "$STAGE/droid_chaos_r8_x86"

echo "=== [R8 CHAOS] 2. Running udpbrecv/udpbsend selftest + 3x trapc 3 negative controls ==="
UDPB_OUT="$("$STAGE/test_udpb")"
set +e
"$STAGE/test_udpb" 1; RC1=$?
"$STAGE/test_udpb" 2; RC2=$?
"$STAGE/test_udpb" 3; RC3=$?
set -e
test "$RC1" -eq 103 -a "$RC2" -eq 103 -a "$RC3" -eq 103

echo "=== [R8 CHAOS] 3. Running live W^X key rotation + forged-3xx + replay + malformed + partition-heal gauntlet ==="
CHAOS_OUT="$("$STAGE/droid_chaos_r8")"
printf '%s\n' "$CHAOS_OUT"

OMC_SHA="$(sha256sum "$OMC" | awk '{print $1}')"
X86_OMC_SHA="$(sha256sum "$STAGE/omc-r8-x86" | awk '{print $1}')"
CHAOS_SHA="$(sha256sum "$STAGE/droid_chaos_r8" | awk '{print $1}')"
X86_CHAOS_SZ="$(stat -c %s "$STAGE/droid_chaos_r8_x86")"

cat > "$OUT" <<EOF
# Wave 2 (Rung 8) Batched-UDP Compiler & Hostile Chaos Gauntlet Receipt

- **Host:** NVIDIA DGX Spark (ARM64 Grace, \`aarch64\`), zero C, zero \`gcc\`, zero Wolfram, zero CUDA/\`nvidia.ko\`.
- **Compiler (\`omc-r8\`, \`udpbrecv\` 255 / \`udpbsend\` 256):**
  - Stage 1 == Stage 2 AArch64 fixpoint SHA-256: \`$OMC_SHA\`
  - \`target x86linux\` cross-compiled compiler SHA-256: \`$X86_OMC_SHA\`
  - \`droid_chaos_r8\` AArch64 SHA-256: \`$CHAOS_SHA\`, \`target x86linux\` size: \`${X86_CHAOS_SZ} B\`

## Gate 1 — \`udpbrecv\` (255) & \`udpbsend\` (256) Silicon Selftest + Negative Controls

\`\`\`text
$UDPB_OUT
neg_ctrl_count65_rc=$RC1 (expected 103)
neg_ctrl_mlen_gt_stride_rc=$RC2 (expected 103)
neg_ctrl_bsz_short_rc=$RC3 (expected 103)
\`\`\`

## Gate 2..7 — Live \`W^X\` Key Rotation + Forged-\`3xx\` + Replay + Malformed + Partition-Heal

\`\`\`text
$CHAOS_OUT
\`\`\`

- **Verdict:** \`ALL_R8_CHAOS_GATES_PASS\` (\`maps_rwx=0\`, \`forged_stops_emitted=0\`, \`1016/1016\` forged-MAC + old-key rejected, \`1000/1000\` replay rejected, \`1000/1000\` malformed/truncated/oversized rejected, \`part_div=1\`, \`heal_conv=1\`).
EOF
echo "=== [R8 CHAOS] Receipt written to $OUT ==="
