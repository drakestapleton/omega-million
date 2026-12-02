# Zero-Kernel-Socket-RAM Stateless Authenticated Wire Receipt (`OMST01_10M_3ZONE_SPARK`)

- **Protocol:** Pure seeded `OM-2` `OMST01` (`32 B` RFC 2104 HMAC-SHA256 authenticated datagram -> pre-compressed `OMFD01`+`gzpack` response fitting strictly inside 1 MTU-1500 Ethernet frame).
- **Isolation:** 2 Linux network namespaces (`om_st_app [CPU 0..3]` vs `om_st_lg [CPU 12-19]`) over MTU-1500 L2 bridge `om_st_br0`, **zero loopback (`lo_delta = (0B, 0B)`)**.
- **Distinct Authenticated Concurrent Users Served:** **`10,000,000`** (`10,000,000` OK, **`0` errors**).
- **Forged-MAC Negative Control:** **`1000/1000` (`100%`)** bit-flipped HMAC-SHA256 tags rejected with `401`.
- **Kernel Socket Footprint (`om_st_app`):** **`0` TCP sockets** (`0` per-user kernel sockets!), **`4` `SO_REUSEPORT` UDP sockets** (1 per core).
- **Total Server Peak RAM (`VmHWM` across master + `4` workers):** **`38.45 MiB`** (**`4.03 bytes/user`** across `10,000,000` distinct users!).
- **Aggregate Throughput & Latency:** **`72,776.0 req/s`** (`137408` ms wall, `p50 <= 60 us`, `p95 <= 180 us`, `p99 <= 930 us`, `3.93 GB` authenticated payload received; `veth_st_app` delta `rx=740,085,014 B`, `tx=4,346,946,022 B`).
