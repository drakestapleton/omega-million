# Live `x86_64` Linux `io_uring`, Pure-`OM-2` LZ77 `gzip`, & `mload` Verification Receipt

- **Latest Workflow Run:** [`https://github.com/drakestapleton/omega-million/actions/runs/46743815627`](https://github.com/drakestapleton/omega-million/actions/runs/46743815627) (`0b51276`, `main`)
- **Prior Baseline Run:** [`https://github.com/drakestapleton/omega-million/actions/runs/46722779498`](https://github.com/drakestapleton/omega-million/actions/runs/46722779498) (`9512716`, `main`)
- **Scope Labels:** `LIVE_X86_64_CI_IO_URING`, `LIVE_X86_64_CI_MLOAD_BENCH`
- **Runner Kernel:** `Linux 7.0.0-1020-azure x86_64` (`kernel.io_uring_disabled = 0`, 4 vCPUs, 16 GiB RAM)
- **Database:** PostgreSQL 18 service container, deterministic `feed_seed` (`318 MB`, SHA-256 `738d11ab3164c13177e347f75038d1e80b43c64e754544a42d1c32bd8d7bcf1d` matched `OK`)

## 1. Self-Hosting Compiler Fixpoint (`x86_64`)
- `omc-epoll` (`x86_64` Stage 1 == Stage 2 fixpoint): `6d6486ae4cc6da208bec54c531f5bd1fadc5be2b95a573cb973e13d5f7e0532e` (`7.9 MiB` static ELF)
- Zero C, zero Go, zero libc; `build.sh` compiles Rung 5 `io_uring` + pure-`OM-2` Fixed-Huffman LZ77 `gzip` (`om/gzip_fast.om`) natively on `x86_64`.

## 2. Live `x86_64` Functional, Negative Control, & Pure-`OM-2` LZ77 `gzip` Gates
- Official `million-users-challenge/test/run.sh` (`WORKERS=1`, live `x86_64` `io_uring`): **`passed=42 failed=0`**
- Official `million-users-challenge/test/run.sh` (`WORKERS=2`, live `x86_64` `io_uring`): **`passed=42 failed=0`**
- Degraded `/health` `503` negative control (unreachable PostgreSQL port `59999`): **`PASS`** (`HTTP 503`, `{"status":"degraded","db":"unreachable","error":"database unreachable"}`)
- **Pure-`OM-2` Fixed-Huffman LZ77 RFC 1952 `gzip` + `OMFD01` parity on `x86_64`:** **`PASS`**
  - `GET /feed` (`Accept-Encoding: gzip`): `Content-Encoding: gzip` verified, `gzip -dc` round-trip PASS, **`5,102 B -> 2,519 B` (`2.03×` compression)**
  - `GET /om/feed` (`Accept-Encoding: gzip`): `Content-Encoding: gzip` verified, `gzip -dc` round-trip PASS (`OMF1` magic), **`3,757 B -> 2,324 B` (`1.62×` compression, `26.4%` raw reduction vs JSON)**

## 3. Live `x86_64` Multi-User `mload` Benchmark (`LIVE_X86_64_CI_MLOAD_BENCH`)
Official `mload -gzip -think-scale 2.5` against `WORKERS=2` pure-`OM-2` `omega-million` (`io_uring` + pure-`OM-2` LZ77 `gzip`) on GitHub Actions `ubuntu-latest` `x86_64`:

| Concurrent Users | Ramp + Hold | Requests | Fails | Error Rate | Req/s | p50 | p95 | p99 | Pass |
|---:|---|---:|---:|---:|---:|---:|---:|---:|---|
| **25,000** | 20s + 30s | 54,821 | **0** | **0.0000%** | 1,096.4 | 1.01 ms | 4.04 ms | 6.64 ms | **PASS** |
| **50,000** | 30s + 30s | 117,385 | **0** | **0.0000%** | 1,956.4 | 1.38 ms | 12.43 ms | 25.45 ms | **PASS** |

## 4. Baseline `x86_64` `bench_wire` Smoke Benchmark (Run `46722779498`, 64 keep-alive conns, 3s/mode, 0 errors)
| Mode | Reqs | Errors | RPS | Avg Wire Bytes | p50 | p95 | p99 |
|---|---:|---:|---:|---:|---:|---:|---:|
| JSON (`mode=0`) | 30,276 | 0 | 10,092 | 2,729 B | 6.25 ms | 8.05 ms | 9.20 ms |
| `OMFD01` (`mode=1`, Accept-Encoding: gzip) | 43,969 | 0 | 14,656 | 2,053 B | 4.35 ms | 5.35 ms | 6.40 ms |
| `OMFD01` raw (`mode=2`) | 73,097 | 0 | 24,365 | 2,058 B | 2.60 ms | 3.40 ms | 4.25 ms |
