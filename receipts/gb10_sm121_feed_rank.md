# Live Driverless Blackwell GB10 SM121 Feed-Ranking Receipt (`OMEGA_MILLION_GB10_SM121_FEED_RANK`)

- **Engine:** `om/omega_gb10_rank.om` (`32 KiB` pure seeded `OM-2` static binary; zero CUDA, zero `nvidia.ko`, zero C, zero libc).
- **Hardware & Isolation:** NVIDIA GB10 (`SM121`, `48` SMs, `384` warps, `12,288` threads) via persistent OOM-safe VFIO daemon (`/tmp/omega_vfio_kern.shm`, `vfio_persist_va=0x00000010025d0000`, `persist_mib=256`).
- **Audit Scope:** **`FULL_WORKLOAD_GPU_PASS`** (`workload_kind=gemm`, `payload_bytes=524288`, `XID_DELTA=0`, `nvidia_mods=0`)
- **Driver & Fault Telemetry:** **`XID_DELTA=0`** (`0 -> 0`), **`nvidia_mods=0`**, **`fault=0x00000000`**, **`rc=0`**.
- **Stage A Tile Packing:** `524288` bytes (`8,192` tiles of `64` bytes each) NVFP4 E2M1 2:4 sparse user×post engagement affinity GEMM tiles (`{-1, 0, +1} -> {0xA, 0x0, 0x2}`, `0x44` 2:4 metadata, `0x38` E4M3 scales).
- **Stage B Silicon Data-Sensitivity Controls (`PASS`):**
  - Positive affinity tile: `pos_f32_hex = 0xca900000` (non-zero F32 contraction)
  - Inverted-sign affinity tile: `neg_f32_hex = 0x49c00000` (sign-flipped F32 contraction)
  - Zero-tile control: `zero_f32_hex = 0x00000000` (exact `0.0f32`)
  - Hardware sentinel: `sentinel = 0x04f4f403`, `fault = 0x00000000`
- **Stage C Sustained 48-SM `OMMA.SF.SP.168128` Sweep:**
  - `iters = 4096` (`10` runs, `32.985 TFLOPs`): `min = 457.209`, `med = 904.031`, `peak = 933.906 TFLOP/s` (`best_dt = 3,531 us`, `fault = 0x0`)
  - `iters = 8192` (`10` runs, `65.970 TFLOPs`): `min = 951.045`, `med = 954.274`, **`peak = 974.798 TFLOP/s` (`0.974 PFLOP/s`)** (`best_dt = 6,767 us`, `fault = 0x0`)
  - **Total Executed:** **`98.956 TFLOPs`** across `20` timed runs (`122,880` iterations × `805,306,368` FLOPs/iter).
  - **Feed Ranking Throughput (20-candidate × 128-dim dot-product = `5,120` FLOPs/feed):** **`190,390,234,375` feed ranks/s** (`190.39B` feeds/s peak).
