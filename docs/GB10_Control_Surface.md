# GB10 (sm_121) — Control Surface: Block-Scale MMA, Scheduling, and Measured Ceilings

> Companion to [GB10_sm121_Kernel_Notes.md](GB10_sm121_Kernel_Notes.md). That
> document covers hardware facts and the basic kernel-construction rules. This
> one covers the **control surface** beyond those basics: block-scale MMA
> selector semantics, scheduling mechanisms, and instruction-level ceilings
> measured on our own DGX SPARK GB10 node.
>
> Evidence grades follow the [Verification Protocol](Verification_Protocol.md):
> **CONFIRMED** = measured on our node or stated in the NVIDIA PTX ISA;
> **LIKELY** = external report on the same silicon; **HYPOTHESIS** = untested.

---

## 1. Block-scale MMA selector semantics

Block-scale `mma.sync` forms (`.kind` / `.block_scale` / `.scale_vec_size`)
require an `sm_120a`-or-later target; `sm_121a` satisfies them. **CONFIRMED** (PTX ISA target notes).

### 1.1 Available families

| Class | Form | Shape | Scale |
|---|---|---|---|
| FP8 plain | `mma.sync.aligned.m16n8k32.row.col.f32.e4m3.e5m2.f32` | m16n8k32 | — |
| MXFP8 / F6 / F4 | `...kind::mxf8f6f4.block_scale.scale_vec::1X.f32.{e4m3\|e5m2\|e3m2\|e2m3\|e2m1}.{same}.f32.ue8m0` | m16n8k32 | UE8M0, per-32 (1X) |
| MXFP4 | `...kind::mxf4.block_scale{.scale_vec::2X}.f32.e2m1.e2m1.f32.ue8m0` | m16n8k64 | UE8M0, per-32 (2X) |
| **NVFP4 native** | `...kind::mxf4nvf4.block_scale.scale_vec::{2X\|4X}.f32.e2m1.e2m1.f32.{ue8m0\|ue4m3}` | m16n8k64 | 4X + UE4M3 = per-16 E4M3 (the true NVFP4 format); 2X + UE8M0 |
| **HW 2:4 sparse** | `mma.sp::ordered_metadata.sync.aligned.m16n8k128.row.col.kind::mxf4nvf4.block_scale...` (NVFP4) or `...m16n8k64...kind::mxf8f6f4...` (MX) | K = 2× dense | Same as dense |

The hardware applies the scale **inside** the MMA — no dequantization pass
through shared memory is needed. **CONFIRMED** (production instruction verified
on our node).

### 1.2 Selector semantics

`D = (A·scale_A)·(B·scale_B) + C`, where `scale_A` is `M×SFA_N` and
`scale_B` is `SFB_M×N` (1X → `M×1`, 2X → `M×2`, 4X → `M×4`).

Operand order: `d, a, b, c, scale-a-data (.b32), {byte-id-a (u16),
thread-id-a (u16)}, scale-b-data (.b32), {byte-id-b (u16), thread-id-b
(u16)}`.

- `thread-id-a`: selects a thread-pair inside a quad (`%laneid/4`):
  `0` = lanes `{0,1}`, `1` = lanes `{2,3}`.
- `thread-id-b`: selects a single lane inside a quad.
- `byte-id`: 1X → `[0..3]` free; 2X → `{0,2}`; **4X → fixed to `0`**
  (violating this is undefined behavior).

**CONFIRMED** (PTX ISA block-scale tables).

### 1.3 Caution: MXFP8/F6/F4 e2m1 variants are unverified

The `e2m1` variants of the `mxf8f6f4` family have **not** been numerically
verified on our node (self-check mismatch, sign anomalies in decode probes).
Do not use them until the operand layout is resolved. **HYPOTHESIS** that the
cause is a layout assumption — the instruction issue rate itself is normal.

### 1.4 HW 2:4 sparse

The sparse forms double the dense K width and take an extra metadata operand
(`e, f`) encoding zero positions inside each group of four (fixed 2:4 pattern).
They are a prefill-side hardware path; for decode (M=1) the gather-based
GEMV regime is the right tool instead. Compilation and throughput on
`sm_121a` are **HYPOTHESIS** — not yet measured.

---

## 2. Instruction-level ceilings (measured)

Instruction-level peaks, measured on our node under imposed power/thermal
limits: **GPU clock locked to 300–2000 MHz** (active measurement window
≈1989 MHz, near the cap) and **CPU capped at 90%**. Absolute TFLOPS values
are therefore clock-state dependent — the *ratios* below are the primary
signal. These are **hardware ceilings**, not engine performance figures.

| Instruction | Instruction peak | Kernel achieved | Headroom |
|---|---|---|---|
| FP8 QMMA (m16n8k32) | 190.4 TFLOPS | ~71 TFLOPS (effective, M=402) | ~2.7× |
| NVFP4 native `mxf4nvf4` 4X k64 ue4m3 | **377 TFLOPS** (check exact) | 58.39 TFLOPS (production kernel) | **~6.4×** |

**LIKELY**: the NVFP4 gap is kernel suboptimality, not block-scale
overhead. The instruction peaks themselves are measured under the clock
conditions above, but the kernel anchor's clock state was not recorded at
measurement time, so the 6.4× headroom ratio rests on the assumption of the
same lock policy under sustained load. The FP8/NVFP4 peak ratio of ~1.98×
(both measured in the same run) matches the theoretical 2×, supporting the
reading that block-scale overhead is not the cause. The implication is that
block-scaled MMA headroom is large; kernel design, not instruction
availability, is the binding constraint.

Clock limits used for these measurements: see
[tools/clock-limits/USAGE.md](../tools/clock-limits/USAGE.md)
(GPU lock command + CPU cap script).

---

## 3. Data movement beyond TMA and cp.async

The basics (TMA + mbarrier, `cp.async`) are covered in the companion
document. The remaining control surface:

| Mechanism | Status on sm_121 | Notes |
|---|---|---|
| L2 prefetch `prefetch.global.L2` (+ `.evict_*` hints, `::32B/64B/128B/256B`) | Available (sm_80+) | **LIKELY** Spark-specific benefit: decode is latency-bound on this part, unlike high-bandwidth cards where it regresses |
| L2 eviction priority `applypriority.global.level::evict_normal` | Available (sm_80+) | 128 B granularity; controls L2 residency policy for weight streaming |
| L2 persistence window (`cudaAccessPolicyWindow` + `cudaLimitPersistingL2CacheSize`) | API available | Candidate for pinning hot KV/weight sets; unused so far |

---

## 4. Execution / scheduling control surface

| Mechanism | Status on sm_121 | Notes |
|---|---|---|
| **PDL** (Programmatic Dependent Launch): `griddepcontrol.launch_dependents` / `.wait` + `cudaLaunchAttributeProgrammaticStreamSerialization` | Available (PTX 7.8+, sm_90+) | **Warning — LIKELY**: an FA kernel PDL race was observed on Spark in an external engine; per-kernel verification is mandatory before adopting. The launch-overhead gap it targets is on the order of 10% |
| Thread Block Cluster / DSM (`barrier.cluster.*`, `shared::cluster`, `mapa`) | Device support confirmed (`cluster_launch=1`) | Value is **LIKELY low**: single die, no Tensor Memory, so there is no 2-SM pairing benefit. Recorded for completeness |
| Cooperative launch (`cudaLaunchCooperativeKernel`) | Device support confirmed | Unused |
| Launch bits | Dynamic SMEM opt-in ≤ 99 KB · `--maxrregcount` (96 convention) · 24 blocks/SM cap | Basis for occupancy calculations |
| Stream overlap | Side-stream fork/join (capture-compatible) | Useful for overlapping projection work with recurrence |

---

## 5. Open questions

Recorded as **HYPOTHESIS** only — none of these block production paths:

1. `mma.sp::ordered_metadata` NVFP4 variant: compile/throughput on `sm_121a`.
2. PDL net effect on a per-layer kernel chain (with the Spark race checklist applied).
3. L2 prefetch on our own GEMV/GEMM weight streams (reproducing the external prior art).
4. Cluster/DSM practical value beyond the device-support fact.

---

## References

- NVIDIA PTX ISA (CUDA 13.x) — target notes for `.kind` / `.block_scale` /
  `.scale_vec_size`, block-scale tables, `griddepcontrol`, `prefetch.global.L2`.
- Companion document: [GB10_sm121_Kernel_Notes.md](GB10_sm121_Kernel_Notes.md)
  (hardware facts, warp-MMA reality, TMA/cp.async/L2-prefetch basics).

