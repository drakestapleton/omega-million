# Physical 2-Box Gigabit Ethernet `OMST01` Receipt (`OMST01_LAN_PI5_SPARK`)

- **Topology:** Real physical 2-box Gigabit Ethernet LAN — **Raspberry Pi 5 (`hub`, ARM64 Cortex-A76, `eth0`)** serving `omega-stateless` (`17 KiB` pure seeded `OM-2`, `WORKERS=2`, `ST_PORT=8850`, `0` kernel TCP sockets, `2` `SO_REUSEPORT` UDP sockets) <-> **NVIDIA DGX Spark (`enP7s7`, ARM64 Grace)** running `4` parallel `bench-stateless` load generators (`50,000` users each = `200,000` distinct authenticated users).
- **Distinct Authenticated Users Served:** **`200,000`** (`200,000` OK, **`0` errors**).
- **Forged-MAC Negative Control:** **`1,000/1,000` (`100%`)** bit-flipped RFC 2104 HMAC-SHA256 tags rejected with `401`.
- **Latency (Physical Gigabit Ethernet Wire RTT):** **`p50 = 240 us` (`0.24 ms`)**, **`p95 <= 400 us` (`0.40 ms`)**, **`p99 <= 940 us` (`0.94 ms`)**.
- **Aggregate Throughput:** **`13,652.8 req/s`** (`14,649 ms` wall across 4 streams, `78,537,500 B` authenticated `OMFD01`+`gzpack` payload received).
- **Pi 5 Server Peak RAM (`VmHWM` across master + 2 workers):** **`956 KiB` (`0.93 MiB`)** = **`4.89 bytes/user`**, **`0` TCP sockets**, **`2` UDP sockets**.
- **Physical NIC Byte Deltas:**
  - Raspberry Pi 5 `eth0`: `rx = 12,322,744 B`, `tx = 87,361,191 B`
  - DGX Spark `enP7s7`: `rx = 84,486,572 B`, `tx = 15,014,905 B`
- **Cleanup:** Temporary `/tmp/omst-pi5` stopped and removed immediately after the run; Pi 5 edge services untouched.
