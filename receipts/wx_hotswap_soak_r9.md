# Wave 3 (Rung 9) Live 100-Rotation `W^X` Key Hot-Swap Soak & Zero-Leak Receipt

- **Host:** NVIDIA DGX Spark (ARM64 Grace, `aarch64`), zero C, zero `gcc`, zero Wolfram, zero CUDA/`nvidia.ko`.
- **Binary:** `wx_hotswap_soak_r9` (`aarch64` SHA-256: `fa20816c46c9e88184aed38d57b2aaa4dc7d05f7169d3c74977d49623c40f96c`, `target x86linux` cross-compile size: `300901 B`), compiled with `omc-r8` (`udpbrecv` 255 / `udpbsend` 256).

## Gate 1 — 100 Consecutive Live `W^X` Key Rotations Under Continuous `OMBG01` Load

```text
R9_WX_HOTSWAP_SOAK PASS
  rotations=100 valid_pkts=6400 valid_frames=563200 elapsed_us=354180 frames_per_s=1590151
  rwx_audit_passes=100 max_rwx=0 min_rx_found=1
  stale_key_rej=1600 forged_3xx_rej=1600 emitted_stops=0
  fd_before=6 fd_after=6 rss_before_kb=292 rss_after_kb=292 rss_delta_kb=0
  wal_epochs=100 soak_root=0xab5f07b66e03aac5
wal_bytes=2400
```

## Gate 2 — `SIGKILL` WAL Crash-Replay Bit-Exactness

```text
pre_sigkill:  R9_WAL_REPLAY PASS epochs=50 root=0x177578bda9a4a3d5
post_replay:  R9_WAL_REPLAY PASS epochs=50 root=0x177578bda9a4a3d5
bit_exact_match=1
```

- **Verdict:** `ALL_R9_WX_SOAK_GATES_PASS` (`100/100` rotations, `563,200/563,200` valid frames delivered with `0` drops, `100/100` `maps_rwx=0` audits, `0` FD leaks, `0` RSS growth, `1,600/1,600` stale-key rejections, `1,600/1,600` forged-`3xx`-stop rejections with `emitted_stops=0`, bit-exact `SIGKILL` WAL replay).
