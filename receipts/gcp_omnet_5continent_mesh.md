# Live 7-Region, 5-Continent Deterministic `OMEGA-MEMO` Causal Delta Mesh Receipt (`GCP_OMNET_5CONT_MESH`)

- **Engine:** `om/omega_mesh.om` (`203 KiB` pure seeded `OM-2` `target x86linux` static ELF; zero C, zero `libc`, zero Raft/Paxos, zero cross-continent synchronous write locks).
- **Cluster Topology:** All **7 live GCP OMNET `e2-micro` regions** across **5 continents** in a full 6-peer `OMDL01` (`48 B` binary UDP gossip, port `19200` over internal GCP VPC `10.0.0.0/8`, local `fdsync` WAL):
  - `rid=0`: North America — US-Central (`us-central1-c`, `10.128.0.2`, active load hub)
  - `rid=1`: North America — US-West (`us-west1-b`, `10.138.0.2`, passive replica)
  - `rid=2`: North America — Canada (`northamerica-northeast1-a`, `10.162.0.2`, passive replica)
  - `rid=3`: Europe — Netherlands (`europe-west4-a`, `10.164.0.2`, active load hub)
  - `rid=4`: Asia — Tokyo (`asia-northeast1-a`, `10.146.0.2`, active load hub)
  - `rid=5`: Oceania — Sydney (`australia-southeast1-a`, `10.152.0.2`, active load hub)
  - `rid=6`: South America — São Paulo (`southamerica-east1-a`, `10.158.0.2`, active load hub)
- **Commutative CRDT Protocol:** Global `post_id = (lamport_ts << 8) | rid` (`rid < 256`), idempotent like set-union, order-independent additive Goldilocks (`GF_P = 2^64 - 2^32 + 1`) `mesh_root`, SplitMix64 integrity checksum per `48 B` `OMDL01` datagram.

## 1. Synchronized 5-Continent `20,000`-User Run (`4,000`/continent × 5) — **PASS (`0.000%` err)**

- **Merged 5-Continent Official `mload -merge` Result (`gcp_omnet_5cont_mesh_20k_merged.json`):**
  - **`users = 20,000`**, **`pass = true`**, **`err = 0.000%` (`0` fails)**, **`p50 = 0.2 ms`**, **`p95 = 3.3 ms`**, **`p99 = 4.9 ms`**, `max = 223 ms`, `req/s = 251`.
  - Per-endpoint merged `p95`: `GET /feed` `0.5 ms` (`5,437` OK, `0` fail), `GET /posts/:id` `0.4 ms` (`5,083` OK, `0` fail), `POST /posts/:id/like` `5.9 ms` (`727` OK, `0` fail), `POST /posts` `6.0 ms` (`87` OK, `0` fail).
  - **Versus Rung 5 Single-Origin `20,000`-User Baseline (`2,110.2 ms` FAIL):** **`639.45×` lower merged `p95`** (`3.3 ms` vs `2,110.2 ms`, and `541.08×` lower than the slowest individual continent at `3.9 ms`)!
- **Per-Continent Breakdown (`4,000` users each, `-gzip -think-scale 2.5`):**
  - North America (`us-central1-c`): `p95 = 0.6 ms`, `p99 = 2.2 ms`, `err = 0.000%`, `pass = true`
  - Europe (`europe-west4-a`): `p95 = 3.2 ms`, `p99 = 5.6 ms`, `err = 0.000%`, `pass = true`
  - Oceania (`australia-southeast1-a`): `p95 = 3.2 ms`, `p99 = 4.5 ms`, `err = 0.000%`, `pass = true`
  - South America (`southamerica-east1-a`): `p95 = 3.8 ms`, `p99 = 5.3 ms`, `err = 0.000%`, `pass = true`
  - Asia (`asia-northeast1-a`): `p95 = 3.9 ms`, `p99 = 5.4 ms`, `err = 0.000%`, `pass = true`
- **7/7 Bit-Identical Global Convergence After 3s Gossip Drain (`816` cross-continent deltas):**
  - ALL 7 regions (including passive `us-west1-b` and `northamerica-northeast1-a`): **`posts = 288`, `likes = 728`, `mesh_root = 0x943b006030bba05a`** (`bad_deltas = 0`, `avail_mib = 470–610 MiB`).

## 2. Tamper Negative Control — **PASS**

- Injected 1 bit-flipped `OMDL01` UDP datagram (`pkt[36] ^= 0xFF`) to `us-central1-c:19200`.
- Result: `bad_deltas` incremented `0 -> 1`, **`mesh_root` remained bit-identical (`0x943b006030bba05a`)** across all 7 nodes.

## 3. Synchronized 5-Continent `50,000`-User Stress Run (`10,000`/continent × 5) — **0.000% Error + 7/7 Bit-Identical Convergence**

- **Merged Result (`gcp_omnet_5cont_mesh_50k_merged.json`):** `users = 50,000`, `err = 0.000%` (`0` fails), `p50 = 0.4 ms`, `GET /feed p95 = 1.8 ms`, overall `p95 = 980.8 ms` (`pass = false` due to shared `e2-micro` CPU burst cap at `10k` TCP conns/VM; NA `us-central1-c` passed at `p95 = 250.9 ms`).
- **7/7 Bit-Identical Global Convergence (`1,689` cross-continent deltas):** ALL 7 regions converged bit-for-bit to **`posts = 384`, `likes = 1505`, `mesh_root = 0xf3f8c1207ebfb925`** (`avail_mib = 471–593 MiB`, zero OOMs).

## 4. Mandatory Full Teardown Verification (All 7 Nodes) — **PASS**

- `REMAINING = 0` (`omega-mesh` and `mload-x86` stopped) on all 7 nodes.
- `net.netfilter.nf_conntrack_max = 7680` and `net.core.somaxconn = 4096` restored on all 6 exit nodes (`us-west1-b`, `northamerica-northeast1-a`, `europe-west4-a`, `asia-northeast1-a`, `australia-southeast1-a`, `southamerica-east1-a`).
- `/tmp/om-mesh-test` removed on all 7 nodes; existing OMNET services (`omega-droid,omega-exit,omega-forge-mirror`) verified `active,active,active`; `avail_mib = 476–609 MiB`.
