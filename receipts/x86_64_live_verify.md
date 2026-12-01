# Live `x86_64` Linux `io_uring` Verification Receipt (`LIVE_X86_64_CI_IO_URING`)

- **Workflow Run:** [`https://github.com/drakestapleton/omega-million/actions/runs/46722779498`](https://github.com/drakestapleton/omega-million/actions/runs/46722779498)
- **Commit:** `9512716` (`main`)
- **Scope Label:** `LIVE_X86_64_CI_IO_URING`
- **Runner Kernel:** `Linux 7.0.0-1020-azure x86_64` (`kernel.io_uring_disabled = 0`)
- **Database:** PostgreSQL 18 service container, deterministic `feed_seed` (`318 MB`, SHA-256 `738d11ab3164c13177e347f75038d1e80b43c64e754544a42d1c32bd8d7bcf1d` matched `OK`)

## 1. Self-Hosting Compiler Fixpoint & Bit-Exact x86-64 ELF Build
- `omc-epoll` (`x86_64` Stage 1 == Stage 2 fixpoint): `6d6486ae4cc6da208bec54c531f5bd1fadc5be2b95a573cb973e13d5f7e0532e` (`7.9 MiB` static ELF)
- `bin/omega-million` (Rung 5 `io_uring` `x86_64`, `952 KiB` static ELF): `0fecae978a840a6917e0ad5e01e83b62093bb9c01603dc8663a3b12e3e2673a0` (bit-identical to Spark cross-compiled `bin/omega-million-r5-x86`)
- `bin/bench_wire` (`x86_64`, `114 KiB` static ELF): `f462d6cad4a81f5b1b7f9c172ff06eb6636d491bbf3ca09596645cae32443564`

## 2. Live `x86_64` Functional & Negative Control Gates
- Official `million-users-challenge/test/run.sh` (`WORKERS=1`, live `x86_64` `io_uring`): **`passed=42 failed=0`**
- Official `million-users-challenge/test/run.sh` (`WORKERS=2`, live `x86_64` `io_uring`): **`passed=42 failed=0`**
- Degraded `/health` `503` negative control (unreachable PostgreSQL port `59999`): **`PASS`** (`HTTP 503`, `{"status":"degraded","db":"unreachable","error":"database unreachable"}`)
- `OMFD01` (`/om/feed`) vs JSON (`/feed`) live parity on `x86_64`: **`PASS`** (`json_raw=5102 B`, `omf_raw=3757 B`, `26.4%` raw reduction, 4-byte `OMF1` wire magic verified)

## 3. Live `x86_64` `bench_wire` Smoke Benchmark (64 keep-alive conns, 3s/mode, 0 errors)
| Mode | Reqs | Errors | RPS | Avg Wire Bytes | p50 | p95 | p99 |
|---|---:|---:|---:|---:|---:|---:|---:|
| JSON (`mode=0`) | 30,276 | 0 | 10,092 | 2,729 B | 6.25 ms | 8.05 ms | 9.20 ms |
| `OMFD01` (`mode=1`, Accept-Encoding: gzip) | 43,969 | 0 | 14,656 | 2,053 B | 4.35 ms | 5.35 ms | 6.40 ms |
| `OMFD01` raw (`mode=2`) | 73,097 | 0 | 24,365 | 2,058 B | 2.60 ms | 3.40 ms | 4.25 ms |
