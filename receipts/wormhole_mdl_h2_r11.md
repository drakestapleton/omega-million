# Rung 11 Pillar 2 Receipt — Hierarchical Multi-Level MDL Basis-Swarm Co-Evolution on Real 28k Vault (`WORMHOLE_MDL_H2_R11`)

- **Source:** `om/wormhole_mdl_h2_r11.om` (`sha256=fca858b473b98adb82a4b897ab2708000c817b2b8611b20f0724c3c8e4af8601`, 100% pure seeded `OM-2`, zero C, zero `gcc`, zero `libc`, zero Wolfram).
- **Static Oracle (`omega-inspector scan --strict --json`):** `rc=0`, `verdict=CLEAN`, `functions=50`, `edges=76`, `max_regs=13`, `reg_over=0`, `eager_bounds=0`, `unbounded_while=0`, `call_cycles=0`, `zeon_retry_trap=0`.
- **Binary (`aarch64` static ELF on DGX Spark):** `wormhole_mdl_h2_r11` (`sha256=c243272bb2a880a0c09cfd1841941c86381da9c48f02622433988a1f3a356610`).
- **Dataset (0% Sibling Leakage):** `/home/drakestapleton/workspace/zenodo/build/vault_28k.omv` (`25,200` train / `2,800` unseen held-out) + `clusters_256.omc` (`256` specialists).

## 1. Equal-Budget (`<= 937,984 B`, Dual-Slot `< 2 MiB` L2) Multi-Level MDL Sweep

| Regime | Macros | Syms | Contexts | W4 Dequant | Swarm Bytes | Dual-Slot L2 | Train MDL Drop | Train rANS Bits (`2,800` tr) | Held-Out RT | `OMGENE16` | `OMGENE24` | **Escape (`/2,800`)** | Wire Bytes | `carry_drift` | `exec_digest` |
|---|---:|---:|---:|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---|
| R0 (Baseline) | `16` | `32` | `225` | `16q+1` | `937,984` | `1,875,968` | `208,375` | `160,848` | `2,800/2,800` | `2,093` | `483` | `224 (8.00%)` | `52,204` | `0` | `0xdb8e60de94fbb2de` |
| R1 (H2-MDL) | `32` | `48` | `150` | `16q+1` | `937,984` | `1,875,968` | `259,951` | **`159,416`** | `2,800/2,800` | `2,086` | `466` | `248 (8.86%)` | `52,573` | `0` | `0xdb8e60de94fbb2de` |
| R2 (H2-MDL) | `48` | `64` | `112` | `16q+1` | `933,888` | `1,867,776` | `288,782` | `160,016` | `2,800/2,800` | `2,055` | `486` | `259 (9.25%)` | `52,907` | `0` | `0xdb8e60de94fbb2de` |
| R3 (Smooth W4) | `16` | `32` | `225` | `4q+1` | `937,984` | `1,875,968` | `208,375` | `165,368` | `2,800/2,800` | **`2,097`** | **`495`** | **`208 (7.43%)`** | **`51,903`** | `0` | `0xdb8e60de94fbb2de` |
| R4 (H2+Smooth) | `32` | `48` | `150` | `4q+1` | `937,984` | `1,875,968` | `259,951` | `164,928` | `2,800/2,800` | `2,088` | `484` | `228 (8.14%)` | `52,193` | `0` | `0xdb8e60de94fbb2de` |
| R5 (H2+Smooth) | `48` | `64` | `112` | `4q+1` | `933,888` | `1,867,776` | `288,782` | `166,000` | `2,800/2,800` | `2,053` | `508` | `239 (8.54%)` | `52,555` | `0` | `0xdb8e60de94fbb2de` |
| R6 (H2+Med) | `32` | `48` | `150` | `6q+1` | `937,984` | `1,875,968` | `259,951` | `162,320` | `2,800/2,800` | `2,093` | `475` | `232 (8.29%)` | `52,228` | `0` | `0xdb8e60de94fbb2de` |

## 2. Honest Scientific Findings & Invariants

- **Strict In-Sample vs Blind Held-Out Finding:** Under the fixed equal-budget `937,984 B` (`7,200` W4 cells/specialist) L2 constraint, expanding macros from `16 -> 32 -> 48` monotonically improves training MDL rank drop (`208,375 -> 259,951 -> 288,782`) and minimizes in-sample training rANS bits at `macros=32` (`159,416` bits), **but** trading context slots (`225 -> 150 -> 112`) for wider alphabets increases unseen held-out context collisions (`escape`: `224 -> 248 -> 259` under `16q+1`). Conversely, keeping `225` contexts (`16` macros) and smoothing the W4 Laplace floor (`4q+1`, zero extra bytes in the `937,984 B` swarm) cuts the unseen held-out Escape tail from **`224/2,800` (`8.00%`) to `208/2,800` (`7.43%`, `-16` escapes)** and reduces total wire bytes from `52,204 B` to **`51,903 B` (`-301 B`)** while raising `OMGENE16` (`2,093 -> 2,097`) and `OMGENE24` (`483 -> 495`).
- **Safety & Losslessness (7/7 Regimes):** `2,800/2,800` bit-exact lossless round-trip, **`exec_digest=0xdb8e60de94fbb2de`**, **`carry_drift=0`**, bloat macro (`occ=2`) refused **`rc=74`**, and dual-slot `2 * swarm_bytes <= 1,875,968 B < 2,097,152 B` (`2 MiB` private L2 fit).

## 3. Verbatim Spark Output

```text
R11_WORMHOLE_MDL_H2 PASS
  REGIME macros=16 syms=32 ctx=225 swarm_bytes=937984 dual_l2_bytes=1875968 train_mdl_drop=208375 train_bits=160848 rt_exact=2800 gene16=2093 gene24=483 escape=224 wire_bytes=52204 carry_drift=0 exec_digest=0xdb8e60de94fbb2de
  REGIME macros=32 syms=48 ctx=150 swarm_bytes=937984 dual_l2_bytes=1875968 train_mdl_drop=259951 train_bits=159416 rt_exact=2800 gene16=2086 gene24=466 escape=248 wire_bytes=52573 carry_drift=0 exec_digest=0xdb8e60de94fbb2de
  REGIME macros=48 syms=64 ctx=112 swarm_bytes=933888 dual_l2_bytes=1867776 train_mdl_drop=288782 train_bits=160016 rt_exact=2800 gene16=2055 gene24=486 escape=259 wire_bytes=52907 carry_drift=0 exec_digest=0xdb8e60de94fbb2de
  REGIME macros=16 syms=32 ctx=225 swarm_bytes=937984 dual_l2_bytes=1875968 train_mdl_drop=208375 train_bits=165368 rt_exact=2800 gene16=2097 gene24=495 escape=208 wire_bytes=51903 carry_drift=0 exec_digest=0xdb8e60de94fbb2de
  REGIME macros=32 syms=48 ctx=150 swarm_bytes=937984 dual_l2_bytes=1875968 train_mdl_drop=259951 train_bits=164928 rt_exact=2800 gene16=2088 gene24=484 escape=228 wire_bytes=52193 carry_drift=0 exec_digest=0xdb8e60de94fbb2de
  REGIME macros=48 syms=64 ctx=112 swarm_bytes=933888 dual_l2_bytes=1867776 train_mdl_drop=288782 train_bits=166000 rt_exact=2800 gene16=2053 gene24=508 escape=239 wire_bytes=52555 carry_drift=0 exec_digest=0xdb8e60de94fbb2de
  REGIME macros=32 syms=48 ctx=150 swarm_bytes=937984 dual_l2_bytes=1875968 train_mdl_drop=259951 train_bits=162320 rt_exact=2800 gene16=2093 gene24=475 escape=232 wire_bytes=52228 carry_drift=0 exec_digest=0xdb8e60de94fbb2de
  TRAIN_SELECTED_WINNER macros=32 escape=248/2800 bloat_refused_rc=74
```
