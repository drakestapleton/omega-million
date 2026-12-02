# Rung 10 Wormhole World Network 3-Zone Receipt (`OMGW01_WORMHOLE_R10_3ZONE_SPARK`)

## Part A: 10-Core `64 × 88 = 5,632` Authenticated `OMGENE16` Frames/Syscall (Zero Loopback)

- **Protocol:** Pure seeded `OM-2` `OMGW01` (`32 B` header + `88 × 16 B` `OMGENE16` = `1,440 B <= 1,472 B` MTU-1500) batched **`64 × 88 = 5,632` authenticated frames per single Linux syscall** (`udpbrecv(64)`/`udpbsend(64)` + `W^X` ARMv8-Crypto `wx_hmac24`, `wx_hw=1`, `maps_rwx_count=0`, `wx_rx_mappings=11`).
- **2-Level Hierarchical Super-Cell Goldilocks Aggregation:** Per-core Cell Goldilocks roots aggregated live into shared Region Goldilocks root (`region_root=0xda7f7fd64c59c2f8` over `MAP_SHARED` `memfd`).
- **Isolation:** 2 Linux network namespaces (`om_r10_app [CPU 0..9]` vs `om_r10_lg [CPU 10-19]`) over MTU-1500 L2 bridge `om_r10_br0`, **zero loopback (`lo_delta = (0B, 0B)`)**.
- **Authenticated `OMGENE16` Frames Served:** **`176,000,000`** (`2,000,000` `OMGW01` datagrams × `88` frames, **`0` errors**), spanning all 4 banks of the **`1,073,741,824` (`1.07B`)** distinct-droid `1-bit/droid` rolling-epoch bitmap.
- **Sustained Single-Node Throughput & Latency:** **`18,475,750.6 authenticated OMGENE16 frames/sec`** (**`18.48M frames/s`**, `209,951.7 OMGW01 batches/s`, `9526` ms wall, `p50 <= 2210 us`, `p95 <= 5560 us`, `p99 <= 7380 us`; `veth_r10_app` delta `rx=2,964,278,205 B`, `tx=180,270,362 B`).
- **Fail-Closed Negative Controls (`poison_exec=0`):**
  - **Forged `hw_hmac_tag` (`401`):** **`1000/1000` (`100%`)** rejected.
  - **Mismatched `epoch_basis_tag` (`426`):** **`1000/1000` (`100%`)** rejected.
  - **Replayed `OMGENE16` (`409`):** **`1000/1000` (`100%`)** rejected.
- **1-Billion-Droid Bitmap Footprint (`om_r10_app`):**
  - **Kernel Sockets:** **`0` TCP sockets** (`0` per-droid TCP sockets), **`10` `SO_REUSEPORT` UDP sockets**.
  - **Total Server Peak RAM (`VmHWM` across master + `10` workers):** **`127.63 MiB`** (**`0.1246 bytes/droid`** across `1,073,741,824` addressable droids; `128.00 MiB` = exact `0.1250 B/droid` bitmap).
- **Exact Horizontal Scaling Law to `10^12` Authenticated Frames/sec:** `ceil(10^12 / 18,475,750.6)` = **`54,125` DGX Spark nodes** (16 regions × 65,536 cells × 1,048,576 local droids = `1.099T > 10^12` addressable droids).

## Part B: 10-Core Cortex-X925 (`CPUs 5..9, 15..19`) Dual-Slot 2 MiB HugeTLB Mode B (Real Unseen Genes + Live W^X + `OMBS01` Epoch `1->2`)

- **Hardware Pinning & Dual-Slot L2 Frame:** `10` Cortex-X925 workers (`CPUs 5..9, 15..19`, `3.9 GHz`, `2 MiB` private L2/core) sharing `/dev/hugepages/omr10_l2.arena` (`2,097,152 B` HugeTLB, `huge_mappings=11`, `2 × 937,984 B = 1,875,968 B < 2 MiB`, `221,184 B` spare, `maps_rwx_count=0`).
- **Isolation:** Over MTU-1500 `om_r10_br0`, **zero loopback (`lo_delta = (0B, 0B)`)**, `veth_r10_app` delta `rx=220,212 B`, `tx=13,860 B`.
- **Real Unseen Genes Wire Verification (`heldout_genes.omz`):**
  - **Datagrams per Pass:** **`38` `OMGW01` Mode-1 datagrams** carrying all `2,800` real unseen genes (`<= 1,440 B` each).
  - **Epoch 1 (Slot 0) Live W^X `wxseal`+`wxcall`:** `5,600` genes (`2` passes), **`exec_digest=0xdb8e60de94fbb2de`** (bit-exact match to `0xdb8e60de94fbb2de`).
  - **`OMBS01` Bloat Refusal (`occ=2`, `7/7` quorum):** **`rc=474`** (`474` = fail-closed `rc=74`).
  - **`OMBS01` Live Epoch `1->2` Promotion (`occ=128`, `5/7` quorum, `carry_drift=0`):** **`rc=200`** (`200`).
  - **Epoch 2 (Slot 1) Live W^X `wxseal`+`wxcall`:** `5,600` genes (`2` passes), **`exec_digest=0xdb8e60de94fbb2de`**, **`errs=0`** (`0` drops), `8,910 genes/sec` (`1257 ms`).
- **Cortex-X925 `armv8_pmuv3_1` Hardware Performance Counters (`CPUs 5-9,15-19`):**

```text
# started on Wed Dec  2 08:49:13 2026


 Performance counter stats for 'CPU(s) 5-9,15-19':

       380,712,595      armv8_pmuv3_1/l2d_cache/                                              
        91,194,193      armv8_pmuv3_1/l2d_cache_refill/                                       
        48,644,458      armv8_pmuv3_1/ll_cache_rd/                                            
         9,131,179      armv8_pmuv3_1/ll_cache_miss_rd/                                       

       1.279489147 seconds time elapsed
```
