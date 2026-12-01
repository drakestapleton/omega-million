# omega-million — Pure Seeded Omega (OM-2) Million Users Challenge Server

**What this unlocks:** Standard web servers (C#, Go, Rust, Node, Java, Python) spend gigabytes of RAM on runtimes, garbage collectors, `libc`, `libpq`, and reverse proxies just to shuttle JSON between users and PostgreSQL. `omega-million` is a **100% pure seeded Omega (OM-2)** HTTP/1.1 + PostgreSQL v3 + RFC 1952 `gzip` + HS256 JWT server compiled straight to a **116 KiB static AArch64 ELF** (and **744 KiB static x86-64 ELF**) with **zero C, zero `libc`, zero `libpq`, zero `zlib`, and zero OpenSSL**.

**The everyday analogy:** Most servers run a massive front-of-house management layer just to carry orders between diners and the kitchen. `omega-million` bolts each diner's table straight to the kitchen over raw Linux `epoll` and pipelined PostgreSQL wire sockets — holding **1,000,000 live concurrent keep-alive users in `34.77 MiB` total peak RAM (`36.5 bytes/user`)**, **`688×` less RAM** than the Go `mload` load generators on the other end of the sockets.

---

## Verified Results (DGX Spark 20-Core Grace ARM64 + PostgreSQL 18.7)

All tests ran against the official `arjaythedev/million-users-challenge` harness (`schema.sql`, `seed/make-seed.sh` deterministic SHA-256 `738d11ab3164c13177e347f75038d1e80b43c64e754544a42d1c32bd8d7bcf1d`, 42-check `test/run.sh`, and official `bench/mload` with `-gzip -think-scale 2.5` and `synchronous_commit = on`).

### 1. Correctness & Compiler Gates (`VERIFIED`)

| Gate | Scope | Outcome |
|---|---|---|
| Self-hosting `omc-epoll` fixpoint (`epcreate`, `epctl`, `epwait`) | Stage 1 == Stage 2 SHA-256 `70f876ace591...` | **PASS** |
| Native AArch64 `epoll` live pipe test + Trap-3 unaligned negative control | Linux ARM64 (`7.0.0-1019-nvidia`) | **PASS** (`rc=0`, neg `rc=103`) |
| Cross-compiled x86-64 `epoll` live test (12B->16B in-place unpack) | `qemu-x86_64` on Spark | **PASS** (`rc=0`) |
| Rung 1 (`pollfds`, 79 KiB ELF) official `test/run.sh` | PG 18.7 SCRAM-SHA-256, dual ports | **42/42 PASS** |
| Rung 2 (`epoll` + PG pipelining, `OMEGA_GZIP=0`) official `test/run.sh` | PG 18.7 SCRAM-SHA-256, dual ports | **42/42 PASS** |
| Rung 3 (`epoll` + PG pipelining + pure-OM `gzip`, `OMEGA_GZIP=1`) | PG 18.7 SCRAM-SHA-256 + `curl --compressed` + `gzip -dc` | **42/42 PASS** + exact byte match (`5,102 B -> 2,519 B`, `2.03×`) |
| Degraded `/health` negative control (unreachable PG port) | HTTP 503 JSON schema | **PASS** (`503`, `status=degraded`) |

### 2. High-Concurrency `mload` Ladder (`SAME_HOST_SPARK_BENCH`)

> **Honest Scope Boundary:** All four runs below executed on a single physical **DGX Spark** (`20×` ARM64 Grace cores, `121 GiB` RAM, Ubuntu 24.04 / Linux `7.0.0-1019-nvidia`) hosting `omega-million`, PostgreSQL 18.7 (`box/postgresql.conf` settings, `synchronous_commit = on`, `enable_memoize = off`), and the `mload` load generators simultaneously over multi-IP loopback (`127.0.0.1..16`, ports `18800,18801`). The official 3-box Synteq 16-core x86-64 benchmark is **NOT_RUN** (official judging is closed); the static x86-64 binary (`bin/omega-million-r2-x86`, `744 KiB`, SHA-256 `ef44ae0a...`) is built and ready for x86-64 hardware.

| Concurrent Users | Omega Workers | Ramp + Hold | Avg RPS (Hold Peak) | Total Requests | Errors | p50 | p95 (<500ms) | p99 (<1000ms) | Total Omega Peak RAM (`VmHWM`) | Verdict |
|---:|---:|---|---:|---:|---:|---:|---:|---:|---:|---|
| **50,000** | 4 | 25s + 30s | 2,053 (3,619) | 112,915 | **0 (`0.000%`)** | 0.33 ms | **1.5 ms** | **2.9 ms** | **11.50 MiB** (`241 B/user`) | **PASS** |
| **250,000** | 8 | 45s + 30s | 9,019 (12,250) | 676,425 | **0 (`0.000%`)** | 0.26 ms | **1.9 ms** | **12.3 ms** | **25.50 MiB** (`107 B/user`) | **PASS** |
| **500,000** | 12 | 60s + 30s | 17,021 (19,872) | 1,531,933 | **0 (`0.000%`)** | 0.30 ms | **2.9 ms** | **40.2 ms** | **38.13 MiB** (`80 B/user`) | **PASS** |
| **1,000,000** | 10 | 90s + 45s | 31,939 (44,500) | 4,311,807 | **0 (`0.000%`)** | 0.43 ms | **23.5 ms** | **306.2 ms** | **34.77 MiB** (`36.5 B/user`) | **PASS** |

Per-endpoint breakdown at **1,000,000 live concurrent users** (`receipts/bench_1m_total.json`):
- `GET /feed`: `2,151,038` ok, `0` fail, `p95 = 14.9 ms`, `p99 = 269.0 ms`
- `GET /posts/:id`: `1,883,762` ok, `0` fail, `p95 = 19.8 ms`, `p99 = 352.0 ms`
- `POST /posts/:id/like`: `244,433` ok, `0` fail, `p95 = 64.2 ms`, `p99 = 328.3 ms`
- `POST /posts`: `32,574` ok, `0` fail, `p95 = 60.5 ms`, `p99 = 288.4 ms`
- `TCP connect`: `1,000,000` dials, `p95 = 3.9 ms`, `p99 = 309.2 ms`

---

## Architecture (100% Pure Seeded OM-2)

- **`omc-epoll/omc.om`**: Adds three portable, bounds-checked Linux host words to `omc` (`epcreate`, `epctl`, `epwait`) for both AArch64 and x86-64 (automatically translating x86-64's packed 12-byte `struct epoll_event` to a portable 16-byte layout in-place).
- **`om/sha256_hmac.om` + `om/b64url.om` + `om/json_jwt.om`**: FIPS 180-4 SHA-256, RFC 2104 HMAC-SHA256, PBKDF2-HMAC-SHA256, constant-time signature verify, RFC 8259 JSON parser, and per-request HS256 JWT validation.
- **`om/pgwire.om` + `om/pg_async.om`**: Pure-OM PostgreSQL v3 wire driver (trust, cleartext, and SCRAM-SHA-256 auth) with two non-blocking lanes per worker inside the same `epoll` loop: a pipelined read lane (batching all reads in an `epwait` pass under a single `Sync`) and a pipelined write lane (per-write `Sync` so FK `23503` errors never poison sibling writes, replying strictly on `ReadyForQuery` after commit).
- **`om/gzip_fast.om`**: Pure-OM RFC 1952 `gzip` + RFC 1951 Fixed-Huffman LZ77 encoder with O(1) generation-stamped 4096-entry hash table and IEEE 802.3 CRC32.
- **`om/server_r2.om`**: CPU-pinned preforked `SO_REUSEPORT` workers serving dual ports (`PORT` + `EXTRA_PORT`), 16 bytes per idle connection (`131,072` slots/worker), 512-slot active partial-I/O buffer pool, and zero-pool fast-path scratch `recv`/`send`.

---

## Reproducing

```bash
# Build self-hosted omc-epoll + native binary (auto-detects aarch64 or x86_64)
bash build.sh

# Run official 42-check challenge verifier
PORT=18800 EXTRA_PORT=18801 bash ../million-users-challenge/test/run.sh .
```

## License

Licensed under **Apache-2.0 WITH LLVM-exception** (`LICENSE`); trademark reservations in `NOTICE`.
