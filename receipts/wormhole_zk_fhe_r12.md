# Rung 12 Pillar 1 Receipt — `OMZK-GENE` (`OMZG01`) + `OMFHE-GENE` (`N=4096, Depth=2`) 3-Local-ISA Parity & Physical Gigabit LAN Split Blind Compute (`WORMHOLE_ZK_FHE_R12`)

- **Source:** `om/wormhole_zk_fhe_r12.om` (`sha256=8dbb6e0b8ac3eca46b361a0054ae01624e339c6b508bc6dc8a82d16e09647c59`, 100% pure seeded `OM-2`, zero C, zero `gcc`, zero `libc`, zero Wolfram).
- **Static Oracle (`omega-inspector scan --strict --json`):** `rc=0`, `verdict=CLEAN`, `functions=191`, `edges=447`, `max_regs=15`, `reg_over=0`, `param_over6=0`, `decl_after_fn=0`, `unbounded_while=0`, `call_cycles=0`, `zeon_retry_trap=0`.
- **Compiled Static Binaries (Self-Hosted `omc-epoll`):**
  - `a64macos` (Apple Silicon, ad-hoc signed): `a04879c21958e8bc375edfc63cb62fe6a9bbaef83a8fcf9da76d3ffa4b051800`
  - `a64linux` (DGX Spark & Pi 5 `hub`, `139,256 B`): `3cb2969fb7c9ecd7f398f74c9030a26bee9031be8e164dbfd0b8bac6c8d5b59a`
  - `x86linux` (staged for 7-region GCP, `882,879 B`): `3ef93b5e388470bd6767fa70576a89be532da500596f68e680b4c234368bb15d`

## 1. 2026-11-28 Cryptographic Floor Declaration

- **RLWE/BFV (`OMFHE-GENE`):** `scheme=RLWE_BFV`, `ring_dimension=4096`, `log2_q=108` (`<= 109` HES v1.1 128-bit ceiling), `sigma=3.2`, `secret=ternary`, `plaintext_modulus=257`, `depth=2`, `claims_crypto_security=true`.
- **ZK-STARK (`OMZK-GENE` / `OMZG01` `0x3130475a4d4f0001`, `192 B` header + `279,168 B` proof = `279,360 B`):** `scheme=ZK_STARK_FRI`, Goldilocks `p=2^64-2^32+1`, `field_bits=64`, `extension_degree=2`, `challenge_bits=128`, `trace_n=256`, `lde_n=8192`, `blowup_factor=16`, `fri_rounds=9`, `fri_queries=44`, `pow_grinding_bits=16`, `conjectured_soundness_bits=128`, `proven_johnson_bits=104`, `claims_crypto_security=true`.
- **Rung 11 Execution Anchors Bound into `OMZG01`:** `exec_digest=0xdb8e60de94fbb2de`, `dag_exec_digest=0xe4036fac4f25eb7c`.

## 2. 3-Local-ISA Bit-Exact `selftest` Parity (Apple Silicon MacBook == DGX Spark == Raspberry Pi 5 `hub`)

| Metric | Apple Silicon MacBook (`a64macos`) | DGX Spark (`ARMv9.2`) | Raspberry Pi 5 `hub` (`ARMv8.2`) |
|---|---|---|---|
| Depth-1 BFV (`4,096` coeffs) | `0` mismatches, `nb=69`, `238.96 ms` | `0` mismatches, `nb=69`, `223.10 ms` | `0` mismatches, `nb=69`, `525.45 ms` |
| Depth-2 BFV (`4,096` coeffs) | `0` mismatches, `nb=51`, `119.40 ms` | `0` mismatches, `nb=51`, `111.47 ms` | `0` mismatches, `nb=51`, `259.90 ms` |
| BFV Neg Controls (`wrong_sk` / `ct_tamper`) | `4,075` / `1` mismatches (REJECTED) | `4,075` / `1` mismatches (REJECTED) | `4,075` / `1` mismatches (REJECTED) |
| `fhe_ct_sha256` | `4558d5ebd94e89b57ea1ea02a94a40edea930a7c84ff4f8ba382c60a1dd12adb` | **IDENTICAL** | **IDENTICAL** |
| `stark_trace_merkle_root` | `b3c512eb7c07187b98d7f27fe9dc6843d3bc821a747c8113c400b15d859a2cae` | **IDENTICAL** | **IDENTICAL** |
| `stark_proof_sha256` | `bf4766373b19468f5d71c2a8342e93c8e414d17c1a760d6da5c01cc14c59491f` | **IDENTICAL** | **IDENTICAL** |
| `stark_pow_nonce` / `receipt_bytes` | `245852` / `279,360 B` | `245852` / `279,360 B` | `245852` / `279,360 B` |
| STARK Prove / Verify Latency | `3,372.98 ms` / `109.79 ms` | `2,946.83 ms` / `93.12 ms` | `6,173.22 ms` / `201.34 ms` |
| 6/6 STARK Forgery Controls (`rc=61`) | `111 / 107 / 106 / 10 / 2 / 103` (ALL `rc=61`) | `111 / 107 / 106 / 10 / 2 / 103` (ALL `rc=61`) | `111 / 107 / 106 / 10 / 2 / 103` (ALL `rc=61`) |

## 3. True Physical Gigabit LAN Split Blind Compute (Spark Client ↔ Pi 5 `hub` Blind Worker)

1. **Spark Client (`blind-client-gen`):** Generated `req.omfe` (`1,703,936 B`, `sk_in_req=0`, `req_sha256=afa94e36061932eb3361e5d5254e2e65526dc529d41c861465668fc714c49da0`) and kept `sk.bin` (`65,536 B`) strictly on Spark (NEVER transmitted to Pi 5).
2. **Pi 5 `hub` Untrusted Blind Worker (`blind-worker-eval`, ZERO `sk.bin` present on Pi 5):** Executed Depth-1 + Depth-2 relinearized BFV homomorphic Wormhole gene evaluation and proved `279,360 B` `OMZG01` FRI STARK in `1,955.96 ms`, writing `resp.omzg` (`410,432 B`):
   - `fhe_ct_sha256 = 4558d5ebd94e89b57ea1ea02a94a40edea930a7c84ff4f8ba382c60a1dd12adb`
   - `stark_trace_merkle_root = 87e9123def5a6abeba72f3a4fb1a7fb5324776b7ac8ec8a974846105e4378805`
   - `stark_proof_sha256 = 0372e6945d1e2d1aad448e0aaf37905315e84403e36483c6f6130385dd54f0de`
   - `stark_pow_nonce = 523`
3. **Spark Client (`blind-client-verify`):** Verified `OMZG01` STARK + cryptographic floors **BEFORE** decryption (`stark_verified_before_decrypt=1`, `verify_us=144,946`), then decrypted `ct_d2` with `sk.bin` -> **`0 / 4,096` mismatches**, `noise_budget_bits=51`.
4. **Standalone Public Verifiers (`verify-receipt`, ZERO `sk`):** Spark `PASS` (`104.23 ms`), MacBook `PASS` (`111.28 ms`).
5. **1-Bit Tampered Pi 5 Response Negative Control:** Rejected fail-closed BEFORE decryption on both `blind-client-verify` (`rc=61`) and `verify-receipt` (`rc=61`).

## 4. Verbatim Parity & Split-LAN Summary

```text
BLIND_CLIENT_GEN PASS req_bytes=1703936 sk_bytes=65536 sk_in_req=0 req_sha256=afa94e36061932eb3361e5d5254e2e65526dc529d41c861465668fc714c49da0
BLIND_WORKER_EVAL PASS resp_bytes=410432 sk_accessed=0 prove_us=1955956
blind_req_sha256=afa94e36061932eb3361e5d5254e2e65526dc529d41c861465668fc714c49da0
fhe_ct_sha256=4558d5ebd94e89b57ea1ea02a94a40edea930a7c84ff4f8ba382c60a1dd12adb
stark_trace_merkle_root=87e9123def5a6abeba72f3a4fb1a7fb5324776b7ac8ec8a974846105e4378805
stark_proof_sha256=0372e6945d1e2d1aad448e0aaf37905315e84403e36483c6f6130385dd54f0de
stark_pow_nonce=523
BLIND_CLIENT_VERIFY PASS stark_verified_before_decrypt=1 coeffs=4096 mismatches=0 noise_budget_bits=51 verify_us=144946
VERIFY_RECEIPT PASS stark_proof_bytes=279360 verify_us=104229
LAN_TAMPER_RC_CV=61 LAN_TAMPER_RC_VR=61
VERIFY_RECEIPT PASS stark_proof_bytes=279360 verify_us=111280
3_LOCAL_ISA_PARITY PASS: {'fhe_ct_sha256': '4558d5ebd94e89b57ea1ea02a94a40edea930a7c84ff4f8ba382c60a1dd12adb', 'stark_trace_merkle_root': 'b3c512eb7c07187b98d7f27fe9dc6843d3bc821a747c8113c400b15d859a2cae', 'stark_proof_sha256': 'bf4766373b19468f5d71c2a8342e93c8e414d17c1a760d6da5c01cc14c59491f', 'stark_pow_nonce': '245852', 'receipt_bytes': '279360'}
```
