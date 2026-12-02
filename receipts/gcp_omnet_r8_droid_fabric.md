# Rung 8 Live 7-Region, 5-Continent Non-English `OMDW01`/`OMBG01` Droid Fabric Receipt (`GCP_OMNET_R8_DROID_FABRIC`)

- **Engine:** `/tmp/om-r8-stage/omega_droid_mesh_r8.om` (`249,490 B` / `244 KiB` pure seeded `OM-2` `target x86linux` static ELF compiled with `omc-epoll`; zero C, zero `libc`, zero Raft/Paxos, zero Wolfram, zero `iptables` touches).
- **Load Generator:** `/tmp/om-r8-stage/bench_droid_mesh_r8.om` (`131,004 B` / `128 KiB` pure seeded `OM-2` `target x86linux` static ELF).
- **Non-Breaking `omega-droid-net` Relay:** `omega-droid-net/src/droid_relay_ombg01.om` (`20,892 B` `a64linux`, `127,760 B` `x86linux`; `OMBG_SELFTEST=1` PASS; `6/6` existing `omega-droid-net/bin/SHA256SUMS.txt` binaries verified `OK` & untouched).
- **Static Audit (`3/3` `omega-inspector scan --strict --json` `rc=0` `CLEAN`):**
  - `omega_droid_mesh_r8.om`: `rc=0 CLEAN` (`functions=65`, `max_regs=13`, `reg_over=0`, `0` hazards, `0` call cycles)
  - `bench_droid_mesh_r8.om`: `rc=0 CLEAN` (`functions=24`, `max_regs=15`, `reg_over=0`, `0` hazards, `0` call cycles)
  - `omega-droid-net/src/droid_relay_ombg01.om`: `rc=0 CLEAN` (`functions=24`, `max_regs=13`, `reg_over=0`, `0` hazards, `0` call cycles)
- **Wire & Safety Properties:**
  - `OMDW01`: `16 B` fixed-width non-English Omegese droid frame (3-digit codebook `1..40`/`300..311`, T-002 trits `{0=help, 1=task, 2=stop, 3=silence}`, 32-bit `droid_id`).
  - `OMBG01`: `88`-frame coalesced super-datagram (`32 B` header + `88 × 16 B` = `1,440 B <= 1,472 B` MTU-1500 UDP payload), authenticated by Goldilocks `batch_root` + RFC 2104 HMAC-SHA256.
  - T-002 Forged-Stop Demotion (`unverified_never_stop`): forged (`401`) or replayed (`409`) `3xx` emergency stops are refused fail-closed, increment `emerg_demoted`, and never increment `stops_accepted`.
  - Byzantine Peer Quarantine: `bad_deltas[peer_rid] >= 3` isolates the peer (`quarantined_mask |= (1 << rid)`) and drops subsequent traffic (`quar_drops++`) without corrupting Goldilocks `fabric_root`.
  - `OMAE02` Merkle-Delta Anti-Entropy: deterministic cascading partition recovery over UDP `19220` (`POST /fabric/partition?drop=1|0` + `POST /fabric/heal`, zero `iptables` touches).

## 1. Phase 1 — 5-Continent `OMBG01` 88-Frame Coalesced Droid Swarm (`220,000` Frames + `750` Forged/Replayed `3xx` Stops) — **PASS**

- **5-Continent Aggregate:** **`2,500 / 2,500` batches (`220,000 / 220,000` authenticated non-English `OMDW01` frames, `0` errors)**, **`973,960` aggregate frames/sec** across 5 shared GCP `e2-micro` VMs, **`500 / 500` forged `3xx` emergency stops refused `401`**, **`250 / 250` replayed `3xx` emergency stops refused `409`**, **`emerg_demoted = 750` (`150`×5)**, **`stops_accepted = 0`**.
- **Per-Continent Breakdown (`500` batches × `88` frames = `44,000` frames each, `100` forged `3xx`, `50` replay `3xx`):**
  - North America (`privacyvpn`, `us-central1-c`): `44,000` OK, `0` err, **`252,873` frames/s**, `p50 = 220 us`, `p95 = 280 us`, `p99 = 350 us`, `100/100` `401`, `50/50` `409`
  - Europe (`omega-exit-eu`, `europe-west4-a`): `44,000` OK, `0` err, **`181,818` frames/s**, `p50 = 280 us`, `p95 = 390 us`, `p99 = 3,110 us`, `100/100` `401`, `50/50` `409`
  - Asia (`omega-exit-jp`, `asia-northeast1-a`): `44,000` OK, `0` err, **`179,591` frames/s**, `p50 = 270 us`, `p95 = 430 us`, `p99 = 3,420 us`, `100/100` `401`, `50/50` `409`
  - Oceania (`omega-exit-au`, `australia-southeast1-a`): `44,000` OK, `0` err, **`149,152` frames/s**, `p50 = 280 us`, `p95 = 640 us`, `p99 = 4,620 us`, `100/100` `401`, `50/50` `409`
  - South America (`omega-exit-br`, `southamerica-east1-a`): `44,000` OK, `0` err, **`210,526` frames/s**, `p50 = 240 us`, `p95 = 310 us`, `p99 = 2,960 us`, `100/100` `401`, `50/50` `409`
- **7/7 Bit-Identical Global Convergence:** ALL 7 regions (including passive `headscale-exit-or` and `omega-exit-ca`) converged bit-for-bit to **`batches = 2,500`, `frames = 220,000`, `fabric_root = 0x1f8ad404081aca3b`** (`bad_deltas = 0`, `wal_flushes = 45–55`, `avail_mib = 488–618 MiB`).

## 2. Phase 2 — Cascading 2-Continent Partition (Asia `JP` + South America `BR`) + `OMAE02` Merkle-Delta Heal — **PASS**

- **Step 1 (Simultaneous 2-Continent Partition without touching `iptables`):** `POST /fabric/partition?drop=1` on `omega-exit-jp` (`rid=4`) AND `omega-exit-br` (`rid=6`), followed by concurrent `OMBG01` writes (`50` batches each to NA/EU/AU, `40` batches to isolated JP, `30` batches to isolated BR).
  - **3-Way Continental Divergence Proved:**
    - 5 Connected Regions (`us-central1-c`, `us-west1-b`, `ca`, `eu`, `au`): `batches = 2,650`, `frames = 233,200`, **`fabric_root = 0x475787aa07d7d78a`**
    - Isolated Asia (`omega-exit-jp`, `partition_drop = 1`): `batches = 2,540`, `frames = 223,520`, **`fabric_root = 0x0fda7205ea26ef76`**
    - Isolated South America (`omega-exit-br`, `partition_drop = 1`): `batches = 2,530`, `frames = 222,640`, **`fabric_root = 0x933a20cd7c979a49`**
- **Step 2 (Stage 1 Cascading Heal — Asia Rejoined, BR Still Isolated):** `POST /fabric/partition?drop=0` on `omega-exit-jp` + `POST /fabric/heal`.
  - **6/7 Regions Converged Bit-Identically:** `batches = 2,690`, `frames = 236,720`, **`fabric_root = 0x37a725abe9e3fcc5`** (BR stayed isolated at `0x933a20cd7c979a49`).
- **Step 3 (Stage 2 Cascading Heal — South America Rejoined):** `POST /fabric/partition?drop=0` on `omega-exit-br` + `POST /fabric/heal`.
  - **ALL 7/7 Regions Converged Bit-Identically:** **`batches = 2,720`, `frames = 239,360`, `fabric_root = 0xab5672755e60ccd3`** (`bad_deltas = 0`, `ae_heals = 3–11`, `avail_mib = 488–620 MiB`).

## 3. Phase 3 — Byzantine-Tampered Peer Quarantine Negative Control — **PASS**

- Injected 5 forged `OMBG01` UDP datagrams carrying forged `301` emergency stop frames (`trit = 2`) claiming `origin_rid = 7` to `10.128.0.2:19220` (`privacyvpn`).
- Result on `privacyvpn`:
  - First 3 forged packets incremented `bad_deltas: 0 -> 3`, `emerg_demoted: 150 -> 153`, and tripped **`quarantined_mask = 128` (`1 << 7`)**.
  - Subsequent 2 packets were dropped immediately by quarantine (**`quar_drops = 2`**) before reaching verification.
  - **`stops_accepted = 0`** and **`fabric_root` remained bit-identical (`0xab5672755e60ccd3`)**.

## 4. Non-Breaking `omega-droid-net` `OMBG01` Relay Verification — **PASS**

- File: `/Users/drakestapleton/workspace/omega-droid-net/src/droid_relay_ombg01.om`.
- Built-in selftest (`OMBG_SELFTEST=1` on Spark): `OMBG01_RELAY_SELFTEST PASS: mtu_fit=1440<=1472 valid_88=ok forged_3xx_401=1 replay_3xx_409=1 emerg_demoted=2 byz_quar_mask=32 quar_drops=1 stops_forwarded=0`.
- Non-breaking integrity check: `shasum -a 256 -c omega-droid-net/bin/SHA256SUMS.txt` -> **6/6 existing binaries `OK`** (`omega-droid-node`, `omega-forge-mirror`, `omega-credit-ledger` on `a64linux` & `x86linux` completely untouched).

## 5. Mandatory Full 7/7 Teardown & Health Verification — **PASS**

- `privacyvpn` (`us-central1-c`): `REMAINING=0`, `/tmp/om-r8-mesh` deleted, `avail_mib=491`.
- `headscale-exit-or` (`us-west1-b`): `REMAINING=0`, `net.netfilter.nf_conntrack_max=7680`, `net.core.somaxconn=4096`, `avail_mib=619`, `omega-droid,omega-exit,omega-forge-mirror` = `active,active,active`.
- `omega-exit-ca` (`northamerica-northeast1-a`): `REMAINING=0`, `net.netfilter.nf_conntrack_max=7680`, `net.core.somaxconn=4096`, `avail_mib=615`, `svcs=active,active,active`.
- `omega-exit-eu` (`europe-west4-a`): `REMAINING=0`, `net.netfilter.nf_conntrack_max=7680`, `net.core.somaxconn=4096`, `avail_mib=606`, `svcs=active,active,active`.
- `omega-exit-jp` (`asia-northeast1-a`): `REMAINING=0`, `net.netfilter.nf_conntrack_max=7680`, `net.core.somaxconn=4096`, `avail_mib=609`, `svcs=active,active,active`.
- `omega-exit-au` (`australia-southeast1-a`): `REMAINING=0`, `net.netfilter.nf_conntrack_max=7680`, `net.core.somaxconn=4096`, `avail_mib=601`, `svcs=active,active,active`.
- `omega-exit-br` (`southamerica-east1-a`): `REMAINING=0`, `net.netfilter.nf_conntrack_max=7680`, `net.core.somaxconn=4096`, `avail_mib=613`, `svcs=active,active,active`.
