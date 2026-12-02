# Rung 11 Pillar 1b Receipt — Native Apple Silicon `Darwin/arm64` Mach-O W^X Silicon Gene Compiler (`WORMHOLE_WX_MACOS_R11`)

- **Compiler Extension (`omc-epoll/omc.om`):** Added Darwin `SYS_munmap` (`73`), `SYS_mmap` (`197` + `MAP_ANON` `0x1000` translation + `x1` length reload across `svc #0x80`), `SYS_mprotect` (`74`), `mataddr` PIE `maptab` relocation, and `a64macos` `okm` allowlist for `mapnew`/`mapdrop`/`mapread`/`mapwrite`/`mapget`/`mapset`/`wxseal`/`wxcall`/`wxcallp`.
  - **Spark AArch64 Stage 1 == Stage 2 Fixpoint:** `25a262c2ac7929e0d3fb8c84d62b0ca4ee0afbed2ca4c9439fea51f27e8d09a8` (`PASS`).
  - **`x86linux` Cross-Compile:** `6a562a18c9f3c681adba1e79bda410d28b8f262607029b842a117b67f73186e4` (`PASS`).
  - **`a64macos` Cross-Compile (ad-hoc `codesign -s - -f`):** `bf9fed32d32c3c7c1fdeba97a3730f170184a833b8f425641db9065c70517453` (`PASS`).
- **Source:** `om/wormhole_wx_macos_r11.om` (100% pure seeded `OM-2`, zero C, zero `gcc`, zero `libc`, zero Wolfram).
- **Static Oracle (`omega-inspector scan --strict --json`):** `rc=0`, `verdict=CLEAN`, `functions=36`, `edges=59`, `max_regs=13`, `reg_over=0`, `eager_bounds=0`, `unbounded_while=0`, `call_cycles=0`, `zeon_retry_trap=0`.
- **Native Binary (`Mach-O 64-bit executable arm64`, ad-hoc `codesign -s - -f`):** `214bb958e515308994ff0256b95250955304875a3cecf2231d94408ee41ef129`.

## 1. Live Apple Silicon `Darwin/arm64` Results

| Metric | Measured Value |
|---|---|
| Host Architecture | Apple Silicon `arm64-darwin` (`16,384 B` pages) |
| W^X Sealing Path | `mapnew(-1, 0, 32768, PROT_READ\|PROT_WRITE, MAP_PRIVATE\|MAP_ANON)` → `wxseal` (`SYS_mprotect 74` `PROT_READ\|PROT_EXEC` + `DC CVAU/IC IVAU/ISB`) → `wxcall` |
| Sealed W^X Geometry | `50 × 32 KiB` blocks = **`100 × 16 KiB` pages** (`56` genes/block, `512 B` stride = `2,800` real unseen genes) |
| Genes Decoded (`gene16` / `gene24` / `escape`) | **`2,800`** (`2,093` / `483` / `224`) |
| Bit-Exact Parity (`wx_diffs`) | **`0 / 2,800`** |
| `exec_digest` (4-ISA Parity Anchor) | **`0xdb8e60de94fbb2de`** |
| `RWX` Transitions | **`0`** (`RW -> RX` strict two-phase) |
| 280,000-Gene Silicon Speedup (`wxcall` vs `interp`) | `21 ns/gene` vs `82 ns/gene` (**`3.85×`**) |
| Negative Controls (`4/4`) | `tamper=89`, `ver=68`, `wx=88`, `busy=87`, **`poison_exec=0`** |

## 2. Verbatim Output

```text
R11_WORMHOLE_WX_MACOS PASS
  arch=arm64-darwin page_bytes=16384 wx_blocks=50 wx_pages_16k=100 genes_decoded=2800 gene16=2093 gene24=483 escape=224
  wx_diffs=0 exec_digest=0xdb8e60de94fbb2de wx_rwx_transitions=0
  bench_280k_wx_ns_per_gene=21 interp_ns_per_gene=82 speedup_x100=385
  neg_ctrls=4/4 (tamper=89 ver=68 wx=88 busy=87 poison_exec=0)
```
