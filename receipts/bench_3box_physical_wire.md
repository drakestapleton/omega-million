# 3-Box Physical Gigabit Ethernet LAN Benchmark Receipt (`THREE_BOX_PHYSICAL_LAN_BENCH`)

- **Scope Label:** `THREE_BOX_PHYSICAL_LAN_BENCH`
- **Physical Topology (3 separate computers, zero loopback, zero shared CPU/RAM/NIC):**
  - **Box 1 (App Server):** Raspberry Pi 5 `hub` (`LAN-Pi5`, `Linux 7.0.0-1023-raspi aarch64`, 4-core Cortex-A76, `WORKERS=2` pinned strictly to `CPU 0,1` via `taskset -c 0,1`, ports `18680,18681`, staged strictly in `tmpfs` `/tmp/omega-million-3box`)
  - **Box 2 (Database):** NVIDIA DGX Spark (`LAN-Spark:15434`, isolated temp PostgreSQL 18.7 `/tmp/pg18_3box`, `synchronous_commit=on`, `enable_memoize=off`, `500,000` posts, `50,000` users, `0.65 ms` LAN RTT from Pi 5)
  - **Box 3 (Load Generator):** Apple Silicon MacBook (`LAN-MacBook`, macOS `arm64`, native `mload` binary) + DGX Spark pure-`OM-2` `bench_wire` (`BENCH_HOST=<pi5-lan-ip>`) for wire-format comparison over physical Gigabit Ethernet
- **Compiler Parity:** `omc-epoll` self-hosting fixpoint built natively on Pi 5 matched Spark bit-for-bit (`sha256=55eb54025317407e4e9dead9a5633cff3cacae9f0096051ce6b7dd7af1a6cdc9`, `omega-million` `163 KiB`).

## 1. Official 42/42 Conformance Suite Across 3 Physical Machines
- Command: `bash test/test.sh <pi5-lan-url>:18680` (from MacBook -> Pi 5 -> Spark PG `:15434`)
- Result: **`passed=42 failed=0`**

## 2. Official `mload` Across Physical Gigabit Ethernet (`receipts/bench_3box_physical_5k.json`)
- Command: `mload -target <pi5-lan-ip> -ports 18680,18681 -users 5000 -ramp 15s -hold 30s -gzip -think-scale 2.5`
- Result: **`PASS`**
  - Concurrent users: **5,000** (`5,000/5,000` active keep-alive connections)
  - Error rate: **`0.000%` (`0` errors)**
  - Throughput: `99 req/s` average (realistic `-think-scale 2.5`)
  - Latency: **`p95 = 11.1 ms`**, **`p99 = 38.6 ms`**
  - Pi 5 Server `VmHWM`: **`38.9 MiB` total** (`19,516 KiB` + `19,412 KiB` across 2 workers pinned to `CPU 0` and `CPU 1`)
- Note on `15,000`-user attempt from MacBook: the macOS Go client hit `kern.maxfilesperproc` (`too many open files`) on the client side while Pi 5 remained healthy (`p95 = 9.6 ms`, `38.9 MiB` `VmHWM`). Full `1,000,000`-user non-loopback scale is verified in `THREE_ZONE_ISOLATED_SPARK_BENCH` (`receipts/bench_3zone_2c_1m_5m.json`).

## 3. Pure-`OM-2` `bench_wire` Head-to-Head Across Physical Gigabit Ethernet
64 keep-alive connections, 5 seconds per mode, identical endpoint mix (50% `/feed`, 40% `/posts/:id`, 8% `/like`, 2% `POST /posts`), `BENCH_HOST=<pi5-lan-ip>`, `PORT=18680`, `EXTRA_PORT=18681`, `0` errors:

| Mode | Reqs (5s) | Errors | Throughput | Avg Wire Bytes | p50 | p95 | p99 |
|---|---:|---:|---:|---:|---:|---:|---:|
| JSON + gzip (`mode=0`) | 156,573 | **0** | **31,314 req/s** | 428 B | 1.65 ms | 4.55 ms | 9.05 ms |
| **`OMFD01` + gzip (`mode=1`)** | **171,510** | **0** | **34,302 req/s (+9.5%)** | **377 B (-11.9%)** | **1.40 ms** | **3.55 ms** | 14.95 ms |
| `OMFD01` raw (`mode=2`) | 168,206 | **0** | **33,641 req/s (+7.4%)** | 2,055 B | 1.45 ms | 3.85 ms | 5.45 ms |

## 4. Clean Teardown & Live Production Non-Impact
- Pi 5 staging `/tmp/omega-million-3box` deleted, temporary UFW rule (`18680:18681`) removed (`UFW_18680_REMOVED_OK`).
- Spark temp PG `/tmp/pg18_3box` stopped & deleted, temporary `nft` rule removed (`NFT_3BOX_REMOVED_OK`).
- Live edge sites verified HTTP `200` before, during, and after teardown: `https://interplane.io/` (`200`), `https://www.aienos.com/` (`200`).
