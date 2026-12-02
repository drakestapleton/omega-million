# omega-million — Pure Seeded Omega (OM-2) Million Users Challenge Server

**What this unlocks:** Standard web servers (C#, Go, Rust, Node, Java, Python) spend gigabytes of RAM on runtimes, garbage collectors, `libc`, `libpq`, `zlib`, `liburing`, and reverse proxies just to shuttle JSON between users and PostgreSQL. `omega-million` is a **100% pure seeded Omega (OM-2)** HTTP/1.1 + PostgreSQL v3 + RFC 1952 `gzip` + HS256 JWT + native Linux `io_uring` server compiled straight to a **156 KiB static AArch64 ELF** (and **951 KiB static x86-64 ELF**) with **zero C, zero `gcc`, zero `libc`, zero `libpq`, zero `zlib`, zero `liburing`, and zero OpenSSL**.

**The everyday analogy:** Most servers run a massive front-of-house management layer just to carry orders between diners and the kitchen. `omega-million` bolts every table straight to the kitchen over native Linux `io_uring` submission/completion rings, an inline ARMv8.1 silicon `gzip` encoder (`gzpack`, `1.27 GB/s`), and pipelined binary PostgreSQL lanes — holding **750,000 live concurrent users on 1 CPU core (`0` errors, `34.10 MiB` RAM)**, **1,300,000 live concurrent users across a full official 5-minute hold on strictly 2 CPU cores (`CPU 0` & `CPU 1`) with `0` errors (`19,638,816` requests, `p95 = 81.52 ms`, `p99 = 261.12 ms`, `66.63 MiB` RAM / `53.7 bytes/user`)**, and **1,800,000 live concurrent users across a full official 5-minute hold on strictly 4 CPU cores (`CPU 0..3`, `27,170,790` requests, `0.005%` errors, `p95 = 309.25 ms`, `p99 = 803.82 ms`, `126.14 MiB` RAM / `73.5 bytes/user`)**.

---

## Rung 7 — "Omega Singularity Fabric" (50M Stateless Users, 66.7× `W^X` Hardware Crypto, 2M 5-Minute 3-Zone Hold, 5-Continent Partition-Healing Mesh & Live Fused GB10 Ranking)

**What Rung 7 unlocks for you:** Rung 6 proved that pure seeded Omega (`OM-2`) could reach 10 million stateless users, 5-continent causal replication, and 0.974-PFLOP/s standalone Blackwell GPU ranking — but four real physical bottlenecks remained: scalar software HMAC-SHA256 overhead, synchronous per-write `fdsync` stalls above 1.5M TCP users, 50,000-user global mesh saturation (`980.8 ms`), and decoupled GPU ranking. **Rung 7 ("Omega Singularity Fabric")** engineers around all four bottlenecks in **100% pure seeded `OM-2`** (zero C, zero `gcc`, zero `libc`, zero `nvidia.ko`, zero CUDA, **zero Wolfram**) — audited cleanly by pure-`OM-2` `omega-inspector` (`9/9 CLEAN`) and kernel-verified in standalone **Lean 4.36.0** (`52/52` theorems, `10/10` broken-model controls).

**The everyday analogy:** Think of Rung 6 as a bullet train that still stopped at every station to hand-sign paper receipts and load cargo onto a separate freight truck for GPU sorting. Rung 7 stamps tamper-proof crypto keys straight into read-only silicon hardware instructions (`W^X` ARMv8-Crypto `SHA256H`, **66.71× faster** on Spark and **71.48× faster** on Raspberry Pi 5), funnels writes through a lock-free 16-lane conveyor belt (`OMEGA-MEMO v2` SPSC group-commit) so **2,000,000 live TCP users** clear a full 5-minute zero-loopback hold with `0` errors, packs **50,000,000 distinct authenticated full-CRUD users** into **`96.03 MiB` (`2.01 bytes/user`)**, heals a live severed continent automatically (`OMAE01`), and wires live **Blackwell GB10 SM121** tensor ranking straight into `GET /feed/ranked` and `GET /om/rank`.

| Pillar | Breakthrough & Scope | Verified Hardware / Network Receipt | Outcome |
|---|---|---|---|
| **0. Compiler (`omc-epoll`)** | Fixed register-slot clobber for bounds-checked `wxcallp` (opcode `254`, AArch64 + x86-64) | Stage 1 == Stage 2 fixpoint (`06932d52bae2...`), `x86_64` cross-compile PASS (`262 KiB`) | **PASS** |
| **1. Live `W^X` ARMv8-Crypto PE (`om/wx_sha256_pe.om`)** | Zero-data-RAM sealed RX `SHA256H/H2/SU0/SU1` kernels (`752 B` `wx_sha256_blk`, `1,328 B` `wx_hmac24`, keys baked in RX literal pools, `maps_rwx_count=0`, zero-downtime `slot0 <-> slot1` key rotation, pure-`OM-2` `x86_64` fallback) | **Spark Grace (`sha2`):** `10,000,000` calls **`61 ns/call` vs `4,117 ns` (`66.71×` speedup)**, JWT 1-blk `7.29×`; **Pi 5 (`Cortex-A76`):** **`96 ns/call` vs `6,910 ns` (`71.48×` speedup)**; NIST FIPS 180-4 (`3/3`), RFC 4231 (`2/2`), `1,000,000/1,000,000` parity (`0xdfae0879ec389f96`), old-key `401`, `rc=88/89` (`receipts/wx_crypto_pe_r7.txt`) | **PASS (66.7×–71.5×)** |
| **2. `OMEGA-MEMO v2` Lock-Free SPSC Committer (`om/memo_engine.om`)** | 16 per-worker lock-free SPSC rings (`212,000,000 B` SHM) drained by 1 dedicated group-commit `pwrite` + `fdsync` committer | 1-core wire `OMEGA_MEMO=1` **`59,575 req/s` (`2.90×` vs R6 `20,517`, `0` err)** (`receipts/bench_memo_r7_1c_wire.txt`); **Spark 3-zone 6c zero-loopback (`lo_delta=0B/0B`):** `1.6M` **`PASS`** (`p95=67.47 ms`, `0` err); **`2,000,000` users full 5m hold `PASS` (`30,148,090` reqs, `0` err, `77,291.1 req/s`, `p50=0.29 ms`, `p95=160.36 ms`, `p99=819.97 ms`, `469.79 MiB`)** (`receipts/3zone_r7_memo1_6c_2000000_5m_summary.txt`); `OMEGA_MEMO=2` PG-backed 1.5M–2.0M receipts also committed honestly | **PASS (2M 5m 0-err)** |
| **3. `OMST02` Full-CRUD Stateless Wire (`om/omega_stateless_r7.om`)** | Fuses `wx_hmac24` (`maps_rwx_count=0`) with `2 B/user` (`ushort`) monotonic anti-replay across `50,331,648` slots (`0` TCP sockets, live `FEED/POST/LIKE/CREATE`, `<= 1,400 B` `OMFD01`+`gzpack` MTU-1500 replies) | **Spark 3-zone 6c MTU-1500 (`lo_delta=0B/0B`):** **`50,000,000` distinct authenticated users (`0` err, `293,709.9 req/s`, `p50<=30 us`, `p95<=70 us`, `p99<=240 us`, `96.03 MiB` = `2.01 B/user`, `1,000/1,000` `401` & `409`)** (`receipts/bench_stateless_r7_50m_3zone.md`). **Physical Gigabit LAN (Pi 5 `hub` 2c <-> Spark):** **`1,000,000` distinct users (`0` err, `29,316.9 req/s` = `2.15×` R6, `p50<=250 us`, `p95<=360 us`, `2.20 MiB` = `2.31 B/user`)** (`receipts/bench_stateless_r7_lan_pi5.md`) | **PASS (50M users)** |
| **4. 5-Continent Dual-Transport Partition-Healing Mesh (`om/omega_mesh_r7.om`)** | `315 KiB` `x86linux` static ELF across **7 live GCP `e2-micro` regions / 5 continents**: `25 ms` group-commit WAL, dual HTTP/1.1 TCP + `OMST02` UDP, in-protocol `OMAE01` partition-heal (zero `iptables`) | **Test A (`50,000` TCP, `10k`/cont × 5):** **5/5 continents `PASS` (`0.0000%` err, `109,841` reqs, `p50=0.21 ms`, `p95=1.48 ms` — `662.7×` faster than R6's `980.8 ms` FAIL!)**, 7/7 root `0x738ab74f7a3c304f`. **Test B (`500,000` `OMST02` UDP):** `500,000/500,000` OK (`0` err, `p95=0.28–0.39 ms`, `0` TCP sockets, 7/7 `0x72611e8388627c96`). **Test C (Asia Partition-Heal + Tamper):** live JP partition divergence (`0x8adf...` != `0xe607...`) -> `OMAE01` **7/7 bit-identical heal (`0xfe85b8410eb04cef`)**, tamper `bad_deltas: 0->1`, 7/7 full teardown verified (`receipts/gcp_omnet_r7_5continent_mesh.md`) | **PASS (663× + 500k + 7/7 Heal)** |
| **5. Live Fused GB10 SM121 Feed Ranking (`om/gb10_live_rank.om`)** | Linked directly into `omega-million` (`GET /feed/ranked` gzip JSON `462 B` & `GET /om/rank` gzip `OMFD01` `149 B`), live `524,288 B` (`8,192`-tile) NVFP4 2:4 sparse `OMMA.SF.SP.168128` over persistent VFIO (`/tmp/omega_vfio_kern.shm`) | Live `[3,2,1] -> [2,3,1]` tensor re-ranking (`928.691 TF/s` cold / **`974.007 TF/s` warm HTTP**, fail-closed `503` when `OMEGA_GB10_RANK=0`); Stage B pos/neg/zero + `0x04f4f403` PASS; Stage C 48-SM sustained **`967.487 TFLOP/s` (`0.967 PFLOP/s`) peak**, `188.96B` feed ranks/s, **`scope=FULL_WORKLOAD_GPU_PASS`**, `workload_kind=gemm`, `payload_bytes=524288`, **`XID_DELTA=0`**, **`nvidia_mods=0`** (`receipts/gb10_live_fused_rank_r7.md`) | **PASS (Fused 0.967 PFLOP/s)** |
| **6. Formal Lean 4 + `omega-inspector` + Paper #108 (Zero Wolfram)** | Standalone `docs/proofs/OmegaMillionSingularityLaw.lean` (`52` theorems = `42` positive + `10` `neg_ctrl_*`) + `omega-inspector scan --strict` (`9/9 CLEAN`) + **Proof-Carrying `OMSC01` Paper #108** ([Zenodo `10.5281/zenodo.24738111`](https://zenodo.org/records/24738111), Concept `24738110`, 4-node bit-exact `24be4731...`, Owl Library `103/103`) | Lean `4.36.0` **`0` errors, `0` warnings, `0 sorry`, `0 native_decide`**, standard core axioms only (`receipts/lean4_singularity_verify.txt`); `omega-inspector` `9/9 CLEAN` (`receipts/omega_inspector_r7_checks.md`); Zenodo **`HTTP 200`** | **PUBLISHED (HTTP 200)** |

---

## Rung 6 — "Omega Hyper-Circuit" (5-Pillar Pure-`OM-2` Breakthroughs)

**What Rung 6 unlocks beyond standard human web stacks:** Conventional high-scale backends hit five hard walls — per-request SQL/JSON re-compression overhead, per-user Linux kernel TCP socket RAM (`~4–8 KiB/user`), cross-continent speed-of-light write latency (`~200–2,100 ms`), static compiled dispatch vs safe runtime code specialization, and closed-source CUDA/driver stacks for GPU feed ranking. **Rung 6 ("Omega Hyper-Circuit")** engineers around all five walls in **100% pure seeded `OM-2`** (zero C, zero `gcc`, zero `libc`, zero `nvidia.ko`, zero CUDA) with standalone **Lean 4.36.0** proofs and **Wolfram** verification:

| Pillar | Breakthrough & Scope | Verified Hardware / Network Receipt | Outcome |
|---|---|---|---|
| **0. Compiler (`omc-epoll`)** | Extended pure-`OM-2` compiler with `sendto`, `recvfrom`, `wxseal` (`RW->RX` + ARM64 `DC CVAU/IC IVAU/ISB`), `wxcall` on AArch64 + x86-64 | Stage 1 == Stage 2 fixpoint (`585db8b2...`), live UDP + `W^X` silicon test `rc=0` | **PASS** |
| **1. `OMEGA-MEMO`** | Shared-memory lock-free seqlock + pre-compressed `gzpack` slabs (`OMEGA_MEMO=2`: real PG 18.7 writes + zero-recompression reads; `OMEGA_MEMO=1`: pure zero-SQL pre-allocated `fdsync` WAL + `SIGKILL` crash replay) | `42/42` PASS on modes `0/1/2`; `SIGKILL` WAL replay PASS; 1-core wire **`67,103 req/s` (`+65.86%` vs Rung 5 `40,458`, `0` err)**; 3-zone `1.5M`/`1.6M` **`0` err across `11.2M–11.9M` reqs**, **`p50 = 0.25–0.26 ms`** (`14.0–17.2×` lower p50, `lo_delta = 0B/0B`, `p95 = 408–742 ms` TCP-connect bounded; `OMEGA_MEMO=1` `20,517 req/s` 1c wire, sync-`fdsync` bounded at `1.6M+`) (`receipts/bench_memo_1c_wire.txt`, `receipts/3zone_memo2_6c_1500000_summary.txt`, `receipts/3zone_memo2_6c_1600000_summary.txt`) | **PASS** |
| **2. `OMST01` Stateless Wire** | Zero-kernel-socket-RAM authenticated UDP (`1` `SO_REUSEPORT` UDP socket/core, `0` TCP sockets/user, 32 B RFC 2104 HMAC-SHA256 -> `<= 1,400 B` pre-compressed `OMFD01`+`gzpack` single MTU-1500 frame, `4 B/user` anti-replay) | **Spark 3-zone MTU-1500 (`lo_delta = 0B/0B`):** **`10,000,000` distinct authenticated users (`0` err, `72,776 req/s`, `p50 <= 60 us`, `p95 <= 180 us`, `38.45 MiB` = `4.03 B/user`, `1,000/1,000` forged-MAC `401`)** (`receipts/bench_stateless_10m_3zone.md`). **Physical 2-box Gigabit LAN (Spark <-> Pi 5 `hub`):** **`200,000` distinct users (`0` err, `p50 = 240 us`, `p95 <= 400 us`, `956 KiB` = `4.89 B/user`, `1,000/1,000` `401`)** (`receipts/bench_stateless_lan_pi5.md`) | **PASS (10M users)** |
| **3. 5-Continent Causal Delta Mesh** | Active-active `omega-mesh` (`203 KiB` `x86linux`) across **7 live GCP OMNET `e2-micro` regions on 5 continents** (`48 B` `OMDL01` UDP gossip, `post_id = (lamport_ts << 8) \| rid`, idempotent likes, additive Goldilocks `mesh_root`, local `fdsync` WAL) | **`20,000` users (`4k`/cont × 5): 5/5 continents PASS (`0.000%` err, merged `p50 = 0.2 ms`, `p95 = 3.3 ms` — `639.45×` lower than Rung 5's `2,110.2 ms` FAIL!)**; **`50,000` users (`10k`/cont × 5): `0.000%` err**; **7/7 bit-identical `mesh_root`** (`0x943b006030bba05a` at `20k`, `0xf3f8c1207ebfb925` at `50k`); tamper control (`bad_deltas: 1`, root unchanged); 7/7 full teardown verified (`receipts/gcp_omnet_5continent_mesh.md`) | **PASS (639× p95 collapse)** |
| **4A. Live `W^X` Runtime PE** | `omega-wx-pe` (`10 KiB` pure `OM-2`): emits specialized AArch64 route/auth code into `memfd`, seals strictly `RW -> RX` (`wxseal`), audits `/proc/self/maps` | `maps_rx_found=1`, **`maps_rwx_count=0`**, **`10,000,000` live `wxcall` calls bit-exact** (`0x007b51fff4871f2c`), `6 ns/call` sealed indirect vs `2 ns/call` direct, unsealed/tampered seal negative controls `rc=88/89` (`receipts/wx_pe_silicon.txt`) | **PASS** |
| **4B. Driverless GB10 SM121 Feed Ranking** | `omega-gb10-rank` (`32 KiB` pure `OM-2`): packs `524288` bytes (`8,192` tiles) NVFP4 E2M1 2:4 sparse user×post affinity GEMM tiles across all 48 SMs / 384 warps / 12,288 threads via persistent VFIO (`/tmp/omega_vfio_kern.shm`) | **`scope=FULL_WORKLOAD_GPU_PASS`**, `workload_kind=gemm`, `payload_bytes=524288`, **`974.798 TFLOP/s` (`0.974 PFLOP/s`) peak** / `954.274 TFLOP/s` med, `98.956 TFLOPs` executed, **`190.39B` 20-post × 128-dim feed ranks/s**, Stage B pos/neg/zero + `0x04f4f403` PASS, **`XID_DELTA=0`**, **`nvidia_mods=0`** (`receipts/gb10_sm121_feed_rank.md`) | **PASS (0.974 PFLOP/s)** |
| **5. Formal Lean 4 + Wolfram + Paper #75** | Standalone `docs/proofs/OmegaMillionHyperLaw.lean` (26 theorems + 7 broken-model `neg_ctrl_*`) + Wolfram MCP audit + **Proof-Carrying `OMSC01` Paper #75** ([Zenodo `10.5281/zenodo.24735599`](https://zenodo.org/records/24735599), Concept `24735598`, 4-node bit-exact `6acfc936...`, Owl Library `70/70`) | Lean 4.36.0 **`0` errors, `0` warnings, `0 sorry`, `0 native_decide`**, standard core axioms only (`receipts/lean4_hyper_verify.txt`); Wolfram MCP 16/16 checks PASS (`receipts/wolfram_hyper_circuit_checks.md`); Zenodo **`HTTP 200`** | **PUBLISHED (HTTP 200)** |

---

## Verified Results (DGX Spark Grace ARM64 + PostgreSQL 18.7)

All challenge tests ran against the official `arjaythedev/million-users-challenge` harness (`schema.sql`, `seed/make-seed.sh` deterministic SHA-256 `738d11ab3164c13177e347f75038d1e80b43c64e754544a42d1c32bd8d7bcf1d`, 42-check `test/run.sh`, and official `bench/mload` with `-gzip -think-scale 2.5` and PostgreSQL `synchronous_commit = on`, `enable_memoize = off`).

> **Honest Scope Boundary (`SAME_HOST_SPARK_BENCH`, `THREE_ZONE_ISOLATED_SPARK_BENCH`, `THREE_BOX_PHYSICAL_LAN_BENCH`, `LIVE_X86_64_CI_MLOAD_BENCH` vs `NOT_RUN`):**
> - **`SAME_HOST_SPARK_BENCH`:** Multi-core ceiling sweeps (`1c` `750k`, `2c` `1.30M`, `4c` `1.80M`) ran on DGX Spark (`20×` ARM64 Grace cores, `121 GiB` RAM) over multi-IP loopback (`127.0.0.1..32`) with strict 1-to-1 worker pinning (`CPU 0..(WORKERS-1)`).
> - **`THREE_ZONE_ISOLATED_SPARK_BENCH`:** `scripts/bench_3zone.sh` eliminates loopback and CPU sharing completely on Spark using 3 isolated Linux network namespaces (`om_app`, `om_db`, `om_lg`) over an MTU-1500 L2 Ethernet bridge (`om_br0` + `veth`), clearing **1,000,000 concurrent users for a full 5-minute hold on 2 cores (`15,120,958` requests, `0` errors, `p50 = 0.37 ms`, `p95 = 4.98 ms`, `72.82 MiB`, `lo_delta = 0 B / 0 B`, `40.75 GB` over MTU-1500 `veth_app`)** and **1,400,000 concurrent users PASS on 6 cores (`6,506,946` requests, `0` errors, `48,185 req/s`, `p95 = 294.24 ms`, `p99 = 887.91 ms`, `176.11 MiB`, `lo_delta = 0 B / 0 B`)**, pushed all the way to verified failure cliffs at `2c/1.25M`, `4c/1.3M–1.6M`, and `6c/1.5M–2.0M`.
> - **`THREE_BOX_PHYSICAL_LAN_BENCH`:** Verified across **3 physically separate computers** over real Gigabit Ethernet (Apple Silicon MacBook -> Raspberry Pi 5 `WORKERS=2` `CPU 0,1` -> DGX Spark isolated PG 18.7): **`42/42 PASS`**, **`5,000` users `PASS` (`0` errors, `p95 = 11.1 ms`, `38.9 MiB` Pi 5 `VmHWM`)**, and pure-`OM-2` `bench_wire` **`34,302 req/s` (`OMFD01`+gzip, `+9.5%` RPS / `-11.9%` wire bytes vs JSON+gzip `31,314 req/s`, `0` errors)**.
> - **`LIVE_X86_64_CI_MLOAD_BENCH`:** Live GitHub Actions `x86_64` (`Linux 7.0.0-1020-azure x86_64`, `kernel.io_uring_disabled = 0`, PostgreSQL 18): self-hosted `omc-epoll` fixpoint, `42/42 PASS` (`WORKERS=1` & `2`), pure-`OM-2` Fixed-Huffman LZ77 RFC 1952 `gzip` (**`2.03×` JSON**, **`1.62×` `OMFD01`**), **`25,000` users PASS (`0` fails, `p95 = 4.04 ms`)**, and **`50,000` users PASS (`0` fails, `p95 = 12.43 ms`)**.
> - **`GCP_OMNET_5CONTINENT_X86_BENCH` & `GCP_OMNET_5CONTINENT_MAX_STRESS`:** Verified across **7 physical Google Cloud `x86_64` `e2-micro` regions spanning 5 continents** over private GCP VPC (`northamerica-northeast1-a` Montreal `omega-million` `x86_64` `io_uring` -> `us-west1-b` Oregon isolated PG 18.7, driven simultaneously from Iowa, Netherlands, Tokyo, Sydney, and São Paulo): **`42/42 PASS`**, live `x86_64` pure-`OM-2` LZ77 `gzip` **`2.22×` JSON**, synchronized **`10,000` simultaneous global users PASS (`29,430` reqs, `0` fails, `p50 = 203.6 ms`, `p95 = 306.2 ms`, `p99 = 318.6 ms`)**, pushed to its exact SLO cliff at **`20,000` global users (`60,294` reqs, `0` fails, `p95 = 2,110.2 ms`, `59.02 MiB` peak Montreal `VmHWM`, `0` crashes)**, simultaneous `320`/`640`-stream `bench_wire` storms (`2,844 req/s` peak, `OMFD01` `-7.4%` to `-16.0%` wire bytes), and **12-node 5-continent bit-exact `OMSC01` verification** (`12/12` PASS).
> - **`OMEGA_CHAOS_STRESS_GAUNTLET`:** `5/5 PASS` hostile fault-injection suite (`scripts/chaos_stress.sh`) on Spark: `72` live PG assassinations auto-healed, `2,000` `23503` FK poison writes + exact `+500` durable posts, `5,000` adversarial/JWT/oversized + `100` Slowloris (`0` unexpected 2xx/5xx), `50,000` rapid TCP RST churn (`36 -> 36` zero FD leak), and `3,200` 64 KiB Large-TX `gzpack` boundary payloads (`40.40 MiB` peak `VmHWM`, `0` crashes).
> - **`NOT_RUN` boundary:** Only the closed third-party Synteq 16-core x86-64 datacenter judging event itself remains honestly **`NOT_RUN`**.

### 1. Correctness & Compiler Gates (`VERIFIED`)

| Gate | Scope | Outcome |
|---|---|---|
| Self-hosting `omc-epoll` fixpoint (`epcreate`/`epctl`/`epwait`, `crc32`, `gzpack`, `urinit`/`urpush`/`urwait`) | Stage 1 == Stage 2 SHA-256 `55eb54025317...` | **PASS** |
| Native ARMv8.1 silicon `gzpack` (209 ARM64 insns, `4.02 us/call`, `1.27 GB/s`) | Exact `gzip -dc` match on ARM64 + `qemu-x86_64` | **PASS** (`2.05×` on `feed.json`) |
| Native Linux `io_uring` (`urinit`/`urpush`/`urwait`) live NOP + TCP + Trap-3 negative control | Linux ARM64 + x86-64 codegen | **PASS** (`rc=0`, neg `rc=103`) |
| Rung 1 (`pollfds`, `79 KiB`), Rung 2 (`epoll`), Rung 3 (`epoll` + `gzip`), Rung 4 (`epoll` + `gzpack` + 8R/4W binary PG) | Official `test/run.sh`, PG 18.7 SCRAM-SHA-256, dual ports | **42/42 PASS** each |
| Rung 5 (`io_uring` + `gzpack` + 8R/4W binary PG + group-commit + `/om/*` dual-mode, `156 KiB` AArch64 / `951 KiB` x86-64) | Official `test/run.sh`, PG 18.7 SCRAM-SHA-256, dual ports (`WORKERS=1` & `WORKERS=2`) | **42/42 PASS** each |
| Degraded `/health` negative control (Rung 5, unreachable PG port `59999`) | HTTP `503` JSON schema | **PASS** (`503`, `status=degraded`) |
| Adversarial stress suite (concurrent FK `23503` poison batch + `ROLLBACK` replay, concurrent 2 KB UTF-8 bodies, 40 KB–62 KB `/feed` & `/om/feed` gzip/pipelining, `pg_terminate_backend` 12→0→12 auto-heal) | Live PostgreSQL 18.7 against Rung 5 | **PASS** (`0` corruptions, `16/16 201`, `16/16 404`, `12/12` healed) |
| Pure-Omega `OMFD01` binary wire lane (`/om/health`, `/om/feed`, `/om/posts/:id`, `/om/posts`, `/om/posts/:id/like`) | Exact field parity vs JSON `/feed` + `gzip -dc` round-trip | **PASS** (`5,303 B -> 3,956 B` raw, `-25.4%`; `2,359 B -> 2,180 B` gzip, `-7.6%`) |
| Formal Lean 4.36.0 safety & conservation proof (`docs/proofs/OmegaMillionUringLaw.lean`) | `sorry_count: 0`, `native_decide_count: 0`, `#print axioms: [propext, Classical.choice, Quot.sound]`, `broken_model_controls`: `5/5` `neg_ctrl_*` refuted (`receipts/lean4_verify.txt`) | **PASS** (`0` errors, `0` warnings) |
| Live `x86_64` Linux `io_uring` + Pure-`OM-2` LZ77 `gzip` + `mload` CI (`LIVE_X86_64_CI_MLOAD_BENCH`, `receipts/x86_64_live_verify.md`) | Self-hosted `x86_64` `omc-epoll` fixpoint, `42/42` (`WORKERS=1` & `2`), `503` control, `2.03×` JSON / `1.62×` `OMFD01` LZ77 `gzip`, `25k` (`0` err, `p95=4.04ms`) & `50k` (`0` err, `p95=12.43ms`) `mload` | **PASS** (`runs/46743815627`) |
| 3-Box Physical Gigabit Ethernet LAN (`THREE_BOX_PHYSICAL_LAN_BENCH`, `receipts/bench_3box_physical_wire.md` & `receipts/bench_3box_physical_5k.json`) | MacBook -> Pi 5 (`2c`, `38.9 MiB`) -> Spark PG 18.7 over Gigabit Ethernet: `42/42`, `5k` users (`0` err, `p95=11.1ms`), `OMFD01`+gzip `34,302 req/s` (`+9.5%`, `-11.9%` bytes) | **PASS** |
| 3-Zone Isolated Spark 1M Hold (`THREE_ZONE_ISOLATED_SPARK_BENCH`, `receipts/bench_3zone_2c_1m_5m.json` & `receipts/bench_3zone_2c_1m_5m_summary.txt`) | 3 netns (`om_app [0,1]` vs `om_db [4-11]` vs `om_lg [12-19]`), MTU-1500 `om_br0`, `lo_delta=0B/0B`, `40.75 GB` `veth_app`, `1M` users `90s+5m` (`15,120,958` reqs, `0` err, `p95=4.98ms`, `72.82 MiB`) | **PASS** |
| 5-Continent Global GCP OMNET `x86_64` (`GCP_OMNET_5CONTINENT_X86_BENCH`, `receipts/gcp_omnet_5continent_x86.md` & `receipts/gcp_omnet_5continent_2500.json`) | 7 GCP `x86_64` regions / 5 continents (Montreal `omega-million` `39.4 MiB` -> Oregon PG 18.7; Iowa, NL, Tokyo, Sydney, São Paulo load): `42/42`, `2.22×` LZ77 `gzip`, `2,500` sync users (`0` fails, `p95=315.5ms`), `OMFD01` `-14.9%..-16.0%` wire bytes, **12/12 bit-exact `OMSC01`** | **PASS** |
| Proof-Carrying `OMSC01` Paper #67 v1.0.3 ([Zenodo `10.5281/zenodo.24733271`](https://zenodo.org/records/24733271), Concept `24728484`, [`omega-principia`](https://github.com/drakestapleton/omega-principia)) | 672-byte capsule `139f7081...` (`x0=0xb2635a97f15bc03f`, `root=0xd49fbf7456aa26ff`) **12-node 5-continent bit-identical** (MacBook, Spark, Pi 5, GitHub `x86_64`, GitLab `x86_64`, + 7 GCP `x86_64` regions across 5 continents) + Lean 4.36.0 `28/28` | **PUBLISHED (HTTP 200)** |

---

### 2. Strict 1-Core Engineering Ladder (`SAME_HOST_SPARK_BENCH`, `Cpus_allowed_list: 0`, 1 Process)

Every row below ran a **single `omega-million` process pinned to CPU 0** against real PostgreSQL 18.7 (`synchronous_commit = on`) and official `mload -gzip -think-scale 2.5` (verifying `dials == users`).

| Rung & Engine | Users | Ramp + Hold | Avg RPS | Total Reqs | Errors | p50 | p95 (<500ms) | p99 (<1000ms) | 1-Core CPU | Peak RAM (`VmHWM`) | Receipt | Verdict |
|---|---:|---|---:|---:|---:|---:|---:|---:|---:|---|---|---|
| R3 (`epoll` + SW `gzip`) | 100,000 | 30s + 30s | 3,911 | 234,679 | 0 (`0.000%`) | 0.40 ms | 1.75 ms | 4.83 ms | — | — | `receipts/bench_1c_100k.json` | **PASS** |
| R3 (`epoll` + SW `gzip`, 6w/1c) | 425,000 | 65s + 30s | 14,155 | 1,344,719 | 171 (`0.013%`) | 3.77 ms | 331.55 ms | 513.68 ms | — | — | `receipts/bench_1c_425k_total.json` | **PASS** |
| R4b (`epoll` + `gzpack` + 8R/4W PG) | 500,000 | 75s + 30s | 16,009 | 1,680,975 | 0 (`0.000%`) | 0.39 ms | 2.79 ms | 488.75 ms | — | — | `receipts/bench_r4b_1c_500k.json` | **PASS** |
| R4c (`epoll` + `gzpack` + coalesced GC) | 500,000 | 45s + 30s | 19,877 | 1,490,784 | 0 (`0.000%`) | 0.99 ms | 4.16 ms | 5.28 ms | 91.9% | 21.29 MiB | `receipts/bench_r4c_1c_500k.json` | **PASS** |
| R4c (`epoll` + `gzpack` + coalesced GC) | 600,000 | 45s + 30s | 21,637 | 1,622,752 | 0 (`0.000%`) | 0.95 ms | 4.04 ms | 46.69 ms | 83.5% | 23.10 MiB | `receipts/bench_r4c_1c_600k.json` | **PASS** |
| **R5 (`io_uring` + `gzpack` + 8R/4W PG)** | **500,000** | 45s + 30s | 18,020 | 1,351,508 | **0 (`0.000%`)** | **0.57 ms** | **2.63 ms** | **4.51 ms** | **77.5%** | **24.87 MiB** | `receipts/bench_r5_1c_500k.json` | **PASS** |
| **R5 (`io_uring` + `gzpack` + 8R/4W PG)** | **600,000** | 45s + 30s | 21,628 | 1,622,112 | **0 (`0.000%`)** | 1.26 ms | 5.66 ms | **8.78 ms** | **84.4%** | **25.63 MiB** | `receipts/bench_r5_1c_600k.json` | **PASS** |
| **R5 (`io_uring` + `gzpack` + 8R/4W PG)** | **700,000** | 55s + 30s | 24,304 | 2,065,809 | **0 (`0.000%`)** | **2.77 ms** | **35.69 ms** | **53.14 ms** | **87.5%** | **28.73 MiB** | `receipts/bench_r5_1c_700k.json` | **PASS** |
| **R5 (`io_uring` + `gzpack` + 8R/4W PG + write BP)** | **750,000** | 55s + 30s | **25,999** | **2,209,930** | **0 (`0.000%`)** | **9.79 ms** | **438.08 ms** | **573.10 ms** | **88.7%** | **34.10 MiB** | `receipts/bench_r5_1c_750k.json` | **PASS (0-err 1c ceiling)** |
| R5 (`io_uring`, latency saturation boundary) | 800,000 | 60s + 30s | 26,226 | 2,360,435 | **0 (`0.000%`)** | 92.77 ms | 2,195.92 ms | 7,926.35 ms | 89.9% | 36.01 MiB | `receipts/bench_r5_1c_800k.json` | **FAIL (saturated)** |

Key takeaway at **600,000 live users on 1 core** (exact apples-to-apples sysctls): switching from `epoll` (R4c) to native `io_uring` (R5) cuts overall **p99 latency by `5.3×`** (`46.69 ms -> 8.78 ms`) and **`POST` write p99 by `3.8×`** (`79.9 ms -> 21.1 ms`), pushing the **zero-error 1-core `mload` PASS ceiling to 750,000 users (`25,999 req/s`, `2,209,930` requests, `0` errors, `p99 = 573.10 ms`, `max = 861.8 ms`, `34.10 MiB` peak RAM)** — and holding `0` errors even past the latency saturation boundary at `800,000` users.

---

### 3. Multi-Core `mload` Ladder (`SAME_HOST_SPARK_BENCH`, Rung 3 & Rung 5)

| Rung & Workers | Concurrent Users | Ramp + Hold | Avg RPS (Hold Peak) | Total Requests | Errors | p50 | p95 (<500ms) | p99 (<1000ms) | CPU | Total Omega Peak RAM (`VmHWM`) | Receipt | Verdict |
|---|---:|---|---:|---:|---:|---:|---:|---:|---:|---|---|---|
| R3 (`epoll`, 4w) | **50,000** | 25s + 30s | 2,053 (3,619) | 112,916 | **0 (`0.000%`)** | 0.33 ms | **1.51 ms** | **2.91 ms** | — | **11.50 MiB** (`241 B/user`) | `receipts/bench_50k.json` | **PASS** |
| R3 (`epoll`, 8w) | **250,000** | 45s + 30s | 9,019 (12,250) | 676,438 | **0 (`0.000%`)** | 0.26 ms | **1.90 ms** | **12.31 ms** | — | **25.50 MiB** (`107 B/user`) | `receipts/bench_250k.json` | **PASS** |
| R3 (`epoll`, 12w) | **500,000** | 60s + 30s | 17,022 (19,872) | 1,531,933 | **0 (`0.000%`)** | 0.30 ms | **2.85 ms** | **40.22 ms** | — | **38.13 MiB** (`80 B/user`) | `receipts/bench_500k_total.json` | **PASS** |
| R3 (`epoll`, 10w) | **1,000,000** | 90s + 45s | 31,939 (44,500) | 4,311,807 | **0 (`0.000%`)** | 0.43 ms | **23.50 ms** | **306.19 ms** | — | **34.77 MiB** (`36.5 B/user`) | `receipts/bench_1m_total.json` | **PASS** |
| R5 (`io_uring`, 2w strict `CPU 0,1`) | **1,000,000** | 90s + 45s | 31,964 (47,605) | 4,315,309 | **0 (`0.000%`)** | 0.49 ms | **3.80 ms** | **7.71 ms** | 81.2% avg of 2c | **49.84 MiB** (`52.3 B/user`) | `receipts/bench_r5_2c_1m.json` | **PASS (2c 1M 45s)** |
| **R5 (`io_uring`, 2w strict `CPU 0,1`, official 5m hold)** | **1,000,000** | **90s + 5m** | **38,777 (47,698)** | **15,123,084** | **0 (`0.000%`)** | **0.51 ms** | **4.00 ms** | **7.79 ms** | **85.2% avg / 90.9% hold of 2c** | **53.93 MiB** (`56.5 B/user`) | `receipts/bench_r5_2c_1m_5m.json` | **PASS (2c 1M 5m 0-err)** |
| R5 (`io_uring`, 2w strict `CPU 0,1`) | **1,100,000** | 90s + 60s | 36,550 (51,675) | 5,482,608 | **0 (`0.000%`)** | 1.05 ms | **7.41 ms** | **11.83 ms** | 81.2% avg / 95.1% hold of 2c | **45.57 MiB** (`43.4 B/user`) | `receipts/bench_r5_2c_1100k.json` | **PASS (2c 1.1M)** |
| R5 (`io_uring`, 2w strict `CPU 0,1`) | **1,200,000** | 90s + 60s | 39,870 (56,398) | 5,980,582 | **0 (`0.000%`)** | 2.56 ms | **27.28 ms** | **44.43 ms** | 83.5% avg / 96.2% hold of 2c | **50.44 MiB** (`44.1 B/user`) | `receipts/bench_r5_2c_1200k.json` | **PASS (2c 1.2M)** |
| R5 (`io_uring`, 2w strict `CPU 0,1`) | **1,260,000** | 90s + 60s | 41,850 (59,496) | 6,277,482 | **0 (`0.000%`)** | 6.58 ms | **71.62 ms** | **135.40 ms** | 84.4% avg / 96.8% hold of 2c | **53.36 MiB** (`44.4 B/user`) | `receipts/bench_r5_2c_1260k.json` | **PASS (2c 1.26M)** |
| R5 (`io_uring`, 2w strict `CPU 0,1`) | **1,300,000** | 90s + 60s | 43,133 (61,745) | 6,469,956 | **0 (`0.000%`)** | 13.06 ms | **171.93 ms** | **285.58 ms** | 85.5% avg / 96.8% hold of 2c | **65.90 MiB** (`53.2 B/user`) | `receipts/bench_r5_2c_1300k.json` | **PASS (2c 1.3M)** |
| **R5 (`io_uring`, 2w strict `CPU 0,1`, official 5m hold)** | **1,300,000** | **90s + 5m** | **50,355 (61,244)** | **19,638,816** | **0 (`0.000%`)** | **18.32 ms** | **81.52 ms** | **261.12 ms** | **93.5% avg / 98.4% hold of 2c** | **66.63 MiB** (`53.7 B/user`) | `receipts/bench_r5_2c_1300k_5m.json` | **PASS (2c ceiling 5m 0-err)** |
| R5 (`io_uring`, 2w strict `CPU 0,1`, saturation) | 1,350,000 | 90s + 60s | 44,569 | 6,685,536 | **0 (`0.000%`)** | 26.22 ms | 590.47 ms | 685.51 ms | — | 68.81 MiB | `receipts/bench_r5_2c_1350k.json` | **FAIL (p95 > 500ms)** |
| R5 (`io_uring`, 4w strict `CPU 0..3`) | **1,500,000** | 90s + 60s | 49,798 (71,578) | 7,469,859 | **0 (`0.000%`)** | 0.63 ms | **58.12 ms** | **451.35 ms** | 63.5% avg / 74.8% hold of 4c | **120.29 MiB** (`84.1 B/user`) | `receipts/bench_r5_4c_1500k.json` | **PASS (4c 1.5M 0-err)** |
| R5 (`io_uring`, 4w strict `CPU 0..3`) | **1,600,000** | 90s + 60s | 53,153 (79,499) | 7,972,946 | **0 (`0.000%`)** | 0.70 ms | **100.46 ms** | **483.91 ms** | 65.9% avg / 77.7% hold of 4c | **123.96 MiB** (`81.2 B/user`) | `receipts/bench_r5_4c_1600k.json` | **PASS (4c 1.6M 0-err)** |
| R5 (`io_uring`, 4w strict `CPU 0..3`) | **1,800,000** | 90s + 60s | 59,749 (85,148) | 8,962,472 | 374 (`0.004%`) | 1.22 ms | **98.48 ms** | **749.73 ms** | 71.1% avg / 83.9% hold of 4c | **124.89 MiB** (`72.8 B/user`) | `receipts/bench_r5_4c_1800k.json` | **PASS (4c 1.8M)** |
| **R5 (`io_uring`, 4w strict `CPU 0..3`, official 5m hold)** | **1,800,000** | **90s + 5m** | **69,668** | **27,170,790** | **1,441 (`0.005%`)** | **1.63 ms** | **309.25 ms** | **803.82 ms** | — | **126.14 MiB** (`73.5 B/user`) | `receipts/bench_r5_4c_1800k_5m.json` | **PASS (4c ceiling 5m)** |
| R5 (`io_uring`, 4w strict `CPU 0..3`, saturation) | 2,000,000 | 90s + 60s | 66,179 (91,279) | 9,927,055 | 966 (`0.010%`) | 8.02 ms | 757.23 ms | 1,348.56 ms | 73.2% avg / 84.1% hold of 4c | 127.30 MiB | `receipts/bench_r5_4c_2000k.json` | **FAIL (PG/host saturated)** |

Key takeaway at **1,000,000 live concurrent users** (`dials == 1,000,000`, `8×` `mload` on CPUs `4-19`, real PostgreSQL 18.7 `synchronous_commit = on`):
- **Apples-to-apples `90s + 45s` vs 10-worker Rung 3 (`bench_r5_2c_1m.json`):** 2 strictly pinned Rung 5 `io_uring` cores (`CPU 0` at `81.36%` / `22.78 MiB`, `CPU 1` at `81.00%` / `27.07 MiB` from cumulative process ticks over `135.007s`; idle master `0.00%` / `0.20 MiB` -> `50.04 MiB` all-3 sum) clear `4,315,309` requests with **`0` errors**, cutting **`p99` by `39.7×`** (`306.19 ms -> 7.71 ms`) and **`max` by `8.0×`** (`1,431.5 ms -> 178.9 ms`) while using **`5×` fewer CPU cores** (`10 -> 2`).
- **Full official 5-minute sustained hold (`90s + 5m = 390.004s`, `bench_r5_2c_1m_5m.json`):** holding all `1,000,000` live TCP connections simultaneously for 58 consecutive 5-second ticks (`t=105s..390s`, steady `42,193 req/s` average, `47,698 req/s` peak, `1,123,069` durable writes across >4× `R5_IDLE_S = 90` sweep cycles), 2 strictly pinned Rung 5 cores (`CPU 0`: `85.18%` avg / `90.83%` hold / `25.10 MiB`; `CPU 1`: `85.31%` avg / `90.94%` hold / `28.82 MiB`; idle `waitpid` master `0.00%` / `0.20 MiB` -> `54.12 MiB` all-3 sum) serve **`15,123,084` requests with `0` errors**, **`p50 = 0.51 ms`**, **`p95 = 4.00 ms`**, **`p99 = 7.79 ms`** (`GET /feed` p99 `6.77 ms`, `GET /posts/:id` p99 `6.77 ms`, `POST /posts/:id/like` p99 `26.48 ms`, `POST /posts` p99 `23.74 ms`), and **`max = 231.73 ms`**, with **`~9.1%` steady-state CPU headroom** across the 2 cores during the 1M-user hold.

---

### 4. Replacing JSON with a Pure-Omega Wire Sublanguage (`OMFD01` on `/om/*`, `SAME_HOST_SPARK_BENCH`)

> **Honest Challenge Boundary:** Official `million-users-challenge` rules (`test/run.sh` and `mload`) require exact RFC 8259 JSON on `/health`, `/feed`, `/posts`, `/posts/:id`, and `/posts/:id/like`. `server_r5.om` keeps all five official endpoints 100% spec-compliant JSON (`42/42 PASS`) and adds a dual-mode `/om/*` lane speaking **`OMFD01`** (`Content-Type: application/x-omega-omfd01`) — streaming raw PostgreSQL binary fields (`u64 id`, `i64 created_us`, `u32 like_count`, length-prefixed UTF-8 `author` and `body`) directly into silicon `gzpack` with zero JSON keys, zero decimal formatting, zero ISO-8601 calendar math, and zero escape scanning.

Head-to-head on **1 CPU core** (`Cpus_allowed_list: 0`, hardened `omega-million-r5-a64` + real PostgreSQL 18.7 `synchronous_commit = on`, driven by pure-OM-2 `bin/bench_wire` at `256` saturated keep-alive connections for `10s`/mode, `50% feed / 40% post / 8% like / 2% create`; receipt `receipts/bench_r5_json_vs_omfd01.json`):

| Wire Mode | 1-Core RPS | 10s Reqs | Errors | Avg Wire Bytes | p50 | p95 | p99 | 1-Core CPU | Peak RAM (`VmHWM`) | vs JSON+gzip |
|---|---:|---:|---:|---:|---:|---:|---:|---|---|---|
| **Official JSON + silicon `gzpack`** (`/feed`, `/posts/*`) | 43,970 | 439,700 | **0** | 427 B | 6.05 ms | 8.40 ms | 10.45 ms | 99.97% | 22.12 MiB | `1.000×` (baseline) |
| **Pure-Omega `OMFD01` raw** (`/om/*`, uncompressed) | 45,245 | 452,454 | **0** | 2,051 B | 5.40 ms | 8.15 ms | 9.65 ms | 99.99% | 20.91 MiB | **`1.029×`** (`+2.9%` RPS) |
| **Pure-Omega `OMFD01` + silicon `gzpack`** (`/om/*`) | **48,358** | **483,586** | **0** | **366 B** | **5.00 ms** | **7.70 ms** | **9.25 ms** | 99.88% | **20.74 MiB** | **`1.100×`** (**`+10.0%` RPS, `-14.3%` wire bytes, `-11.5%` p99**) |

Notice also that **`OMFD01` + silicon `gzpack` (`48,358 req/s`) beats uncompressed `OMFD01` (`45,245 req/s`) by `+6.9%`** even over local loopback, because silicon `gzpack` (`1.27 GB/s`) is fast enough that shrinking kernel TCP copy volume by `5.6×` is a net CPU win.

---

### 5. Max-Stress & Failure-Cliff Envelopes (Push-to-Failure Receipts)

To establish exact breaking boundaries rather than stopping at passing runs, we pushed `omega-million` to failure across three orthogonal stress tracks:

#### A. 5-Continent GCP OMNET Max Stress (`GCP_OMNET_5CONTINENT_MAX_STRESS`, `receipts/gcp_omnet_5continent_max_stress.md`)

| Tier (7 GCP `e2-micro` Regions / 5 Continents) | Reqs | Fails | Err % | RPS | p50 | p95 | p99 | Peak Montreal `VmHWM` | Verdict / Failure Mechanism | Receipt |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---|---|
| **10,000 Global Users** (`2k`/cont × 5) | `29,430` | **`0`** | **`0.000%`** | `392.4` | `203.6 ms` | **`306.2 ms`** | `318.6 ms` | `59.02 MiB` | **PASS** (all 5 continents individually `PASS`) | `receipts/gcp_omnet_5cont_10k.json` |
| **20,000 Global Users** (`4k`/cont × 5) | `60,294` | **`0`** | **`0.000%`** | `669.9` | `211.9 ms` | `2,110.2 ms` | `4,916.4 ms` | `59.02 MiB` | **FAIL (`p95 > 500 ms` SLO)** — `0` errors, `0` drops; `e2-micro` burst + `70 ms` cross-continent DB RTT queueing | `receipts/gcp_omnet_5cont_20k.json` |
| **320 / 640-Stream Simultaneous `bench_wire`** | `25.8k–42.7k` | — | — | **`2,844` peak** | `96–499 ms` | `105–500 ms` | `109–500 ms` | `59.02 MiB` | `OMFD01`+gzip saves **`-7.4%`** avg bytes (`667–680 B` vs `721–734 B`); `640` streams hit `e2-micro` vCPU quota | `receipts/gcp_omnet_5continent_max_stress.md` |

#### B. Hostile Chaos & Fault-Injection Gauntlet (`OMEGA_CHAOS_STRESS_GAUNTLET`, `receipts/chaos_stress_report.md`)

| # | Hostile Attack (`scripts/chaos_stress.sh`, `WORKERS=2`, Spark PG 18.7) | Outcome | Verdict |
|---|---|---|---|
| 1 | **Live PG Backend Assassination** (`3×` full `pg_terminate_backend` of all 24 connections under 64-conn load) | `killed_total=72`, auto-healed `24` lanes, `/health=200`, `/feed=200` | **PASS** |
| 2 | **Group-Commit Poison Batch** (`2,000` FK `23503` + `2,000` likes + `500` creates interleaved) | `bad404=2000 ok_like=2000 ok_create=500 other=0`, PG `posts` delta = `+500` | **PASS** |
| 3 | **Malformed Protocol / JWT / Oversized / Slowloris Flood** (`5,000` + `100` Slowloris) | `rejected_4xx=4285 closed=715 unexpected_2xx_5xx=0`, `/health=200` throughout | **PASS** |
| 4 | **50,000 Rapid TCP Connect/RST Churn Storm** | `rst_churn_connects=50000`, worker FDs `36 -> 36` (**zero FD leak**) | **PASS** |
| 5 | **64 KiB Large-TX Async Pool & `gzpack` Boundary Hammer** (64 concurrent clients) | `1,600` JSON+gz + `1,600` `OMFD01`+gz 100% verified, peak `VmHWM = 40.40 MiB` | **PASS** |

#### C. 3-Zone Zero-Loopback Spark Failure Envelope (`THREE_ZONE_ISOLATED_SPARK_BENCH`, `lo_delta = (0B, 0B)` on all runs)

| Cores & CPU Isolation (`om_app` / `om_db` / `om_lg`) | Users | Reqs | Fails (`err %`) | RPS | p50 | p95 | p99 | `VmHWM` (`B/u`) | Verdict / Failure Mechanism | Receipt |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---|---|
| **2c** (`[0,1]` / `[4-11]` / `[12-19]`, 5m hold) | **1,000,000** | `15,120,958` | **`0` (`0.000%`)** | `38,772` | `0.37 ms` | **`4.98 ms`** | — | `72.82 MiB` (`76.4`) | **PASS** (`40.75 GB` over MTU-1500 `veth_app`) | `receipts/bench_3zone_2c_1m_5m.json` |
| **2c** (`[0,1]` / `[4-11]` / `[12-19]`) | 1,250,000 | `4,101,778` | `2,372,379` (`57.84%`) | `34,178` | `1,799.7 ms` | `15,906 ms` | `59,746 ms` | `35.49 MiB` | **FAIL** — 1 worker hit per-worker connection-slot limit | `receipts/3zone_2c_1250000.json` |
| **4c** (`[0-3]` / `[4-11]` / `[12-19]`) | 1,300,000 | `5,608,311` | `2,771` (`0.049%`) | `46,735` | `5.95 ms` | `578.8 ms` | `1,335 ms` | `152.35 MiB` (`122.9`) | **FAIL** — `0` write fails; `p95 > 500 ms` + PG read-lane `500` | `receipts/3zone_4c_1300000.json` |
| **4c** (`[0-3]` / `[4-11]` / `[12-19]`) | 1,600,000 | `7,398,506` | `23,613` (`0.319%`) | `54,801` | `18.32 ms` | `933.2 ms` | `1,818 ms` | `141.46 MiB` (`92.7`) | **FAIL** — `1.6M/1.6M` dials, `0` write fails (`470.5k`), PG read-lane `500` | `receipts/3zone_4c_1600000.json` |
| **6c** (`[0-5]` / `[6-13]` / `[14-19]`) | **1,400,000** | `6,506,946` | **`0` (`0.000%`)** | **`48,185`** | **`4.46 ms`** | **`294.2 ms`** | **`887.9 ms`** | **`176.11 MiB` (`131.9`)** | **PASS (Zero-Loopback Ceiling, `19.09 GB` `veth_app`)** | `receipts/3zone_6c_1400000.json` |
| **6c** (`[0-5]` / `[6-13]` / `[14-19]`) | 1,500,000 | `6,955,519` | **`0` (`0.000%`)** | `51,170` | `3.51 ms` | `373.6 ms` | `1,051.6 ms` | `177.21 MiB` (`123.9`) | **FAIL (`p99 > 1,000 ms` SLO by `51.6 ms`)** — `0` errors | `receipts/3zone_6c_1500000.json` |
| **6c** (`[0-5]` / `[6-13]` / `[14-19]`) | 2,000,000 | `9,651,054` | `136,157` (`1.411%`) | **`64,326`** | `59.29 ms` | `1,712.3 ms` | `2,549 ms` | `205.95 MiB` (`108.0`) | **FAIL** — `2.0M/2.0M` dials, `0` write fails (`626.5k`), PG read-lane `500` (`27.90 GB` `veth_app`) | `receipts/3zone_6c_2000000.json` |

---

## Architecture (100% Pure Seeded OM-2)

- **`omc-epoll/omc.om`**: Self-hosted OM-2 compiler extended with bounds-checked Linux host words for both AArch64 and x86-64: `epcreate`/`epctl`/`epwait`, hardware ARMv8.1 `crc32`, inline silicon `gzpack`, and native Linux `io_uring` (`urinit`, `urpush`, `urwait`).
- **`om/sha256_hmac.om` + `om/b64url.om` + `om/json_jwt.om`**: FIPS 180-4 SHA-256, RFC 2104 HMAC-SHA256, PBKDF2-HMAC-SHA256, constant-time verify, RFC 8259 JSON parser, and per-request HS256 JWT validation.
- **`om/pgwire.om` + `om/pg_uring.om`** (and Rung 4 `om/pg_multi.om`): Pure-OM PostgreSQL v3 driver (trust, cleartext, SCRAM-SHA-256) with **8 non-blocking Read lanes** and **4 Group-Commit Write lanes** (`BEGIN...COMMIT` up to 64 writes per WAL `fsync`, byte-capped `< 56 KiB`, replying strictly at `ReadyForQuery` after durable commit, with automatic `ROLLBACK` + single-item replay on aborted multi-write batches, a LIFO `512×2 KiB` create-body pool, read+write backpressure, and periodic dead-lane auto-healing), using PG binary wire format for `s2` (`/feed`), `s3` (`/posts/:id`), and `s4` (`POST /posts RETURNING id, created_at`), driven via permanent async `IORING_OP_RECV` and ping-pong double-buffered `IORING_OP_SEND`, with atomic complete-query framing across lanes.
- **`om/server_r5.om`** (Rung 5 default): Single-syscall-per-tick `io_uring` event loop (`IORING_SETUP_SUBMIT_ALL | IORING_SETUP_SINGLE_ISSUER | IORING_SETUP_DEFER_TASKRUN`) with a 65,536-entry reap-gated software CQE ring driving async `ACCEPT`, `POLL_ADD`, pooled `RECV`, zero-copy `gzpack`-into-TX-pool `SEND` (`2048×8 KiB` fast pool + `32×64 KiB` async large-TX pool with exact `gzpack` Trap-3 bounds guards), `CLOSE`, and `TIMEOUT` idle sweeps across up to `1,048,576` sockets/process, plus dual-mode JSON + `/om/*` `OMFD01` routes.
- **`om/bench_wire.om`**: Pure-OM-2 `epoll` HTTP/1.1 keep-alive load generator (`19 KiB` static ELF) for reproducible JSON vs `OMFD01` head-to-head benchmarking.

---

## Reproducing

```bash
# Build self-hosted omc-epoll + native Rung 5 io_uring binary (auto-detects aarch64 or x86_64)
bash build.sh

# Run official 42-check challenge verifier
PORT=18800 EXTRA_PORT=18801 bash ../million-users-challenge/test/run.sh .

# Run strict 1-core mload benchmark (requires feed_seed DB and box/setup-app-box.sh sysctls)
bash scripts/bench_1c.sh ./bin/omega-million 750000 5 55s 30s receipts/bench_r5_1c_750k.json

# Run strict 2-core 1,000,000-user official 5-minute hold benchmark (verifies CPU 0 & 1 pinning, measures ramp vs hold CPU%)
bash scripts/bench_nc.sh ./bin/omega-million 2 1000000 8 90s 5m receipts/bench_r5_2c_1m_5m.json
```

## License

Licensed under **Apache-2.0 WITH LLVM-exception** (`LICENSE`); trademark reservations in `NOTICE`.
