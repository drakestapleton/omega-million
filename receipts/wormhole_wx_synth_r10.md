# Rung 10 Pillar 1 Receipt — Native W^X ARM64 Silicon Stencil Compiler, Dual-Slot 2 MiB HugeTLB `OMBS01` & 100-Rotation Soak (`WORMHOLE_WX_SYNTH_R10`)

- **Source:** `om/wormhole_wx_synth_r10.om` (`sha256=e43f9edc2bc223cb62c886cf992b452d3202b6a30fe4c162c2a4099c1db97cc3`)
- **Static Oracle (`omega-inspector scan --strict --json`):** `rc=0`, `verdict=CLEAN`, `functions=49`, `edges=81`, `max_regs=14`, `reg_over=0`, `eager_bounds=0`, `unbounded_while=0`, `call_cycles=0`, `zeon_retry_trap=0`
- **Binary (`aarch64` static ELF via self-hosted `omc-epoll` fixpoint `0a822d03...`, zero C, zero `gcc`, zero `libc`, zero Wolfram):** `wormhole_wx_synth_r10` (`61,848 B`, `sha256=bd95aacf1c7e50858fda6085e5c13941235bf1ba67d285f5ca2f45dda44c39fa`)
- **Staged Real Data Inputs:**
  - `coevolved_256.sp2pack` (`937,984 B`, `sha256=0017ceed276710061c3a5c1014d774b368bd0a38816b2bf12eecc2fbc6007598`)
  - `basis_16.omb` (`80 B`, `sha256=9e4aae9dfb70af8b3ed1f3eb8278c70cdbefb89304c74354dd269a5fc83365c7`)
  - `heldout_genes.omz` (`52,204 B`, `2,800` real unseen genes, `sha256=40089e2ec8ff009155e01a506ee7467b39472193c06332fb11f7f8ed3e7b8cd3`, reference `exec_digest=0xdb8e60de94fbb2de`)

## 1. Cross-Architecture Hardware Verification Summary (Spark ARMv9.2 + Pi 5 `hub` ARMv8.2)

| Metric | DGX Spark (`ARMv9.2`, 2 MiB HugeTLB) | Raspberry Pi 5 `hub` (`ARMv8.2`, `Linux 7.0.0-1023-raspi`) |
|---|---|---|
| Binary SHA-256 | `bd95aacf1c7e50858fda6085e5c13941235bf1ba67d285f5ca2f45dda44c39fa` | `bd95aacf1c7e50858fda6085e5c13941235bf1ba67d285f5ca2f45dda44c39fa` (bit-exact same ELF) |
| Genes Decoded (`gene16` / `gene24` / `escape`) | `2,800` (`2,093` / `483` / `224`) | `2,800` (`2,093` / `483` / `224`) |
| Sealed W^X Geometry | `400 × 4 KiB` pages (`50 × 32 KiB` `memfd` blocks, `7` genes/page, `512 B` stride) | `400 × 4 KiB` pages (`50 × 32 KiB` `memfd` blocks, `7` genes/page, `512 B` stride) |
| Bit-Exact Parity (`wx_diffs`) | **`0 / 2,800`** | **`0 / 2,800`** |
| `exec_digest` | **`0xdb8e60de94fbb2de`** | **`0xdb8e60de94fbb2de`** |
| W^X `/proc/self/maps` Audit | `maps_rx_found=1`, **`maps_rwx_count=0`** | `maps_rx_found=1`, **`maps_rwx_count=0`** |
| 280,000-Gene Silicon Speedup (`wxcall` vs `interp`) | `5 ns/gene` vs `51 ns/gene` (**`10.21×`**) | `47 ns/gene` vs `161 ns/gene` (**`3.41×`**) |
| Dual-Slot 2 MiB L2 `OMBS01` Frame | `1,875,968 B < 2,097,152 B` (`221,184 B` spare, **`hugetlb=1`**) | `1,875,968 B < 2,097,152 B` (`221,184 B` spare, `hugetlb=0`) |
| Epoch `1->2` Interleaved Stream (`5,600` genes) | **`5,600 / 5,600` (`0` drops)** | **`5,600 / 5,600` (`0` drops)** |
| `7/7` Colluding Bloat Refusal (`occ=2`) | **`rc=74`** | **`rc=74`** |
| 100-Rotation W^X Soak | `max_rwx=0`, `fd_before=3 == fd_after=3` (`fd_delta=0`), `rss_before_kb=1276 == rss_after_kb=1276` (**`rss_delta_kb=0`**) | `max_rwx=0`, `fd_before=3 == fd_after=3` (`fd_delta=0`), `rss_before_kb=1272 == rss_after_kb=1272` (**`rss_delta_kb=0`**) |
| Negative Controls (`6/6`) | `tamper=89`, `ver=68`, `wx=88`, `busy=87`, `bloat=74`, `stale_key_401=100/100`, **`poison_exec=0`** | `tamper=89`, `ver=68`, `wx=88`, `busy=87`, `bloat=74`, `stale_key_401=100/100`, **`poison_exec=0`** |

## 2. Verbatim Spark ARMv9.2 2 MiB HugeTLB Output

```text
R10_WORMHOLE_WX_SYNTH PASS
  genes_decoded=2800 gene16=2093 gene24=483 escape=224
  wx_pages=400 genes_per_page=7 wx_diffs=0 exec_digest=0xdb8e60de94fbb2de maps_rx_found=1 maps_rwx_count=0
  bench_280k_wx_ns_per_gene=5 interp_ns_per_gene=51 speedup_x100=1021
  dual_l2_bytes=1875968 l2_spare_bytes=221184 hugetlb=1 epoch_promoted=1->2 interleaved_5600_ok=5600 bloat_7of7_refused_rc=74
  soak_rotations=100 max_rwx=0 fd_before=3 fd_after=3 rss_before_kb=1276 rss_after_kb=1276 rss_delta_kb=0
  neg_ctrls=6/6 (tamper=89 ver=68 wx=88 busy=87 bloat=74 stale_key_401=100/100 poison_exec=0)
```

## 3. Verbatim Unfiltered Spark `strace -f` Zero-File / Zero-Subprocess Audit

```text
MARKER_ZERO_FILE_START
MARKER_ZERO_FILE_END
db8e60de94fbb2de
STRACE_WINDOW_COUNTS: {'memfd_create': 50, 'ftruncate': 50, 'mmap': 50, 'close': 50, 'mprotect': 50}
  openat=0
  unlinkat=0
  execve=0
  fork=0
  clone=0
```

## 4. Verbatim Native Raspberry Pi 5 `hub` ARMv8.2 Output

```text
Linux hub 7.0.0-1023-raspi #23-Ubuntu SMP PREEMPT_DYNAMIC Sat Oct 31 00:19:11 UTC 2026 aarch64 GNU/Linux
bd95aacf1c7e50858fda6085e5c13941235bf1ba67d285f5ca2f45dda44c39fa  wormhole_wx_synth_r10
R10_WORMHOLE_WX_SYNTH PASS
  genes_decoded=2800 gene16=2093 gene24=483 escape=224
  wx_pages=400 genes_per_page=7 wx_diffs=0 exec_digest=0xdb8e60de94fbb2de maps_rx_found=1 maps_rwx_count=0
  bench_280k_wx_ns_per_gene=47 interp_ns_per_gene=161 speedup_x100=341
  dual_l2_bytes=1875968 l2_spare_bytes=221184 hugetlb=0 epoch_promoted=1->2 interleaved_5600_ok=5600 bloat_7of7_refused_rc=74
  soak_rotations=100 max_rwx=0 fd_before=3 fd_after=3 rss_before_kb=1272 rss_after_kb=1272 rss_delta_kb=0
  neg_ctrls=6/6 (tamper=89 ver=68 wx=88 busy=87 bloat=74 stale_key_401=100/100 poison_exec=0)
```
