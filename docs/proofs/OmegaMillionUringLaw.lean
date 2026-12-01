/-!
SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

# OmegaMillionUringLaw.lean — Formal Safety & Conservation Model for `omega-million` Rung 5

## Model-to-System Link
Every constant and transition modeled here is taken directly from the pure seeded OM-2
Rung 5 implementation in `omega-million` (commit `5fc8bab`+):
- `om/server_r5.om`:
  - `R5_MAX_CONNS = 1048576` (L11), `R5_RX_POOL = 2048` (L12), `R5_TX_POOL = 2048` (L14),
    `R5_TX_SZ = 8192` (L15), `R5_LTX_POOL = 32` (L16), `R5_LTX_SZ = 65536` (L17),
    `R5_PAR_POOL = 512` (L18), `R5_DEF_CAP = 65536` / `R5_DEF_MASK = 65535` (L20-21),
    `R5_HDR_PAD = 160` (L24)
  - Fast TX `gzpack` guard: `blen ≤ 6400` into `dcap = R5_TX_SZ - R5_HDR_PAD = 8032` (L929-943)
  - Large TX `gzpack` guard: `blen ≤ 52200` into `dcap = R5_LTX_SZ - R5_HDR_PAD = 65376` (L821-822)
  - Reap gate in `worker_loop`: `pending < 49152` before `ur_reap_to_sw` (max `4096` CQEs/reap) (L2074-2081)
- `om/pg_uring.om`:
  - `UR_ENTRIES = 16384` (L11), `CQ_RING_CAP = 65536` / `CQ_RING_MASK = 65535` (L20-21),
    `LANE_QCAP = 1024` / `LANE_QMASK = 1023` (L41-42), `WB_CAP = 256` / `WB_MASK = 255` (L43-44),
    `CB_POOL = 512` (L45)
  - `ur_pack_cli(tag, pidx, gen, slot)` bitfield packing `(60, 48, 20, 0)` (L173-177)
  - Group-commit write lanes (`1 ≤ k ≤ 64`), reply strictly on `ReadyForQuery` (`tx_st = 'I'`),
    and `25P02` aborted-batch `ROLLBACK` + single-item replay (`pgu_w_finish_batch`, L1787-1857)
- `omc-epoll/omc.om`:
  - `gzpack` Trap-3 output-capacity precondition: `dcap ≥ slen + (slen >>> 2) + 32` (ARM64 & x86-64)

## Scope Honesty
These theorems prove invariants of the formal finite/arithmetic model above. They do NOT
replace hardware testing; live runtime qualification is recorded separately in
`receipts/` (`SAME_HOST_SPARK_BENCH` and `LIVE_X86_64_CI_IO_URING`).
-/

namespace OmegaMillionUringLaw

/-! ### 1. Architecture Constants -/

def R5_MAX_CONNS : Nat := 1048576
def R5_RX_POOL   : Nat := 2048
def R5_TX_POOL   : Nat := 2048
def R5_TX_SZ     : Nat := 8192
def R5_LTX_POOL  : Nat := 32
def R5_LTX_SZ    : Nat := 65536
def R5_PAR_POOL  : Nat := 512
def R5_CB_POOL   : Nat := 512
def R5_HDR_PAD   : Nat := 160
def R5_DEF_CAP   : Nat := 65536

def UR_ENTRIES   : Nat := 16384
def CQ_RING_CAP  : Nat := 65536
def CQ_REAP_GATE : Nat := 49152
def CQ_MAX_REAP  : Nat := 4096
def LANE_QCAP    : Nat := 1024
def WB_CAP       : Nat := 256
def MAX_WBATCH   : Nat := 64

def FAST_GZ_MAX  : Nat := 6400
def LARGE_GZ_MAX : Nat := 52200

/-! ### 2. Reap-Gated Software CQE Ring Non-Overflow & Power-of-2 Mask Bounds -/

theorem cq_reap_no_overflow (pending : Nat) (h : pending < CQ_REAP_GATE) :
    pending + CQ_MAX_REAP ≤ CQ_RING_CAP := by
  simp only [CQ_REAP_GATE, CQ_MAX_REAP, CQ_RING_CAP] at *
  omega

theorem cq_reap_strict_headroom (pending : Nat) (h : pending < CQ_REAP_GATE) :
    pending + CQ_MAX_REAP + 12288 ≤ CQ_RING_CAP := by
  simp only [CQ_REAP_GATE, CQ_MAX_REAP, CQ_RING_CAP] at *
  omega

theorem mask_lt_pow2 (x k : Nat) : x % (2 ^ k) < 2 ^ k := by
  exact Nat.mod_lt x (Nat.two_pow_pos k)

theorem cq_ring_cap_pow2 : CQ_RING_CAP = 2 ^ 16 := by decide
theorem ur_entries_pow2  : UR_ENTRIES  = 2 ^ 14 := by decide
theorem lane_qcap_pow2   : LANE_QCAP   = 2 ^ 10 := by decide
theorem wb_cap_pow2      : WB_CAP      = 2 ^ 8  := by decide
theorem def_cap_pow2     : R5_DEF_CAP  = 2 ^ 16 := by decide

theorem ring_index_in_bounds (idx : Nat) :
    idx % CQ_RING_CAP < CQ_RING_CAP ∧
    idx % UR_ENTRIES  < UR_ENTRIES  ∧
    idx % LANE_QCAP   < LANE_QCAP   ∧
    idx % WB_CAP      < WB_CAP      ∧
    idx % R5_DEF_CAP  < R5_DEF_CAP := by
  refine ⟨?_, ?_, ?_, ?_, ?_⟩ <;>
    exact Nat.mod_lt idx (by decide)

/-! ### 3. 64-Bit `ur_pack_cli` Bitfield Injectivity & Stale-Generation Isolation -/

/-- Exact arithmetic model of `ur_pack_cli tag pidx gen slot` in `om/pg_uring.om:173-177`:
    `tag ∈ [0, 16)`, `pidx ∈ [0, 4096)`, `gen ∈ [0, 2^28)`, `slot ∈ [0, 2^20)`. -/
structure CliTag where
  tag  : Nat
  pidx : Nat
  gen  : Nat
  slot : Nat
  h_tag  : tag  < 16
  h_pidx : pidx < 4096
  h_gen  : gen  < 268435456
  h_slot : slot < 1048576

def packCli (c : CliTag) : Nat :=
  c.tag * (2 ^ 60) + c.pidx * (2 ^ 48) + c.gen * (2 ^ 20) + c.slot

theorem packCli_fits_u64 (c : CliTag) : packCli c < 2 ^ 64 := by
  unfold packCli
  have ht := c.h_tag
  have hp := c.h_pidx
  have hg := c.h_gen
  have hs := c.h_slot
  omega

theorem packCli_injective (a b : CliTag) (h : packCli a = packCli b) :
    a.tag = b.tag ∧ a.pidx = b.pidx ∧ a.gen = b.gen ∧ a.slot = b.slot := by
  unfold packCli at h
  have ha1 := a.h_tag; have ha2 := a.h_pidx; have ha3 := a.h_gen; have ha4 := a.h_slot
  have hb1 := b.h_tag; have hb2 := b.h_pidx; have hb3 := b.h_gen; have hb4 := b.h_slot
  omega

theorem stale_gen_cannot_alias (a b : CliTag) (_hslot : a.slot = b.slot) (hgen : a.gen ≠ b.gen) :
    packCli a ≠ packCli b := by
  intro heq
  have hinj := packCli_injective a b heq
  exact hgen hinj.2.2.1

/-! ### 4. `gzpack` Trap-3 Output-Bounds Guard & Fast/Large TX Pool Routing -/

/-- Exact worst-case `gzpack` output capacity required by `omc-epoll/omc.om`:
    `slen + (slen / 4) + 32`. -/
def gzpackNeed (slen : Nat) : Nat := slen + slen / 4 + 32

theorem fast_tx_gzpack_safe (slen : Nat) (h : slen ≤ FAST_GZ_MAX) :
    gzpackNeed slen + R5_HDR_PAD ≤ R5_TX_SZ := by
  unfold gzpackNeed FAST_GZ_MAX R5_HDR_PAD R5_TX_SZ at *
  omega

theorem large_tx_gzpack_safe (slen : Nat) (h : slen ≤ LARGE_GZ_MAX) :
    gzpackNeed slen + R5_HDR_PAD ≤ R5_LTX_SZ := by
  unfold gzpackNeed LARGE_GZ_MAX R5_HDR_PAD R5_LTX_SZ at *
  omega

theorem gzpack_routing_complete (slen : Nat) (h : slen ≤ LARGE_GZ_MAX) :
    (slen ≤ FAST_GZ_MAX ∧ gzpackNeed slen + R5_HDR_PAD ≤ R5_TX_SZ) ∨
    (FAST_GZ_MAX < slen ∧ gzpackNeed slen + R5_HDR_PAD ≤ R5_LTX_SZ) := by
  by_cases hfast : slen ≤ FAST_GZ_MAX
  · exact Or.inl ⟨hfast, fast_tx_gzpack_safe slen hfast⟩
  · exact Or.inr ⟨by omega, large_tx_gzpack_safe slen h⟩

/-! ### 5. Group-Commit Durability & `25P02` Rollback-Replay Conservation -/

inductive WriteBatchState where
  | idle
  | inBatch   (k : Nat)                -- k writes sent in BEGIN..COMMIT, awaiting ReadyForQuery
  | committed (k : Nat) (emitted : Nat) -- ReadyForQuery('I') received; replies emitted
  | aborted   (k : Nat)                -- ReadyForQuery('E') / 25P02 received; ROLLBACK sent
  | replaying (k : Nat) (done : Nat)   -- single-item replay after ROLLBACK
  deriving DecidableEq, Repr

/-- Durability invariant: zero replies emitted before ReadyForQuery('I') or per-item replay,
    and total replies emitted never exceeds batch size `k`. -/
def batchInvariant : WriteBatchState → Prop
  | .idle            => True
  | .inBatch k       => 1 ≤ k ∧ k ≤ MAX_WBATCH
  | .committed k e   => 1 ≤ k ∧ k ≤ MAX_WBATCH ∧ e = k
  | .aborted k       => 1 ≤ k ∧ k ≤ MAX_WBATCH
  | .replaying k d   => 1 ≤ k ∧ k ≤ MAX_WBATCH ∧ d ≤ k

def emittedCount : WriteBatchState → Nat
  | .idle            => 0
  | .inBatch _       => 0
  | .committed _ e   => e
  | .aborted _       => 0
  | .replaying _ d   => d

def onReadyForQuery (st : WriteBatchState) (txOk : Bool) : WriteBatchState :=
  match st with
  | .inBatch k => if txOk then .committed k k else .aborted k
  | .aborted k => .replaying k 0
  | .replaying k d => if d < k then .replaying k (d + 1) else .idle
  | other => other

theorem no_reply_before_rfq (k : Nat) : emittedCount (.inBatch k) = 0 := rfl

theorem commit_emits_exact (k : Nat) (hk : 1 ≤ k ∧ k ≤ MAX_WBATCH) :
    let st' := onReadyForQuery (.inBatch k) true
    batchInvariant st' ∧ emittedCount st' = k := by
  simp [onReadyForQuery, batchInvariant, emittedCount, hk]

theorem abort_emits_zero_before_replay (k : Nat) (hk : 1 ≤ k ∧ k ≤ MAX_WBATCH) :
    let st' := onReadyForQuery (.inBatch k) false
    batchInvariant st' ∧ emittedCount st' = 0 := by
  simp [onReadyForQuery, batchInvariant, emittedCount, hk]

theorem replay_step_preserves_invariant (k d : Nat)
    (hinv : batchInvariant (.replaying k d)) :
    batchInvariant (onReadyForQuery (.replaying k d) true) := by
  by_cases hlt : d < k
  · simp [onReadyForQuery, hlt, batchInvariant, hinv.1, hinv.2.1]
    omega
  · simp [onReadyForQuery, hlt, batchInvariant]

def replayN (n : Nat) (st : WriteBatchState) : WriteBatchState :=
  match n with
  | 0 => st
  | m + 1 => replayN m (onReadyForQuery st true)

theorem replay_exact_completion (k : Nat) (_hk : 1 ≤ k ∧ k ≤ MAX_WBATCH) :
    ∀ n d, d + n = k →
      replayN n (.replaying k d) = .replaying k k := by
  intro n
  induction n with
  | zero =>
    intro d hd
    have hdk : d = k := by omega
    simp [replayN, hdk]
  | succ m ih =>
    intro d hd
    have hlt : d < k := by omega
    simp only [replayN, onReadyForQuery, hlt, ↓reduceIte]
    exact ih (d + 1) (by omega)

theorem aborted_batch_replies_all_k_exactly_once (k : Nat) (hk : 1 ≤ k ∧ k ≤ MAX_WBATCH) :
    let st1 := onReadyForQuery (.inBatch k) false
    let st2 := onReadyForQuery st1 true
    let st3 := replayN k st2
    emittedCount st1 = 0 ∧ emittedCount st2 = 0 ∧ emittedCount st3 = k := by
  have hrep := replay_exact_completion k hk k 0 (by omega)
  simp [onReadyForQuery, emittedCount, hrep]

/-! ### 6. LIFO Buffer Pool Conservation & Bounded Memory Footprint -/

structure LifoPool where
  cap     : Nat
  freeTop : Nat
  inUse   : Nat
  deriving DecidableEq

def poolValid (p : LifoPool) : Prop :=
  p.freeTop + p.inUse = p.cap

def poolInit (cap : Nat) : LifoPool :=
  { cap := cap, freeTop := cap, inUse := 0 }

def poolAlloc (p : LifoPool) : LifoPool :=
  if p.freeTop > 0 then
    { cap := p.cap, freeTop := p.freeTop - 1, inUse := p.inUse + 1 }
  else p

def poolFree (p : LifoPool) : LifoPool :=
  if p.inUse > 0 then
    { cap := p.cap, freeTop := p.freeTop + 1, inUse := p.inUse - 1 }
  else p

theorem poolInit_valid (cap : Nat) : poolValid (poolInit cap) := by
  simp [poolValid, poolInit]

theorem poolAlloc_preserves (p : LifoPool) (h : poolValid p) :
    poolValid (poolAlloc p) ∧ (poolAlloc p).inUse ≤ p.cap := by
  unfold poolValid poolAlloc at *
  by_cases hpos : p.freeTop > 0
  · simp only [hpos, ↓reduceIte]
    omega
  · simp only [hpos, ↓reduceIte]
    omega

theorem poolFree_preserves (p : LifoPool) (h : poolValid p) :
    poolValid (poolFree p) ∧ (poolFree p).freeTop ≤ p.cap := by
  unfold poolValid poolFree at *
  by_cases hpos : p.inUse > 0
  · simp only [hpos, ↓reduceIte]
    omega
  · simp only [hpos, ↓reduceIte]
    omega

/-- Fixed per-connection array footprint in `om/server_r5.om:40-46`:
    `cfd(4) + cst(1) + cflg(1) + cbuf(2) + cgen(4) + clast(4) + cfree(4) = 20 B/slot`. -/
def connBytesPerSlot : Nat := 4 + 1 + 1 + 2 + 4 + 4 + 4

theorem conn_bytes_per_slot_eq_20 : connBytesPerSlot = 20 := by decide

/-- Total virtual BSS of per-connection tables for 1,048,576 sockets = 20 MiB. -/
theorem max_conns_table_bytes : R5_MAX_CONNS * connBytesPerSlot = 20971520 := by decide

/-! ### 7. Broken-Model Negative Controls (`neg_ctrl_*`, proving non-vacuity) -/

/-- Negative control 1: raising the CQE reap gate from `49152` to `62000` allows
    reaping `4096` CQEs to overflow `CQ_RING_CAP = 65536`. -/
theorem neg_ctrl_unmasked_reap_overflow :
    ¬ (∀ pending : Nat, pending < 62000 → pending + CQ_MAX_REAP ≤ CQ_RING_CAP) := by
  intro h
  have hbad := h 61999 (by omega)
  simp only [CQ_MAX_REAP, CQ_RING_CAP] at hbad
  omega

/-- Negative control 2: omitting the 28-bit `gen` field from `ur_pack_cli` causes two
    distinct connection generations on the same socket slot to alias to the same `udata`. -/
def brokenPackNoGen (c : CliTag) : Nat :=
  c.tag * (2 ^ 60) + c.pidx * (2 ^ 48) + c.slot

theorem neg_ctrl_stale_gen_aliasing :
    ∃ a b : CliTag, a.slot = b.slot ∧ a.gen ≠ b.gen ∧ brokenPackNoGen a = brokenPackNoGen b := by
  refine ⟨⟨3, 0, 1, 42, by decide, by decide, by decide, by decide⟩,
          ⟨3, 0, 2, 42, by decide, by decide, by decide, by decide⟩,
          rfl, by decide, rfl⟩

/-- Negative control 3: a broken write lane that emits replies eagerly on `inBatch`
    (before `ReadyForQuery`) violates the zero-premature-reply durability invariant. -/
def brokenEagerEmit : WriteBatchState → Nat
  | .inBatch k => k
  | st => emittedCount st

theorem neg_ctrl_premature_write_reply :
    ¬ (∀ k : Nat, 1 ≤ k → brokenEagerEmit (.inBatch k) = 0) := by
  intro h
  have hbad := h 1 (by omega)
  simp [brokenEagerEmit] at hbad

/-- Negative control 4: routing an unguarded `6401`-byte payload into `R5_TX_SZ = 8192`
    violates the `gzpack` Trap-3 output-capacity bound (`6401 + 1600 + 32 + 160 = 8193 > 8192`). -/
theorem neg_ctrl_fast_tx_overflow :
    ¬ (gzpackNeed 6401 + R5_HDR_PAD ≤ R5_TX_SZ) := by
  unfold gzpackNeed R5_HDR_PAD R5_TX_SZ
  omega

/-- Negative control 5: routing an unguarded `52300`-byte payload into `R5_LTX_SZ = 65536`
    violates the `gzpack` Trap-3 large-pool output-capacity bound (`52300 + 13075 + 32 + 160 = 65567 > 65536`). -/
theorem neg_ctrl_large_tx_overflow :
    ¬ (gzpackNeed 52300 + R5_HDR_PAD ≤ R5_LTX_SZ) := by
  unfold gzpackNeed R5_HDR_PAD R5_LTX_SZ
  omega

/-! ### 8. Kernel Axiom Audit -/
#print axioms cq_reap_no_overflow
#print axioms ring_index_in_bounds
#print axioms packCli_fits_u64
#print axioms packCli_injective
#print axioms stale_gen_cannot_alias
#print axioms fast_tx_gzpack_safe
#print axioms large_tx_gzpack_safe
#print axioms gzpack_routing_complete
#print axioms commit_emits_exact
#print axioms aborted_batch_replies_all_k_exactly_once
#print axioms poolAlloc_preserves
#print axioms poolFree_preserves
#print axioms neg_ctrl_unmasked_reap_overflow
#print axioms neg_ctrl_stale_gen_aliasing
#print axioms neg_ctrl_premature_write_reply
#print axioms neg_ctrl_fast_tx_overflow
#print axioms neg_ctrl_large_tx_overflow

end OmegaMillionUringLaw
