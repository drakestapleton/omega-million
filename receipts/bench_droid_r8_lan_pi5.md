# Rung 8 Physical 2-Box Gigabit Ethernet `OMBG01` Droid Fabric Receipt (`OMBG01_LAN_PI5_7M_SPARK`)

- **Topology:** Real physical 2-box Gigabit Ethernet LAN — **Raspberry Pi 5 (`hub`, ARM64 Cortex-A76 + `sha2`, `eth0`)** serving `droid-r8` (`39 KiB` pure seeded `OM-2`, `WORKERS=2`, `ST_PORT=8850`, `udpbrecv`/`udpbsend` + `W^X` `wx_hmac24`, `wx_hw=1`, `maps_rwx_count=0`, `0` kernel TCP sockets, `2` `SO_REUSEPORT` UDP sockets) <-> **NVIDIA DGX Spark (`enP7s7`, ARM64 Grace + `sha2`)** running `4` parallel `bench-d8` load generators (`20,000` `OMBG01` super-datagrams × `88` `OMDW01` frames each = **`7,040,000` distinct authenticated droid messages**).
- **Authenticated Droid Messages Served:** **`7,040,000`** (`80,000` `OMBG01` super-datagrams × `88` `16 B` non-English Omegese `OMDW01` frames, **`0` errors**).
- **Sustained Physical Gigabit LAN Throughput & Latency:** **`3,718,964.6 authenticated droid msgs/sec`** (**`3.72M msgs/s`**, `42,261.0` `OMBG01` batches/s, `1,893 ms` wall, `p50 <= 630 us`, `p95 <= 960 us`, `p99 <= 1,040 us`).
- **Fail-Closed T-002 Negative Controls (`unverified_never_stop`):**
  - **Forged-MAC `3xx` Emergency Stop (`401`):** **`1,000/1,000` (`100%`)** rejected (`demoted_stops=1000`, **`emitted_stops=0`**).
  - **Replayed `3xx` Emergency Stop (`409`):** **`1,000/1,000` (`100%`)** rejected (**`emitted_stops=0`**).
- **Pi 5 Server Peak RAM (`VmHWM` across master + 2 workers):** **`1,180 KiB` (`1.15 MiB`)** = **`0.1716 bytes/droid`** across `7,040,000` live droids (backed by the `1,073,741,824`-droid `128 MiB` = `0.1250 B/droid` 1-bit rolling-epoch bitmap), **`0` TCP sockets**, **`2` UDP sockets**, **`maps_rwx_count=0`**.
- **Physical NIC Byte Deltas:**
  - Raspberry Pi 5 `eth0`: `rx = 117,626,193 B`, `tx = 7,036,530 B`
  - DGX Spark `enP7s7`: `rx = 5,153,128 B`, `tx = 118,769,524 B`
- **Cleanup:** Temporary `/tmp/droid-r8` stopped and removed immediately after the run; Pi 5 edge services untouched.
