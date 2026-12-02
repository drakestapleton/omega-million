# Rung 7 Ultra-Dense Full-CRUD Stateless Wire Receipt (`OMST02_50M_3ZONE_SPARK`)

- **Protocol:** Pure seeded `OM-2` `OMST02` (`32 B` RFC 2104 HMAC-SHA256 authenticated datagram fused with live `W^X` ARMv8-Crypto `wx_hmac24`, `wx_hw=1`, `maps_rwx_count=0`, `wx_rx_mappings=7`).
- **Isolation:** 2 Linux network namespaces (`om_st_app [CPU 0..5]` vs `om_st_lg [CPU 8-19]`) over MTU-1500 L2 bridge `om_st_br0`, **zero loopback (`lo_delta = (0B, 0B)`)**.
- **Distinct Authenticated Concurrent Users Served:** **`50,000,000`** (`50,000,000` OK, **`0` errors**).
- **Full CRUD Breakdown:** `OP=1 FEED=43,750,003`, `OP=2 POST=781,248` (live `OMFD01`+`gzpack` slab rebuild `<= 1,400 B`), `OP=3 LIKE=2,343,745`, `OP=4 CREATE=3,125,004` (Goldilocks additive `causal_root`).
- **Fail-Closed Negative Controls:**
  - **Forged-MAC (`401`):** **`1000/1000` (`100%`)** bit-flipped HMAC-SHA256 tags rejected with `401`.
  - **Monotonic Anti-Replay (`409`):** **`1000/1000` (`100%`)** replayed `seq <= prev_seq` datagrams rejected with `409`.
- **Kernel Socket Footprint (`om_st_app`):** **`0` TCP sockets** (`0` per-user kernel sockets!), **`6` `SO_REUSEPORT` UDP sockets** (1 per core).
- **Total Server Peak RAM (`VmHWM` across master + `6` workers):** **`96.03 MiB`** (**`2.01 bytes/user`** across `50,000,000` distinct users!).
- **Aggregate Throughput & Latency:** **`293,709.9 req/s`** (`170236` ms wall, `p50 <= 30 us`, `p95 <= 70 us`, `p99 <= 240 us`, `18.50 GB` authenticated payload received; `veth_st_app` delta `rx=3,700,159,318 B`, `tx=20,600,635,677 B`).
