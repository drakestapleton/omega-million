# 5-Continent GCP OMNET Max-Stress & Failure-Cliff Receipt (`GCP_OMNET_5CONTINENT_MAX_STRESS`)

- **Topology (Zero-Loopback, 7 Live `x86_64` Google Cloud `e2-micro` Regions across 5 Continents):**
  - **App Server (`omega-million`, pure seeded `OM-2` `target x86linux` `io_uring`, `WORKERS=2`, `prlimit --nofile=131072`):** `northamerica-northeast1-a` (Montreal, Canada) on private VPC ports `18800,18801`.
  - **Database Server (isolated PostgreSQL 18.7, `synchronous_commit = on`, `enable_memoize = off`):** `us-west1-b` (Oregon, USA; `~70 ms` cross-continent RTT from Montreal) on port `15436`.
  - **5 Simultaneous Load-Generator Continents (`mload` `-gzip -think-scale 2.5`, `4,000` distinct tokens per continent = `20,000` total):**
    1. `us-central1-c` (Iowa, North America)
    2. `europe-west4-a` (Netherlands, Europe)
    3. `asia-northeast1-a` (Tokyo, Asia)
    4. `australia-southeast1-a` (Sydney, Oceania)
    5. `southamerica-east1-a` (São Paulo, South America)
- **Peak App Memory (`omega-million` master + 2 workers on Montreal `e2-micro` across 10k, 20k, and 640-stream storms):** **`59.02 MiB`** (`60,440 KiB` total `VmHWM`: master `272 KiB`, worker 1 `30,816 KiB`, worker 2 `29,352 KiB`).
- **Process Stability & Production Hygiene:** `0` crashes, `0` traps, `0` OOM kills across all 7 `e2-micro` nodes (all nodes remained `449–618 MiB` available RAM throughout). Full teardown verified after run: Montreal `omega-million` stopped, Oregon `/var/tmp/pg18_omnet` stopped & deleted, `nf_conntrack_max=7680` & `somaxconn=4096` restored, `/tmp/om-global-test` removed, and production services (`omega-droid`, `omega-exit`, `omega-forge-mirror`) verified `active` across all exit nodes.

## 1. Synchronized 5-Continent `mload` Escalation (`10k -> 20k` Failure Cliff)

| Tier | Users (Per Cont × 5) | Reqs | Fails | Err % | RPS | p50 | p95 | p99 | Max | Verdict | Receipt |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---|---|
| **10,000 Global Users** | `2,000 × 5` (`30s`+`45s`) | `29,430` | **`0`** | **`0.0000%`** | `392.4` | `203.6 ms` | **`306.2 ms`** | `318.6 ms` | `421.0 ms` | **PASS** | `receipts/gcp_omnet_5cont_10k.json` |
| **20,000 Global Users (Cliff)** | `4,000 × 5` (`45s`+`45s`) | `60,294` | **`0`** | **`0.0000%`** | `669.9` | `211.9 ms` | `2,110.2 ms` | `4,916.4 ms` | `7,104.6 ms` | **FAIL (`p95 > 500 ms` SLO)** | `receipts/gcp_omnet_5cont_20k.json` |

### Per-Continent Breakdown (`10,000` PASS vs `20,000` SLO Cliff)

| Continent (GCP Region) | `10k` Reqs / Fails | `10k` p50 / p95 / p99 | `20k` Reqs / Fails | `20k` p50 / p95 / p99 |
|---|---:|---:|---:|---:|
| **North America** (`us-central1-c`, Iowa) | `5,952 / 0` | `95.6 / 105.6 / 113.2 ms` | `12,104 / 0` | `96.5 / 1,764.2 / 4,724.6 ms` |
| **Europe** (`europe-west4-a`, Netherlands) | `5,877 / 0` | `175.4 / 186.2 / 197.6 ms` | `12,076 / 0` | `175.4 / 2,068.7 / 4,819.5 ms` |
| **South America** (`southamerica-east1-a`, São Paulo) | `5,859 / 0` | `203.6 / 224.9 / 234.0 ms` | `12,030 / 0` | `207.7 / 2,110.2 / 5,015.2 ms` |
| **Asia** (`asia-northeast1-a`, Tokyo) | `5,851 / 0` | `243.6 / 253.4 / 258.5 ms` | `12,090 / 0` | `243.6 / 2,307.9 / 4,965.6 ms` |
| **Oceania** (`australia-southeast1-a`, Sydney) | `5,891 / 0` | `288.4 / 318.6 / 325.0 ms` | `11,994 / 0` | `288.4 / 2,240.1 / 5,065.4 ms` |

- **Failure Mechanism at `20,000`:** Zero errors (`0/60,294` failures, `20,000/20,000` TCP dials succeeded, `3,144` likes + `398` creates 100% durable in Oregon PG 18.7). The `pass=false` verdict is strictly the `500 ms` `p95` latency SLO triggered by `e2-micro` shared-vCPU burst exhaustion combined with `~70 ms` cross-continent Montreal → Oregon PG RTT queueing at `670 req/s`.

## 2. Simultaneous 5-Continent Saturated `bench_wire` Storms (`320` & `640` Concurrent Streams)

All 5 continents fired simultaneously against Montreal (`15 s` per storm, pure-`OM-2` Fixed-Huffman LZ77 `gzip` on `x86_64`):

| Storm | Wire Mode | Aggregate RPS | Avg Bytes / Req | Wire Savings vs JSON+gzip | Notes |
|---|---|---:|---:|---:|---|
| **320 streams** (`64`/cont × 5) | `MODE=0` (`JSON+gzip`) | `1,712 req/s` | `721–731 B` | baseline | Iowa `633`, NL `345`, BR `289`, JP `242`, AU `203` |
| **320 streams** (`64`/cont × 5) | `MODE=1` (`OMFD01+gzip`) | **`1,718 req/s`** | **`667–680 B`** | **`-7.4%` avg bytes** | Iowa `640`, NL `345`, BR `288`, JP `242`, AU `203` |
| **640 streams** (`128`/cont × 5) | `MODE=0` (`JSON+gzip`) | **`2,844 req/s`** | `725–734 B` | baseline | `e2-micro` vCPU burst saturation (`p95 = 500 ms` cap on JP/AU/BR) |
| **640 streams** (`128`/cont × 5) | `MODE=1` (`OMFD01+gzip`) | `2,181 req/s` | **`673–678 B`** | **`-7.4%` avg bytes** | Post-burst `e2-micro` CPU-credit throttle (`p95 = 500 ms` cap) |
