# Rung 10 Pillar 2 Physical Gigabit LAN Receipt — Pi 5 `hub` (`2c`) ↔ DGX Spark (`OMGW01_WORMHOLE_R10_LAN_PI5`)

- **Physical Wire:** Gigabit Ethernet (`Spark enP7s7 192.168.1.108` ↔ `Raspberry Pi 5 hub eth0 192.168.1.192:8850`, zero firewall edits, zero loopback).
- **Server (`wormhole_world_r10` on Pi 5 `hub` `ARMv8.2`, `WORKERS=2`, `sha256=2cddae9306b480e47bc7063a3bb462bf2fe92ac5ed5ca87d035c54493b2b48ee`):** Pure seeded `OM-2` static ELF (`58,812 B`), `wx_hw=1`, **`maps_rwx_count=0`**, peak `VmHWM=8,704 KiB` (`8.50 MiB` across master + 2 workers).
- **Client (`bench_wormhole_r10` on DGX Spark `ARMv9.2`, `sha256=cdaaf5c5608ecdfa52ac0648db8b7b56742f1ddf956bfc2de689138584e089bf`):** Pure seeded `OM-2` static ELF (`55,328 B`), `wx_hw=1`.

## 1. Mode A — Physical Gigabit LAN Burst (`2c` Pi 5 `hub`, `OMGW01` `88 × 16 B` `OMGENE16`)

- **Authenticated `OMGENE16` Frames Served:** **`2,640,000`** (`30,000` `OMGW01` datagrams × `88` frames across 2 parallel streams, **`0` errors**).
- **Aggregate Wire Throughput & Latency:** **`1,752,988.0 authenticated OMGENE16 frames/sec`** (**`1.75M frames/s`**, `19,920.3 OMGW01 batches/s`, `1,506 ms` max wall; stream 0 peak `1,430,119 frames/s`, `p50 <= 1,170 us`, `p95 <= 2,870 us`, `p99 <= 4,190 us`).
- **Fail-Closed Negative Controls (`poison_exec=0`):**
  - **Forged `hw_hmac_tag` (`401`):** **`1,000 / 1,000` (`100%`)** rejected.
  - **Mismatched `epoch_basis_tag` (`426`):** **`1,000 / 1,000` (`100%`)** rejected.
  - **Replayed `OMGENE16` (`409`):** **`1,000 / 1,000` (`100%`)** rejected.

## 2. Mode B — Physical Gigabit LAN Real Unseen Genes + Live W^X + `OMBS01` Epoch `1->2`

- **Datagrams per Pass:** **`38` `OMGW01` Mode-1 datagrams** carrying all `2,800` real unseen genes (`heldout_genes.omz`, `<= 1,440 B` each).
- **Epoch 1 (Slot 0) Live W^X `wxseal`+`wxcall` on Pi 5 `ARMv8.2`:** `5,600` genes (`2` passes), **`exec_digest=0xdb8e60de94fbb2de`**.
- **`OMBS01` Bloat Refusal (`occ=2`, `7/7` quorum):** **`bloat_rc=474`** (`rc=74`).
- **`OMBS01` Live Epoch `1->2` Promotion (`occ=128`, `5/7` quorum, `carry_drift=0`):** **`promote_rc=200`**.
- **Epoch 2 (Slot 1) Live W^X `wxseal`+`wxcall` on Pi 5 `ARMv8.2`:** `5,600` genes (`2` passes), **`exec_digest=0xdb8e60de94fbb2de`**, **`errs=0`** (`0` drops), **`7,598 genes/sec`** (`1,474 ms`).

## 3. Verbatim Wire Output

```json
LAN_MODE_A_0: {"mode":"A","batches":15000,"frames_ok":1320000,"errs":0,"neg_tested":1000,"neg_401_forged":1000,"neg_426_epoch":1000,"neg_409_replay":1000,"poison_exec":0,"dur_ms":923,"batch_rps":16251,"droid_msgs_per_sec":1430119,"p50_us":590,"p95_us":2090,"p99_us":3890,"region_root":18013816753269443184,"wx_hw":1}
LAN_MODE_A_1: {"mode":"A","batches":15000,"frames_ok":1320000,"errs":0,"neg_tested":0,"neg_401_forged":0,"neg_426_epoch":0,"neg_409_replay":0,"poison_exec":0,"dur_ms":1506,"batch_rps":9960,"droid_msgs_per_sec":876494,"p50_us":1170,"p95_us":2870,"p99_us":4190,"region_root":12903746482076839107,"wx_hw":1}
LAN_MODE_B: {"mode":"B","dgrams_per_pass":38,"rounds":2,"ep1_genes_ok":5600,"ep2_genes_ok":5600,"errs":0,"bloat_rc":474,"promote_rc":200,"ep1_digest":"0xdb8e60de94fbb2de","ep2_digest":"0xdb8e60de94fbb2de","dur_ms":1474,"genes_per_sec":7598,"wx_hw":1}
PI5_RWX_CNT=0 PI5_VMHWM_KB=8704
```
