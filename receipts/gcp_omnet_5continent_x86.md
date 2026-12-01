# 5-Continent Global Google Cloud OMNET `x86_64` Benchmark & 12-Node Witness Receipt (`GCP_OMNET_5CONTINENT_X86_BENCH`)

- **Scope Label:** `GCP_OMNET_5CONTINENT_X86_BENCH`
- **Topology (7 Physical Google Cloud `x86_64` Regions across 5 Continents, Private VPC `10.128.0.0/9`, $0.00 Extra VMs):**
  - **App Server (`omega-million` Rung 5 `x86_64` `io_uring` + pure-`OM-2` Fixed-Huffman LZ77 `gzip`, `WORKERS=2`):** Montreal, Canada (`northamerica-northeast1-a`, `Linux 7.0.0-1018-gcp x86_64`, `kernel.io_uring_disabled = 0`, peak **`39.4 MiB` `VmHWM`** across 2 workers + master)
  - **Database Server (isolated PostgreSQL 18.7):** Oregon, USA (`us-west1-b`, `Linux 7.0.0-1018-gcp x86_64`, `synchronous_commit = on`, `enable_memoize = off`, deterministic `feed_seed` `500,000` posts / `50,000` users)
  - **5 Global Load Generators across 5 Continents:**
    1. North America — Iowa, USA (`us-central1-c`, `33.0 ms` RTT to Montreal)
    2. Europe — Netherlands (`europe-west4-a`, `107.1 ms` RTT to Montreal)
    3. South America — São Paulo, Brazil (`southamerica-east1-a`, `127.9 ms` RTT to Montreal)
    4. Asia — Tokyo, Japan (`asia-northeast1-a`, `178.4 ms` RTT to Montreal)
    5. Australia — Sydney, Australia (`australia-southeast1-a`, `222.0 ms` RTT to Montreal)

## 1. Trans-Continental Official 42/42 Conformance Suite & Live `x86_64` LZ77 `gzip`
- **42/42 Conformance (Iowa -> Montreal `omega-million` `x86_64` `io_uring` -> Oregon PG 18.7):** **`passed=42 failed=0`**
- **Live `x86_64` GCP Pure-`OM-2` Fixed-Huffman LZ77 RFC 1952 `gzip` + `OMFD01` parity:**
  - `GET /feed` (`Accept-Encoding: gzip`): `Content-Encoding: gzip` + `gzip -dc` verified, **`5,303 B -> 2,391 B` (`2.22×` compression)**
  - `GET /om/feed` (`Accept-Encoding: gzip`): `Content-Encoding: gzip` + `gzip -dc` verified, **`3,956 B -> 2,188 B` (`1.81×` compression, `-8.5%` gzip wire bytes vs JSON)**

## 2. Synchronized 5-Continent Official `mload` (`receipts/gcp_omnet_5continent_2500.json`)
`2,500` simultaneous users (`500` users per continent × 5 continents, synchronized via `-start`, `20s` ramp + `60s` hold, `-gzip -think-scale 2.5`) hitting Montreal `omega-million` -> Oregon PostgreSQL 18.7:

| Continent / Region | RTT to Montreal | Users | Dials | Fails | Error Rate | p95 | p99 | Verdict |
|---|---:|---:|---:|---:|---:|---:|---:|---|
| North America (`us-central1-c`, Iowa) | 33.0 ms | 500 | 500 | **0** | **0.000%** | 114.3 ms | 117.8 ms | **PASS** |
| Europe (`europe-west4-a`, Netherlands) | 107.1 ms | 500 | 500 | **0** | **0.000%** | 189.9 ms | 193.7 ms | **PASS** |
| South America (`southamerica-east1-a`, São Paulo) | 127.9 ms | 500 | 500 | **0** | **0.000%** | 231.7 ms | 236.4 ms | **PASS** |
| Asia (`asia-northeast1-a`, Tokyo) | 178.4 ms | 500 | 500 | **0** | **0.000%** | 256.0 ms | 258.5 ms | **PASS** |
| Australia (`australia-southeast1-a`, Sydney) | 222.0 ms | 500 | 500 | **0** | **0.000%** | 325.0 ms | 325.0 ms | **PASS** |
| **Merged 5-Continent Total (`8,720` reqs)** | **33–222 ms** | **2,500** | **2,500** | **0** | **0.000%** | **315.5 ms** | **325.0 ms** | **PASS (`max=363 ms`)** |

- **Montreal `omega-million` (`WORKERS=2`) Peak RAM (`VmHWM`):** **`39.4 MiB`** (`20,196 KiB` + `20,164 KiB` workers + `276 KiB` master; `556 MiB` RAM remained available on the `e2-micro` node).

## 3. 5-Continent Pure-`OM-2` `bench_wire` (JSON+gzip vs `OMFD01`+gzip over Global Google Fiber)
16 keep-alive connections, 8 seconds per mode, `0` errors on every continent:

| Continent / Region | Avg RTT | JSON+gzip RPS (Avg Bytes) | `OMFD01`+gzip RPS (Avg Bytes) | Wire Byte Reduction | Errors |
|---|---:|---|---|---:|---:|
| North America (`us-central1-c`) | 33.0 ms | 150 req/s (953 B) | **154 req/s (389 B)** | **-59.2%** | **0** |
| Europe (`europe-west4-a`) | 107.1 ms | 90 req/s (471 B) | **90 req/s (401 B)** | **-14.9%** | **0** |
| South America (`southamerica-east1-a`) | 127.9 ms | 73 req/s (476 B) | **74 req/s (401 B)** | **-15.8%** | **0** |
| Asia (`asia-northeast1-a`) | 178.4 ms | 63 req/s (473 B) | **64 req/s (400 B)** | **-15.4%** | **0** |
| Australia (`australia-southeast1-a`) | 222.0 ms | 52 req/s (475 B) | **53 req/s (399 B)** | **-16.0%** | **0** |

## 4. 12-Node 5-Continent Bit-Exact `OMSC01` Capsule Verification
Paper #67 (`omega_million_uring_collider.omp`, 672 bytes, `x0=0xb2635a97f15bc03f`, `root=0xd49fbf7456aa26ff`) reproduced the **exact bit-identical SHA-256 `139f70811081cbbf08286bd06d7cb19f2e2bbce6e13390aa76476c4b621ece0d`** natively across all **12 independent nodes on 5 continents**:
1. Apple Silicon MacBook (`Darwin arm64`)
2. NVIDIA DGX Spark Grace (`Linux aarch64`)
3. Raspberry Pi 5 `hub` (`Linux 7.0.0-1023-raspi aarch64`)
4. GitHub Actions (`Linux 7.0.0-1020-azure x86_64`, Run `46740412701`)
5. GitLab CI (`Linux 6.12.113+ x86_64`, Intel Xeon Platinum 8581C)
6. GCP North America — Iowa (`us-central1-c`, `Linux 6.12.117+deb13-cloud-amd64 x86_64`)
7. GCP North America — Oregon (`us-west1-b`, `Linux 7.0.0-1018-gcp x86_64`)
8. GCP North America — Montreal (`northamerica-northeast1-a`, `Linux 7.0.0-1018-gcp x86_64`)
9. GCP Europe — Netherlands (`europe-west4-a`, `Linux 7.0.0-1018-gcp x86_64`)
10. GCP Asia — Tokyo (`asia-northeast1-a`, `Linux 7.0.0-1018-gcp x86_64`)
11. GCP Australia — Sydney (`australia-southeast1-a`, `Linux 7.0.0-1018-gcp x86_64`)
12. GCP South America — São Paulo (`southamerica-east1-a`, `Linux 7.0.0-1018-gcp x86_64`)

## 5. Clean Teardown & Live OMNET Service Health
- Stopped `omega-million` on Montreal, stopped & deleted `/var/tmp/pg18_omnet` on Oregon, removed `/tmp/om-global-test` on all 7 GCP regions, and verified all live `omega-droid`, `omega-exit`, and `omega-forge-mirror` services remained `active (running)` with zero disruption.
