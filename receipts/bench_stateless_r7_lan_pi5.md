# Rung 7 Physical 2-Box Gigabit Ethernet `OMST02` Receipt (`OMST02_LAN_PI5_1M_SPARK`)

- **Topology:** Real physical 2-box Gigabit Ethernet LAN — **Raspberry Pi 5 (`hub`, ARM64 Cortex-A76 + `sha2`, `eth0`)** serving `omega-stateless-r7` (`39 KiB` pure seeded `OM-2`, `WORKERS=2`, `ST_PORT=8850`, `wx_hw=1`, `maps_rwx_count=0`, `0` kernel TCP sockets, `2` `SO_REUSEPORT` UDP sockets) <-> **NVIDIA DGX Spark (`enP7s7`, ARM64 Grace + `sha2`)** running `8` parallel `bench-stateless-r7` load generators (`125,000` users each = `1,000,000` distinct authenticated users).
- **Distinct Authenticated Users Served:** **`1,000,000`** (`1,000,000` OK, **`0` errors**).
- **Full CRUD Breakdown:** `OP=1 FEED = 875,000`, `OP=2 POST = 15,624` (live `OMFD01`+`gzpack` slab rebuilds `<= 1,400 B`), `OP=3 LIKE = 46,872`, `OP=4 CREATE = 62,504` (Goldilocks additive `causal_root`).
- **Fail-Closed Negative Controls:**
  - **Forged-MAC (`401`):** **`1,000/1,000` (`100%`)** bit-flipped RFC 2104 HMAC-SHA256 tags rejected with `401`.
  - **Monotonic Anti-Replay (`409`):** **`1,000/1,000` (`100%`)** replayed `seq <= prev_seq` datagrams rejected with `409`.
- **Latency (Physical Gigabit Ethernet Wire RTT):** **`p50 <= 250 us` (`0.25 ms`)**, **`p95 <= 360 us` (`0.36 ms`)**, **`p99 <= 490 us` (`0.49 ms`)**.
- **Aggregate Throughput:** **`29,316.9 req/s`** (`34,110 ms` wall across 8 streams, `371,358,784 B` authenticated `OMFD01`+`gzpack` payload received — **`2.15x` faster** than Rung 6's `13,652.8 req/s` with `p99` cut from `940 us` to `490 us`!).
- **Pi 5 Server Peak RAM (`VmHWM` across master + 2 workers):** **`2,256 KiB` (`2.20 MiB`)** = **`2.31 bytes/user`**, **`0` TCP sockets**, **`2` UDP sockets**, **`maps_rwx_count=0`**.
- **Physical NIC Byte Deltas:**
  - Raspberry Pi 5 `eth0`: `rx = 60,701,803 B`, `tx = 414,127,300 B`
  - DGX Spark `enP7s7`: `rx = 399,736,141 B`, `tx = 74,625,354 B`
- **Cleanup:** Temporary `/tmp/omst-r7` stopped and removed immediately after the run; Pi 5 edge services untouched.
