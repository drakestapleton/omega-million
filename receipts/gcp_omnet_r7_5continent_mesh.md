# Rung 7 Live 7-Region, 5-Continent Dual-Transport Singularity Mesh Receipt (`GCP_OMNET_R7_5CONT_MESH`)

- **Engine:** `om/omega_mesh_r7.om` (`322,212 B` / `315 KiB` pure seeded `OM-2` `target x86linux` static ELF compiled with `omc-epoll`; zero C, zero `libc`, zero Raft/Paxos, zero Wolfram, zero `iptables` touches).
- **Static Audit:** `omega-inspector scan om/omega_mesh_r7.om --strict --json` -> **`rc=0` `CLEAN`** (`functions=78`, `edges=133`, `max_regs=13`, `reg_over=0`, `param_over6=0`, `decl_after_fn=0`, `nested_new=0`, `long_ident=0`, `eager_bounds=0`, `unbounded_while=0`, `witt_xor_guard=0`, `call_cycles=0`, `zeon_retry_trap=0`).
- **Rung 7 Upgrades:**
  1. **Batched Group-Commit WAL:** coalesces all writes per `25 ms` window (or `>= 32 KiB` buffer) into ONE `pwrite` + ONE `fdsync`, plus coalesced `gzpack` `/feed` slab rebuilds (eliminating Rung 6's per-write `fdsync` stall).
  2. **Dual-Transport Continental Edge:** serves official `mload`-compatible HTTP/1.1 TCP (`PORT=18800,18801`, pre-compressed `gzpack` slabs) AND native `OMST02` authenticated UDP (`ST_PORT=19100`, midstate-cached RFC 2104 HMAC-SHA256, `0` kernel TCP sockets/user, `401` on forged MAC, `409` on replay) inside the same single-binary `epoll` loop.
  3. **In-Protocol Deterministic Partition-Heal (`OMAE01` Anti-Entropy):** `POST /mesh/partition?drop=1|0` deterministically drops all inbound/outbound gossip UDP datagrams without touching host `iptables`; `POST /mesh/heal` + periodic `1 s` `OMAE01` digest/pull sync on UDP `19200` replays missing `OMDL01` deltas idempotently until 7/7 regions converge bit-identically.
- **Cluster Topology:** All **7 live GCP OMNET `e2-micro` regions** across **5 continents** in a full 6-peer `OMDL01`+`OMAE01` mesh (UDP `19200` over internal GCP VPC `10.0.0.0/8`):
  - `rid=0`: North America — US-Central (`privacyvpn`, `us-central1-c`, `10.128.0.2`, active)
  - `rid=1`: North America — US-West (`headscale-exit-or`, `us-west1-b`, `10.138.0.2`, passive)
  - `rid=2`: North America — Canada (`omega-exit-ca`, `northamerica-northeast1-a`, `10.162.0.2`, passive)
  - `rid=3`: Europe — Netherlands (`omega-exit-eu`, `europe-west4-a`, `10.164.0.2`, active)
  - `rid=4`: Asia — Tokyo (`omega-exit-jp`, `asia-northeast1-a`, `10.146.0.2`, active)
  - `rid=5`: Oceania — Sydney (`omega-exit-au`, `australia-southeast1-a`, `10.152.0.2`, active)
  - `rid=6`: South America — São Paulo (`omega-exit-br`, `southamerica-east1-a`, `10.158.0.2`, active)

## 1. Test A — Synchronized 5-Continent `50,000`-User TCP Run (`10,000`/continent × 5) — **PASS (`0.0000%` err)**

- **Merged 5-Continent Official `mload -merge` Result (`receipts/gcp_omnet_r7_5cont_50k_merged.json`):**
  - **`users = 50,000`**, **`pass = true`**, **`reqs = 109,841`**, **`fails = 0` (`err_pct = 0.0000%`)**, **`req/s = 2,195.5`**, **`p50 = 0.21 ms`**, **`p95 = 1.48 ms`**, **`p99 = 3.15 ms`**, `max = 161.96 ms`.
  - **Versus Rung 6 `50,000`-User TCP Baseline (`p95 = 980.8 ms`, `pass = false`):** **`662.7×` lower merged `p95`** (`1.48 ms` vs `980.8 ms`), turning Rung 6's `50k` FAIL into a clean **5-continent PASS**!
  - Per-endpoint merged `p95`: `GET /feed` `0.61 ms` (`52,830` OK, `0` fail), `GET /posts/:id` `1.80 ms` (`50,131` OK, `0` fail), `POST /posts/:id/like` `2.16 ms` (`6,090` OK, `0` fail), `POST /posts` `2.22 ms` (`790` OK, `0` fail).
- **Per-Continent Breakdown (`10,000` TCP users each, `-ramp 20s -hold 30s -gzip -think-scale 2.5`):**
  - North America (`privacyvpn`, `us-central1-c`): `p50 = 0.17 ms`, `p95 = 1.95 ms`, `p99 = 3.41 ms`, `fails = 0`, `pass = true`
  - Europe (`omega-exit-eu`, `europe-west4-a`): `p50 = 0.22 ms`, `p95 = 0.94 ms`, `p99 = 3.03 ms`, `fails = 0`, `pass = true`
  - Asia (`omega-exit-jp`, `asia-northeast1-a`): `p50 = 0.24 ms`, `p95 = 1.43 ms`, `p99 = 3.44 ms`, `fails = 0`, `pass = true`
  - Oceania (`omega-exit-au`, `australia-southeast1-a`): `p50 = 0.19 ms`, `p95 = 1.02 ms`, `p99 = 3.18 ms`, `fails = 0`, `pass = true`
  - South America (`omega-exit-br`, `southamerica-east1-a`): `p50 = 0.21 ms`, `p95 = 0.85 ms`, `p99 = 2.77 ms`, `fails = 0`, `pass = true`
- **7/7 Bit-Identical Global Convergence + Group-Commit WAL Coalescing (`6,835` cross-continent deltas):**
  - ALL 7 regions (including passive `us-west1-b` and `northamerica-northeast1-a`): **`posts = 991`, `likes = 6,044`, `mesh_root = 0x738ab74f7a3c304f`**, `bad_deltas = 0`, `wal_deltas = 6,835` coalesced into `666–1,023` `fdsync` flushes (`6.7×–10.3×` coalescing), `avail_mib = 476–621 MiB`.

## 2. Test B — Synchronized 5-Continent `500,000`-User `OMST02` Authenticated UDP Run (`100k`/continent × 5) — **PASS (`0` err, `< 0.4 ms` p95)**

- **Global Total:** **`500,000 / 500,000` distinct authenticated users OK (`0` errors)**, **`1,000 / 1,000` forged-MAC `401` rejected (`200/200` per continent)**, **`10 / 10` replay `409` rejected** on `privacyvpn`, **`OMST02_KERNEL_TCP_SOCKETS = 0`** (`0` kernel TCP sockets/user).
- **Per-Continent `OMST02` Breakdown (`ST_USERS=100000`, `ST_NEG=200`, disjoint `ST_OFF` `0..400000`):**
  - North America (`privacyvpn`): `100,000/100,000` OK, `0` err, `200/200` `401`, `p50 = 0.13 ms` (`130 us`), `p95 = 0.28 ms` (`280 us`), `p99 = 0.37 ms` (`370 us`), `748 req/s`
  - Europe (`omega-exit-eu`): `100,000/100,000` OK, `0` err, `200/200` `401`, `p50 = 0.18 ms` (`180 us`), `p95 = 0.39 ms` (`390 us`), `p99 = 3.18 ms` (`3180 us`), `787 req/s`
  - Asia (`omega-exit-jp`): `100,000/100,000` OK, `0` err, `200/200` `401`, `p50 = 0.17 ms` (`170 us`), `p95 = 0.38 ms` (`380 us`), `p99 = 3.49 ms` (`3490 us`), `749 req/s`
  - Oceania (`omega-exit-au`): `100,000/100,000` OK, `0` err, `200/200` `401`, `p50 = 0.13 ms` (`130 us`), `p95 = 0.32 ms` (`320 us`), `p99 = 2.22 ms` (`2220 us`), `3,622 req/s`
  - South America (`omega-exit-br`): `100,000/100,000` OK, `0` err, `200/200` `401`, `p50 = 0.14 ms` (`140 us`), `p95 = 0.33 ms` (`330 us`), `p99 = 2.44 ms` (`2440 us`), `3,534 req/s`
- **7/7 Bit-Identical Global Convergence (`31,250` live cross-continent `OMDL01` deltas + `301` live `OMAE01` heals):**
  - ALL 7 regions converged bit-for-bit to **`posts = 200`, `likes = 31,250`, `mesh_root = 0x72611e8388627c96`** (`bad_deltas = 0`, `wal_deltas = 31,250` coalesced into `1,314–3,534` `fdsync` flushes = up to `23.8×` coalescing, `avail_mib = 478–615 MiB`).

## 3. Test C — Live Continental Partition-Heal (Asia `omega-exit-jp`) + Bit-Flip Tamper Control — **PASS**

- **Step 1 (Isolate Asia without touching `iptables`):** `POST /mesh/partition?drop=1` on `omega-exit-jp` (`{"rid":4,"partition_drop":1}`).
- **Step 2 (Concurrent Divergent Writes):** Sent `5` posts + `5` likes concurrently to each of NA, EU, AU, BR AND isolated JP.
  - **6 Connected Regions (`us-central1-c`, `us-west1-b`, `ca`, `eu`, `au`, `br`):** `posts = 220`, `likes = 31,270`, **`mesh_root = 0xe6075cf751bce64f`**.
  - **Isolated Asia (`omega-exit-jp`, `partition_drop = 1`):** `posts = 205`, `likes = 31,255`, **`mesh_root = 0x8adf79cd4555e336`**.
  - **Divergence Proved:** `root_jp (0x8adf79cd4555e336) != root_us (0xe6075cf751bce64f)`.
- **Step 3 (Unpartition + `OMAE01` Anti-Entropy Heal):** `POST /mesh/partition?drop=0` on `omega-exit-jp` + `POST /mesh/heal`.
  - **7/7 Bit-Identical Convergence Proved:** ALL 7 regions converged bit-for-bit to **`posts = 225`, `likes = 31,275`, `mesh_root = 0xfe85b8410eb04cef`** (`bad_deltas = 0`, `ae_heals` incremented on all 7 nodes including `4` on `omega-exit-jp`).
- **Step 4 (Tamper Negative Control):** Injected 1 bit-flipped `OMDL01` UDP datagram (`pkt[36] ^= 0xFF`) to `10.128.0.2:19200` (`privacyvpn`).
  - Result: `bad_deltas` incremented **`0 -> 1`**, **`mesh_root` remained bit-identical (`0xfe85b8410eb04cef`)**.

## 4. Mandatory Full 7/7 Teardown & Health Verification — **PASS**

- `privacyvpn` (`us-central1-c`): `REMAINING=0`, `/tmp/om-r7-mesh` deleted, `avail_mib=484`.
- `headscale-exit-or` (`us-west1-b`): `REMAINING=0`, `net.netfilter.nf_conntrack_max=7680`, `net.core.somaxconn=4096`, `avail_mib=619`, `omega-droid,omega-exit,omega-forge-mirror` = `active,active,active`.
- `omega-exit-ca` (`northamerica-northeast1-a`): `REMAINING=0`, `net.netfilter.nf_conntrack_max=7680`, `net.core.somaxconn=4096`, `avail_mib=609`, `svcs=active,active,active`.
- `omega-exit-eu` (`europe-west4-a`): `REMAINING=0`, `net.netfilter.nf_conntrack_max=7680`, `net.core.somaxconn=4096`, `avail_mib=596`, `svcs=active,active,active`.
- `omega-exit-jp` (`asia-northeast1-a`): `REMAINING=0`, `net.netfilter.nf_conntrack_max=7680`, `net.core.somaxconn=4096`, `avail_mib=609`, `svcs=active,active,active`.
- `omega-exit-au` (`australia-southeast1-a`): `REMAINING=0`, `net.netfilter.nf_conntrack_max=7680`, `net.core.somaxconn=4096`, `avail_mib=595`, `svcs=active,active,active`.
- `omega-exit-br` (`southamerica-east1-a`): `REMAINING=0`, `net.netfilter.nf_conntrack_max=7680`, `net.core.somaxconn=4096`, `avail_mib=609`, `svcs=active,active,active`.
