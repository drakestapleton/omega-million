# Rung 11 Pillar 3a Receipt — `OMSK01` Composable Capability-Bounded Skill DAGs on DGX Spark 3-Zone & Raspberry Pi 5 Gigabit LAN (`BENCH_WORMHOLE_DAG_R11`)

- **Source:** `om/wormhole_dag_r11.om` (`sha256=4e60e42dd7450880a98e57ffa79dcff641e2896f16a811bca907d5dcedb4e32a`, 100% pure seeded `OM-2`, zero C, zero `gcc`, zero `libc`, zero Wolfram).
- **Static Oracle (`omega-inspector scan --strict --json`):** `rc=0`, `verdict=CLEAN`, `functions=47`, `edges=62`, `max_regs=15`, `reg_over=0`, `param_over6=0`, `eager_bounds=0`, `unbounded_while=0`, `call_cycles=0`, `zeon_retry_trap=0`.
- **Binary (`aarch64` static ELF, identical on Spark ARMv9.2 & Pi 5 ARMv8.2):** `wormhole_dag_r11` (`35,840 B`, `sha256=b541874fc3ee835ae427f30c737eee5f190cd251d02561ed4f6305672fed1edb`).

## 1. Canonical 4-Skill Cross-ISA `dag_exec_digest` (Native ARM64 W^X `wxseal` + `wxcall`)

| Skill | Topology (Genes from `heldout_genes.omz`) | Native ARM64 W^X Output (Spark & Pi 5 Bit-Exact) |
|---|---|---|
| `SKILL_0` (`TELEMETRY_FILTER`) | 3-node chain `g0 -> g1 -> g2` | `0x0000008a77c3286b` |
| `SKILL_1` (`CAUSAL_BISECT`) | 4-node diamond `g3 -> {g4, g5} -> g6` | `0x2de43a8b83c90582` |
| `SKILL_2` (`OMFD01_CHECKSUM`) | 3-node chain `g7 -> g8 -> g9` | `0x098dbb7a7d01111c` |
| `SKILL_3` (`BYZ_CONSENSUS_FOLD`) | 4-node tree `{g10, g11} -> g12 -> g13` | `0xc06aeed7c62ed789` |
| **Combined `dag_exec_digest`** | `r2 ^ r6 ^ r9 ^ r13` | **`0xe4036fac4f25eb7c`** |

## 2. Live Execution Metrics (Spark 3-Zone 10c + Pi 5 `hub` 2c Physical Gigabit LAN)

| Metric | DGX Spark 3-Zone (`10c`, `om_d11_br0`, MTU-1500) | Raspberry Pi 5 `hub` Physical Gigabit LAN (`2c`, `192.168.1.192:8850`) |
|---|---|---|
| Isolation / Wire | 2 Linux netns (`om_d11_app` vs `om_d11_lg`), **`lo_delta=(0B, 0B)`** (`veth` `rx=7,696,000 B`, `tx=7,696,090 B`) | Physical Gigabit Ethernet (`Spark 192.168.1.108` ↔ `Pi 5 192.168.1.192:8850`, zero firewall edits) |
| Verified W^X Skill DAGs Executed | **`100,000`** (`0` errors) | **`20,000`** (`2 × 10,000`, `0` errors) |
| Sustained Throughput | **`1,204,819.3 DAGs/sec`** (`1.20M DAGs/s`, `83 ms` wall) | **`54,347.8 DAGs/sec`** (`368 ms` max wall; stream 0 `33,783 DAGs/s`) |
| `dag_exec_digest` | **`0xe4036fac4f25eb7c`** | **`0xe4036fac4f25eb7c`** (bit-exact match) |
| W^X `/proc/<pid>/maps` Audit | `maps_rwx_count=0`, `wx_rx_mappings=11` | `maps_rwx_count=0`, `wx_rx_mappings=3` |
| Static DAG Verifier Negative Controls | Cycle `rc=84`: `1,000/1,000`; Depth `>8` `rc=85`: `1,000/1,000`; Cap `rc=86`: `1,000/1,000`; Poison `rc=89`: `1,000/1,000`; **`poison_exec=0`** | Cycle `rc=84`: `1,000/1,000`; Depth `>8` `rc=85`: `1,000/1,000`; Cap `rc=86`: `1,000/1,000`; Poison `rc=89`: `1,000/1,000`; **`poison_exec=0`** |

## 3. Verbatim Outputs

```json
SPARK_3ZONE_DAG_JSON: {"dags_ok": 100000, "errs": 0, "dags_per_sec": 1204819.3, "max_ms": 83, "lo_rx": 0, "lo_tx": 0, "ve_rx": 7696000, "ve_tx": 7696090, "rwx_cnt": 0, "rx_cnt": 11, "neg_tested": 1000, "neg_84": 1000, "neg_85": 1000, "neg_86": 1000, "neg_89": 1000, "poison_exec": 0, "skill0": "0x0000008a77c3286b", "skill1": "0x2de43a8b83c90582", "skill2": "0x098dbb7a7d01111c", "skill3": "0xc06aeed7c62ed789", "dag_exec_digest": "0xe4036fac4f25eb7c"}
PI5_LAN_DAG_0: {"dags_ok":10000,"errs":0,"neg_tested":1000,"neg_84_cycle":1000,"neg_85_depth":1000,"neg_86_cap":1000,"neg_89_poison":1000,"poison_exec":0,"dur_ms":296,"dags_per_sec":33783,"skill0":"0x0000008a77c3286b","skill1":"0x2de43a8b83c90582","skill2":"0x098dbb7a7d01111c","skill3":"0xc06aeed7c62ed789","dag_exec_digest":"0xe4036fac4f25eb7c"}
PI5_LAN_DAG_1: {"dags_ok":10000,"errs":0,"neg_tested":0,"neg_84_cycle":0,"neg_85_depth":0,"neg_86_cap":0,"neg_89_poison":0,"poison_exec":0,"dur_ms":368,"dags_per_sec":27173,"skill0":"0x0000008a77c3286b","skill1":"0x2de43a8b83c90582","skill2":"0x098dbb7a7d01111c","skill3":"0xc06aeed7c62ed789","dag_exec_digest":"0xe4036fac4f25eb7c"}
PI5_DAG_RWX=0 PI5_DAG_RX=3
```
