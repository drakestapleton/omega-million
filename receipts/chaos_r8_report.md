# Wave 2 (Rung 8) Batched-UDP Compiler & Hostile Chaos Gauntlet Receipt

- **Host:** NVIDIA DGX Spark (ARM64 Grace, `aarch64`), zero C, zero `gcc`, zero Wolfram, zero CUDA/`nvidia.ko`.
- **Compiler (`omc-r8`, `udpbrecv` 255 / `udpbsend` 256):**
  - Stage 1 == Stage 2 AArch64 fixpoint SHA-256: `0a822d03f67161db67df1a92caaf96989f31bd072c81ae3769563d632cf2f155`
  - `target x86linux` cross-compiled compiler SHA-256: `472444b4f1c413b3d8f0a19dfc1248c614edab126c6fd9016b5542dc92b3e4c7`
  - `droid_chaos_r8` AArch64 SHA-256: `c0a2d5d72a054668586de1fab772bc4c4719aa0ac739119193fb2f5504c274dd`, `target x86linux` size: `276317 B`

## Gate 1 — `udpbrecv` (255) & `udpbsend` (256) Silicon Selftest + Negative Controls

```text
UDPB_SELFTEST PASS: 64x1440B batched sendmmsg+recvmmsg bit-exact + count=0 OK
neg_ctrl_count65_rc=103 (expected 103)
neg_ctrl_mlen_gt_stride_rc=103 (expected 103)
neg_ctrl_bsz_short_rc=103 (expected 103)
```

## Gate 2..7 — Live `W^X` Key Rotation + Forged-`3xx` + Replay + Malformed + Partition-Heal

```text
R8_CHAOS_GAUNTLET PASS
  valid_pkts=1040 valid_frames=91520 elapsed_us=5872 frames_per_s=15585831
  rot_old_rej=16 rot_new_ok=16 maps_rwx=0
  forged_rej=1016 forged_stops_emitted=0 replay_rej=1000 malformed_rej=1000
  part_div=1 heal_conv=1 root_hex=0xbe3de7f7f9347dc0
```

- **Verdict:** `ALL_R8_CHAOS_GATES_PASS` (`maps_rwx=0`, `forged_stops_emitted=0`, `1016/1016` forged-MAC + old-key rejected, `1000/1000` replay rejected, `1000/1000` malformed/truncated/oversized rejected, `part_div=1`, `heal_conv=1`).
