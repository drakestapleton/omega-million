# Rung 9 Live 1-PFLOP GB10 SM121 Byzantine Droid Anomaly & Cohort Quarantine Receipt

- **Date (UTC):** `2026-12-02`
- **Host / Silicon:** DGX Spark (`spark`, ARM64 Grace 20-core + NVIDIA Blackwell GB10 `SM121`, `48` SMs / `384` warps / `12,288` threads)
- **Driver Path:** 100% Pure Seeded `OM-2` userspace VFIO (`/tmp/omega_vfio_kern.shm` on persistent daemon `omega-vfio-compute-32g-v3` PID `105072`, untouched; zero CUDA, zero `nvidia.ko`, zero C/GCC/libc, zero Wolfram)
- **Audit Scope Tags:** `scope=FULL_WORKLOAD_GPU_PASS` `workload_kind=gemm` `payload_bytes=524288` `gemm_shape=48SMx384warp_OMMA168128` `XID_DELTA=0` `nvidia_mods=0`

## Artifacts & Integrity

| Artifact | SHA-256 | Notes |
| --- | --- | --- |
| `om/gb10_droid_sentinel_r9.om` (staged `/tmp/om-r9-stage/gb10_droid_sentinel_r9.om`) | `062e11a01b6cab0edd8f84bf098d5f7c21906db0e5a237a578faf8ad262e97a1` | Standalone pure-`OM-2` binary; compiles cleanly on `aarch64` (`32K`) and `target x86linux` (`217K`) |
| `gb10_droid_sentinel_r9` (`aarch64` ELF on Spark) | `00b4ad7088352ad5deb9da2d61044bcf3a9bb4136ca0abcc54931e4857ea14b7` | Built via `omc-epoll` (`06932d52...`) |

### Static Audit (`omega-inspector`)

```json
{"tool":"omega-inspector","command":"scan","engine":"pnp","rc":0,"verdict":"CLEAN","functions":53,"edges":102,"max_regs":11,"reg_warn":0,"reg_over":0,"param_over6":0,"decl_after_fn":0,"nested_new":0,"long_ident":0,"eager_bounds":3,"unbounded_while":0,"witt_xor_guard":1,"call_cycles":0,"zeon_retry_trap":0}
```

## Live GB10 SM121 End-to-End Execution Transcript

1. **Stage A (Live 128-Cohort Byzantine Anomaly & Quarantine Gate):**
   - Evaluates `128` live droid-cell cohorts (`96` clean cohorts + `32` Byzantine/poisoned cohorts) in a single `524,288 B` (`8,192 × 64 B`) warp-aligned lossless NVFP4 E2M1 2:4 sparse SM121 `OMMA.SF.SP.168128` pass across all `48` SMs / `384` warps / `12,288` threads.
   - Verifies `128/128` hardware sentinels (`0x04f4f403`) and `fault=0x0`, quarantining cohorts with hardware IEEE-754 F32 trust score `< 0.0` (`sign bit = 1`):
     - **`byz_quarantined=32/32` (`100%` Byzantine detection, `false_neg=0`)**
     - **`clean_pass=96/96` (`0%` false positives, `false_pos=0`)**
     - Hardware F32 separation gap: **`min_clean_f32=0x4b000000` (`+8,388,608.0`)** vs **`max_byz_f32=0xca000000` (`-2,097,152.0`)**.
2. **Stage B (Silicon Data-Sensitivity & Negative Controls):**
   - Positive tile run (`0xca900000`) vs inverted-sign tile run (`0x49c00000`) vs zero-tile control (`0x00000000`), `sentinel=0x04f4f403`, `fault=0x00000000`.
3. **Stage C (Sustained 48-SM `OMMA.SF.SP.168128` Anomaly-Scoring Sweep):**
   - `iters=4096` x `10` runs: `min=917.547 TF`, `med=934.716 TF`, `peak=943.883 TF`, `best_dt_us=3494`, `fault=0x0`.
   - `iters=8192` x `10` runs: `min=880.359 TF`, `med=962.985 TF`, **`peak=972.761 TF` (`0.973 PFLOP/s`)**, `best_dt_us=6781`, `total_tflops=98.956`, `fault=0x0`.
   - **Throughput:** **`474,980,957,031` cohort anomaly checks/sec** (`474.98B/s`, `8-feature × 128-dim` = `2,048` FLOPs/cohort) on **1** GB10 chip.

```text
OMEGA_R9_GB10_SM121_BYZANTINE_DROID_SENTINEL
  vfio_persist_va=0x00000010025d0000 persist_mib=256 tiles=8192 payload_bytes=524288 sms=48 warps=384 threads=12288
  stageA_byz_quarantine PASS cohorts=128 clean_pass=96 byz_quarantined=32 false_pos=0 false_neg=0 min_clean_f32=0x4b000000 max_byz_f32=0xca000000 scan_tf=187.904 sentinel=0x04f4f403 fault=0x00000000
  stageB_silicon_ctrl PASS pos_f32_hex=0xca900000 neg_f32_hex=0x49c00000 zero_f32_hex=0x00000000 sentinel=0x04f4f403 fault=0x00000000
  stageC_sm121 iters=4096 runs=10 total_tflops=32.985 min_tf=917.547 med_tf=934.716 peak_tf=943.883 best_dt_us=3494 fault=0x00000000
  stageC_sm121 iters=8192 runs=10 total_tflops=65.970 min_tf=880.359 med_tf=962.985 peak_tf=972.761 best_dt_us=6781 fault=0x00000000
  scope=FULL_WORKLOAD_GPU_PASS workload_kind=gemm payload_bytes=524288 gemm_shape=48SMx384warp_OMMA168128 peak_sm121_tflops=972.761 peak_pflops=0.972 total_tflops=98.956 cohorts_scored_per_sec=474980957031
OMEGA_R9_GB10_SM121_BYZANTINE_DROID_SENTINEL: PASS
DMESG_BASE=2972 XID0=0 XID1=0 XID_DELTA=0 nvidia_mods=0
```

## Hardware Safety & Telemetry Gate

- `BOARD.md` protocol: waited for prior `RELEASE`, posted `CLAIM agy-omega-million-r9`, posted `RELEASE agy-omega-million-r9` on `EXIT` trap; PID `105072` untouched; zero reboots; zero UEFI/SPI access.
- Fail-closed kernel check: `DMESG_BASE=2972`, `XID0=0`, `XID1=0`, `XID_DELTA=0`, `nvidia_mods=0`, `fault=0x0`.
- Verdict: **`FULL_WORKLOAD_GPU_PASS`**.
