# omega-million — Pure Seeded Omega (OM-2) Million Users Challenge Server

**What this unlocks:** Standard web servers (C#, Go, Rust, Node, Java, Python) spend gigabytes of RAM on runtimes, garbage collectors, `libc`, `libpq`, `zlib`, `liburing`, and reverse proxies just to shuttle JSON between users and PostgreSQL. `omega-million` is a **100% pure seeded Omega (OM-2)** HTTP/1.1 + PostgreSQL v3 + RFC 1952 `gzip` + HS256 JWT + native Linux `io_uring` server compiled straight to a **148 KiB static AArch64 ELF** (and **915 KiB static x86-64 ELF**) with **zero C, zero `gcc`, zero `libc`, zero `libpq`, zero `zlib`, zero `liburing`, and zero OpenSSL**.

**The everyday analogy:** Most servers run a massive front-of-house management layer just to carry orders between diners and the kitchen. `omega-million` bolts every table straight to the kitchen over native Linux `io_uring` submission/completion rings, an inline ARMv8.1 silicon `gzip` encoder (`gzpack`, `1.27 GB/s`), and pipelined binary PostgreSQL lanes — holding **750,000 live concurrent users on a single CPU core in `30.26 MiB` peak RAM** (`700,000` users with `0` errors and `p99 = 53.1 ms`), and **1,000,000 live concurrent users across 10 workers in `34.77 MiB` total peak RAM (`36.5 bytes/user`)**.

---

## Verified Results (DGX Spark Grace ARM64 + PostgreSQL 18.7)

All challenge tests ran against the official `arjaythedev/million-users-challenge` harness (`schema.sql`, `seed/make-seed.sh` deterministic SHA-256 `738d11ab3164c13177e347f75038d1e80b43c64e754544a42d1c32bd8d7bcf1d`, 42-check `test/run.sh`, and official `bench/mload` with `-gzip -think-scale 2.5` and PostgreSQL `synchronous_commit = on`, `enable_memoize = off`).

> **Honest Scope Boundary (`SAME_HOST_SPARK_BENCH` vs `NOT_RUN`):** All benchmarks below executed on a single physical **DGX Spark** (`20×` ARM64 Grace cores, `121 GiB` RAM, Ubuntu 24.04 / Linux `7.0.0-1019-nvidia`) hosting `omega-million`, PostgreSQL 18.7 (`box/postgresql.conf` settings, `synchronous_commit = on`), and the load generators simultaneously over multi-IP loopback (`127.0.0.1..16`, ports `18800,18801`). In strict 1-core runs, `omega-million` runs as 1 process pinned strictly to CPU 0 (`Cpus_allowed_list: 0`), while load generators run on CPUs `4-19`. The official 3-box Synteq 16-core x86-64 benchmark is **NOT_RUN** (official judging is closed); the static x86-64 Rung 5 binary (`bin/omega-million-r5-x86`, `915 KiB`, SHA-256 `e3ab3b75...`) is compiled and ready for x86-64 hardware.

### 1. Correctness & Compiler Gates (`VERIFIED`)

| Gate | Scope | Outcome |
|---|---|---|
| Self-hosting `omc-epoll` fixpoint (`epcreate`/`epctl`/`epwait`, `crc32`, `gzpack`, `urinit`/`urpush`/`urwait`) | Stage 1 == Stage 2 SHA-256 `55eb54025317...` | **PASS** |
| Native ARMv8.1 silicon `gzpack` (209 ARM64 insns, `4.02 us/call`, `1.27 GB/s`) | Exact `gzip -dc` match on ARM64 + `qemu-x86_64` | **PASS** (`2.05×` on `feed.json`) |
| Native Linux `io_uring` (`urinit`/`urpush`/`urwait`) live NOP + TCP + Trap-3 negative control | Linux ARM64 + x86-64 codegen | **PASS** (`rc=0`, neg `rc=103`) |
| Rung 1 (`pollfds`, `79 KiB`), Rung 2 (`epoll`), Rung 3 (`epoll` + `gzip`), Rung 4 (`epoll` + `gzpack` + 8R/4W binary PG) | Official `test/run.sh`, PG 18.7 SCRAM-SHA-256, dual ports | **42/42 PASS** each |
| Rung 5 (`io_uring` + `gzpack` + 8R/4W binary PG + group-commit + `/om/*` dual-mode, `148 KiB` AArch64 / `915 KiB` x86-64) | Official `test/run.sh`, PG 18.7 SCRAM-SHA-256, dual ports | **42/42 PASS** |
| Degraded `/health` negative control (Rung 5, unreachable PG port `59999`) | HTTP `503` JSON schema | **PASS** (`503`, `status=degraded`) |
| Pure-Omega `OMFD01` binary wire lane (`/om/health`, `/om/feed`, `/om/posts/:id`, `/om/posts`, `/om/posts/:id/like`) | Exact field parity vs JSON `/feed` + `gzip -dc` round-trip | **PASS** (`5,303 B -> 3,956 B` raw, `-25.4%`; `2,359 B -> 2,180 B` gzip, `-7.6%`) |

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
| **R5 (`io_uring` + `gzpack` + 8R/4W PG)** | **700,000** | 55s + 30s | **24,304** | **2,065,809** | **0 (`0.000%`)** | **2.77 ms** | **35.69 ms** | **53.14 ms** | **87.5%** | **28.73 MiB** | `receipts/bench_r5_1c_700k.json` | **PASS (0-err peak)** |
| **R5 (`io_uring` + `gzpack` + 8R/4W PG)** | **750,000** | 55s + 30s | **25,974** | **2,207,819** | 18,413 (`0.834%`) | **7.19 ms** | **438.08 ms** | **811.86 ms** | **88.6%** | **30.26 MiB** | `receipts/bench_r5_1c_750k.json` | **PASS (1c ceiling)** |
| R5 (`io_uring`, saturation boundary) | 800,000 | 60s + 30s | 26,713 | 2,404,151 | 112,585 (`4.683%`) | 55.30 ms | 1,764.19 ms | 3,335.14 ms | 89.2% | 31.56 MiB | `receipts/bench_r5_1c_800k.json` | **FAIL (saturated)** |

Key takeaway at **600,000 live users on 1 core** (exact apples-to-apples sysctls): switching from `epoll` (R4c) to native `io_uring` (R5) cuts overall **p99 latency by `5.3×`** (`46.69 ms -> 8.78 ms`) and **`POST` write p99 by `3.8×`** (`79.9 ms -> 21.1 ms`), pushing the zero-error 1-core ceiling to **700,000 users (`p99 = 53.14 ms`, `0` errors)** and the official `mload` PASS ceiling to **750,000 users on one single CPU core**.

---

### 3. Multi-Core `mload` Ladder (`SAME_HOST_SPARK_BENCH`, Rung 3)

| Concurrent Users | Omega Workers | Ramp + Hold | Avg RPS (Hold Peak) | Total Requests | Errors | p50 | p95 (<500ms) | p99 (<1000ms) | Total Omega Peak RAM (`VmHWM`) | Receipt | Verdict |
|---:|---:|---|---:|---:|---:|---:|---:|---:|---|---|---|
| **50,000** | 4 | 25s + 30s | 2,053 (3,619) | 112,916 | **0 (`0.000%`)** | 0.33 ms | **1.51 ms** | **2.91 ms** | **11.50 MiB** (`241 B/user`) | `receipts/bench_50k.json` | **PASS** |
| **250,000** | 8 | 45s + 30s | 9,019 (12,250) | 676,438 | **0 (`0.000%`)** | 0.26 ms | **1.90 ms** | **12.31 ms** | **25.50 MiB** (`107 B/user`) | `receipts/bench_250k.json` | **PASS** |
| **500,000** | 12 | 60s + 30s | 17,022 (19,872) | 1,531,933 | **0 (`0.000%`)** | 0.30 ms | **2.85 ms** | **40.22 ms** | **38.13 MiB** (`80 B/user`) | `receipts/bench_500k_total.json` | **PASS** |
| **1,000,000** | 10 | 90s + 45s | 31,939 (44,500) | 4,311,807 | **0 (`0.000%`)** | 0.43 ms | **23.50 ms** | **306.19 ms** | **34.77 MiB** (`36.5 B/user`) | `receipts/bench_1m_total.json` | **PASS** |

---

### 4. Replacing JSON with a Pure-Omega Wire Sublanguage (`OMFD01` on `/om/*`, `SAME_HOST_SPARK_BENCH`)

> **Honest Challenge Boundary:** Official `million-users-challenge` rules (`test/run.sh` and `mload`) require exact RFC 8259 JSON on `/health`, `/feed`, `/posts`, `/posts/:id`, and `/posts/:id/like`. `server_r5.om` keeps all five official endpoints 100% spec-compliant JSON (`42/42 PASS`) and adds a dual-mode `/om/*` lane speaking **`OMFD01`** (`Content-Type: application/x-omega-omfd01`) — streaming raw PostgreSQL binary fields (`u64 id`, `i64 created_us`, `u32 like_count`, length-prefixed UTF-8 `author` and `body`) directly into silicon `gzpack` with zero JSON keys, zero decimal formatting, zero ISO-8601 calendar math, and zero escape scanning.

Head-to-head on **1 CPU core** (`Cpus_allowed_list: 0`, `omega-million-r5-a64` + real PostgreSQL 18.7 `synchronous_commit = on`, driven by pure-OM-2 `bin/bench_wire` at `256` saturated keep-alive connections for `10s`/mode, `50% feed / 40% post / 8% like / 2% create`; receipt `receipts/bench_r5_json_vs_omfd01.json`):

| Wire Mode | 1-Core RPS | 10s Reqs | Errors | Avg Wire Bytes | p50 | p95 | p99 | 1-Core CPU | Peak RAM (`VmHWM`) | vs JSON+gzip |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---|---|
| **Official JSON + silicon `gzpack`** (`/feed`, `/posts/*`) | 45,615 | 456,150 | **0** | 423 B | 5.35 ms | 8.10 ms | 9.60 ms | 99.92% | 22.10 MiB | `1.000×` (baseline) |
| **Pure-Omega `OMFD01` raw** (`/om/*`, uncompressed) | 47,176 | 471,763 | **0** | 2,056 B | 5.40 ms | 7.15 ms | 9.15 ms | 100.02% | 23.22 MiB | **`1.034×`** (`+3.4%` RPS) |
| **Pure-Omega `OMFD01` + silicon `gzpack`** (`/om/*`) | **50,944** | **509,440** | **0** | **368 B** | **4.85 ms** | **6.50 ms** | **8.15 ms** | 100.01% | **22.25 MiB** | **`1.117×`** (**`+11.7%` RPS, `-13.0%` wire bytes, `-15.1%` p99**) |

Notice also that **`OMFD01` + silicon `gzpack` (`50,944 req/s`) beats uncompressed `OMFD01` (`47,176 req/s`) by `+8.0%`** even over local loopback, because silicon `gzpack` (`1.27 GB/s`) is fast enough that shrinking kernel TCP copy volume by `5.6×` is a net CPU win.

---

## Architecture (100% Pure Seeded OM-2)

- **`omc-epoll/omc.om`**: Self-hosted OM-2 compiler extended with bounds-checked Linux host words for both AArch64 and x86-64: `epcreate`/`epctl`/`epwait`, hardware ARMv8.1 `crc32`, inline silicon `gzpack`, and native Linux `io_uring` (`urinit`, `urpush`, `urwait`).
- **`om/sha256_hmac.om` + `om/b64url.om` + `om/json_jwt.om`**: FIPS 180-4 SHA-256, RFC 2104 HMAC-SHA256, PBKDF2-HMAC-SHA256, constant-time verify, RFC 8259 JSON parser, and per-request HS256 JWT validation.
- **`om/pgwire.om` + `om/pg_uring.om`** (and Rung 4 `om/pg_multi.om`): Pure-OM PostgreSQL v3 driver (trust, cleartext, SCRAM-SHA-256) with **8 non-blocking Read lanes** and **4 Group-Commit Write lanes** (`BEGIN...COMMIT` up to 64 writes per WAL `fsync`, replying strictly at `ReadyForQuery` after durable commit), using PG binary wire format for `s2` (`/feed`), `s3` (`/posts/:id`), and `s4` (`POST /posts RETURNING id, created_at`), driven via permanent async `IORING_OP_RECV` and ping-pong double-buffered `IORING_OP_SEND`, with atomic complete-query framing across lanes.
- **`om/server_r5.om`** (Rung 5 default): Single-syscall-per-tick `io_uring` event loop (`IORING_SETUP_SUBMIT_ALL | IORING_SETUP_SINGLE_ISSUER | IORING_SETUP_DEFER_TASKRUN`) driving async `ACCEPT`, `POLL_ADD`, pooled `RECV`, zero-copy `gzpack`-into-TX-pool `SEND`, `CLOSE`, and `TIMEOUT` idle sweeps across up to `1,048,576` sockets/process, plus dual-mode JSON + `/om/*` `OMFD01` routes.
- **`om/bench_wire.om`**: Pure-OM-2 `epoll` HTTP/1.1 keep-alive load generator (`19 KiB` static ELF) for reproducible JSON vs `OMFD01` head-to-head benchmarking.

---

## Reproducing

```bash
# Build self-hosted omc-epoll + native Rung 5 io_uring binary (auto-detects aarch64 or x86_64)
bash build.sh

# Run official 42-check challenge verifier
PORT=18800 EXTRA_PORT=18801 bash ../million-users-challenge/test/run.sh .

# Run strict 1-core mload benchmark (requires feed_seed DB and box/setup-app-box.sh sysctls)
bash scripts/bench_1c.sh ./bin/omega-million 700000 5 55s 30s receipts/bench_r5_1c_700k.json
```

## License

Licensed under **Apache-2.0 WITH LLVM-exception** (`LICENSE`); trademark reservations in `NOTICE`.
