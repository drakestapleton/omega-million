# Hostile Chaos & Fault-Injection Stress Gauntlet Receipt (`OMEGA_CHAOS_STRESS_GAUNTLET`)

- **Target:** Pure seeded `OM-2` `omega-million` (Rung 5 `io_uring` + `gzpack` + 8R/4W binary PG, `WORKERS=2`) on DGX Spark Grace ARM64 against isolated PostgreSQL 18.7 (`feed_chaos`, `synchronous_commit = on`).
- **Process Stability:** `0` traps, `0` crashes, `0` worker restarts across all 5 hostile attacks.
- **Resource Bounds:** Baseline FDs `36` -> post-50,000-RST FDs `36` -> final FDs `36` (**zero FD leak**); peak 2-worker `VmHWM` = **`40.40 MiB`**.

| # | Hostile Attack | Result | Verdict |
|---|---|---|---|
| 1 | **Live PG Backend Assassination Storm** (`3×` full `pg_terminate_backend` of all 24 connections under 64-conn load) | `killed_total=72`, auto-healed `24` PG lanes, `/health=200`, `/feed=200` | **PASS** |
| 2 | **Group-Commit Poison Batch (`23503` FK Flood + Valid Writes)** | `bad404=2000 ok_like=2000 ok_create=500 other=0`, durable PG `posts` delta = `+500` (exact `500/500`, `0` contamination) | **PASS** |
| 3 | **Malformed Protocol / JWT / Oversized / Slowloris Flood** | `total_adversarial=5000 slowloris=100 rejected_4xx=4285 closed=715 unexpected_2xx_5xx=0`, `/health=200` during active Slowloris | **PASS** |
| 4 | **50,000 Rapid TCP Connect/RST Churn Storm** | `rst_churn_connects=50000`, FDs `36 -> 36` (zero FD leak, zero stale-gen aliasing) | **PASS** |
| 5 | **64 KiB Large-TX Async Pool & `gzpack` Boundary Hammer** | `large_feed_raw_bytes=12951 json_gz_verified=1600 omf_gz_verified=1600` (100% `gzip -dc` JSON + `OMF1` verified, zero Trap-3) | **PASS** |
