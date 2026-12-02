# Rung 10 Live 1-PFLOP GB10 SM121 Wormhole Gene Swarm Router & Poison-Gene Sentinel Receipt

- **Date (UTC):** `2026-12-02`
- **Host / Silicon:** DGX Spark (`spark`, ARM64 Grace 20-core + NVIDIA Blackwell GB10 `SM121`, `48` SMs / `384` warps / `12,288` threads)
- **Driver Path:** 100% Pure Seeded `OM-2` userspace VFIO (`/tmp/omega_vfio_kern.shm` on persistent daemon `omega-vfio-compute-32g-v3` PID `105072`, untouched; zero CUDA, zero `nvidia.ko`, zero C/GCC/libc, zero Wolfram)
- **Audit Scope Tags:** `scope=FULL_WORKLOAD_GPU_PASS` `workload_kind=gemm` `payload_bytes=524288` `gemm_shape=48SMx384warp_OMMA168128` `XID_DELTA=0` `nvidia_mods=0`

## Artifacts & Integrity

| Artifact | SHA-256 | Notes |
| --- | --- | --- |
| `om/gb10_wormhole_world_r10.om` (staged `~/work/om-r10-stage/gb10-sentinel/gb10_wormhole_world_r10.om`) | `86ca320b931ba54a028dd499704a9712691c0c8b69f0d8f7fe9a018bb26c2f35` | 100% pure seeded `OM-2`, zero C/libc/CUDA/nvidia.ko/Wolfram |
| `gb10_wormhole_world_r10` (`aarch64` static ELF on Spark, `37,188` bytes) | `a7b9bb7e4bcd40adaa109e34fc0c58a8e0e1ed6c0621628fcb9c6f61c02784fd` | Compiled via self-hosted `omc-epoll` (`0a822d03f67161db67df1a92caaf96989f31bd072c81ae3769563d632cf2f155`) |

### Static Audit (`omega-inspector scan om/gb10_wormhole_world_r10.om --strict --json`)

```json
{"tool":"omega-inspector","command":"scan","engine":"pnp","rc":0,"verdict":"CLEAN","functions":57,"edges":118,"max_regs":13,"reg_warn":2,"reg_over":0,"param_over6":0,"decl_after_fn":0,"nested_new":0,"long_ident":0,"eager_bounds":0,"unbounded_while":0,"witt_xor_guard":1,"call_cycles":0,"zeon_retry_trap":0}
```

- **Strict Gate:** `rc=0`, `inspector=CLEAN`, `reg_over=0`, `eager_bounds=0`, `unbounded_while=0`, `call_cycles=0`, `zeon_retry_trap=0`.

## Live GB10 SM121 End-to-End Execution Summary

1. **Stage A.1 (Live 256-Strand Wormhole Specialist Domain-Swarm Routing):**
   - Routes `256` Wormhole Specialist strands across `8` specialist domains (`16` batches × `16` strands × `8` domains = `128` warps per pass) packed in `524,288` bytes (`8,192` warp-aligned lossless NVFP4 E2M1 2:4 sparse tiles) across all `48` SMs / `384` warps / `12,288` threads (`OMMA.SF.SP.168128`).
   - Verified **`256/256` exact top-domain routes**, **`128/128` hardware sentinels (`0x04f4f403`)**, `top0_f32_hex=0x4a600000`, `route_tf=786.610 TF`, `fault=0x00000000`.
2. **Stage A.2 (Live 128-Cohort Poison-Gene Quarantine Gate):**
   - Evaluates `128` Wormhole gene cohorts (`96` clean Wormhole gene cohorts + `32` Byzantine poison-gene cohorts injecting tampered `OMH08`/forged-`3xx` patterns) in a single `524,288`-byte NVFP4 E2M1 2:4 sparse `OMMA.SF.SP.168128` pass.
   - Verified **`128/128` hardware sentinels (`0x04f4f403`)**, **`poison_quarantined=32/32` (`100%` detection, `false_neg=0`)**, **`clean_pass=96/96` (`0%` false positives, `false_pos=0`)**, `min_clean_f32=0x4b000000` (`+8,388,608.0`) vs `max_poison_f32=0xca000000` (`-2,097,152.0`), `scan_tf=932.065 TF`, `fault=0x00000000`.
3. **Stage B (Silicon Data-Sensitivity Negative Controls):**
   - Positive tile run (`pos_f32_hex=0xca900000`) vs inverted-sign tile run (`neg_f32_hex=0x49c00000`, sign bit flipped) vs zero-tile control (`zero_f32_hex=0x00000000`), `sentinel=0x04f4f403`, `fault=0x00000000`.
4. **Stage C (Full 48-SM `OMMA.SF.SP.168128` Sustained Sweep):**
   - `iters=4096` × `10` runs: `min_tf=987.308 TF`, `med_tf=988.644 TF`, **`peak_tf=996.557 TF` (`0.996 PFLOP/s`)**, `best_dt_us=3309`, `total_tflops=32.985`, `fault=0x00000000`.
   - `iters=8192` × `10` runs: `min_tf=974.258 TF`, `med_tf=984.515 TF`, `peak_tf=992.217 TF`, `best_dt_us=6648`, `total_tflops=65.970`, `fault=0x00000000`.
   - **Throughput:** **`wormhole_gene_routes_per_sec=486600097656`** (`486.60B` Wormhole gene routes/sec at `8`-domain × `128`-dim = `2,048` FLOPs/route on `1` GB10 chip) -> **`chips_for_1t_genes_per_sec=3`**.

## Verbatim Execution Transcript

```text
OMEGA_R10_GB10_SM121_WORMHOLE_WORLD_SENTINEL
  vfio_persist_va=0x00000010025d0000 persist_mib=256 tiles=8192 payload_bytes=524288 sms=48 warps=384 threads=12288
  stageA_wormhole_route PASS strands=256 domains=8 exact_routes=256 sentinels_ok=128 top0_f32_hex=0x4a600000 route_tf=786.610 sentinel=0x04f4f403 fault=0x00000000
  stageA_poison_quarantine PASS cohorts=128 clean_pass=96 poison_quarantined=32 false_pos=0 false_neg=0 sentinels_ok=128 min_clean_f32=0x4b000000 max_poison_f32=0xca000000 scan_tf=932.065 sentinel=0x04f4f403 fault=0x00000000
  stageB_silicon_ctrl PASS pos_f32_hex=0xca900000 neg_f32_hex=0x49c00000 zero_f32_hex=0x00000000 sentinel=0x04f4f403 fault=0x00000000
  stageC_sm121 iters=4096 runs=10 total_tflops=32.985 min_tf=987.308 med_tf=988.644 peak_tf=996.557 best_dt_us=3309 fault=0x00000000
  stageC_sm121 iters=8192 runs=10 total_tflops=65.970 min_tf=974.258 med_tf=984.515 peak_tf=992.217 best_dt_us=6648 fault=0x00000000
  scope=FULL_WORKLOAD_GPU_PASS workload_kind=gemm payload_bytes=524288 gemm_shape=48SMx384warp_OMMA168128 peak_sm121_tflops=996.557 peak_pflops=0.996 total_tflops=98.956 wormhole_gene_routes_per_sec=486600097656 chips_for_1t_genes_per_sec=3
OMEGA_R10_GB10_SM121_WORMHOLE_WORLD_SENTINEL: PASS
DMESG_BASE=2874 XID0=0 XID1=0 XID_DELTA=0 nvidia_mods=0
```

## Hardware Safety & Telemetry Gate

- `BOARD.md` protocol: verified prior `RELEASE`, posted `CLAIM gb10-sentinel-r10`, posted `RELEASE gb10-sentinel-r10` on `EXIT` trap; PID `105072` untouched; zero reboots; zero UEFI/SPI access.
- Fail-closed kernel check: `DMESG_BASE=2874`, `XID0=0`, `XID1=0`, `XID_DELTA=0`, `nvidia_mods=0`, `fault=0x00000000`.
- Verdict: **`FULL_WORKLOAD_GPU_PASS`**.
