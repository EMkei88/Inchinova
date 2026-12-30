# Selected Lessons — What Broke, and What We Changed

A curated digest of the project's numbered lessons log. The full log
contains over a thousand entries, many tied to internal file paths and
session bookkeeping; this digest keeps only the entries that generalize.
Each entry is rewritten in English, stripped of internal paths, session
numbers, and external references, and carries a confidence tag from the
[Verification Protocol](Verification_Protocol.md). Where a lesson was
later revised, the revised form is what appears here.

## Categories

| # | Category | Entries | What it covers |
|---|---|---|---|
| 1 | Hardware facts | 1–5 | TMA descriptors, MMA fragment mapping, 128-byte alignment, `sm_121a`, mbarrier phase tracking |
| 2 | Verification discipline | 6–13 | Environment-blame errors, reference/oracle bugs, self-consistent gates, stale-binary A/B contamination, microbench transfer, promotion without measured gain, recording negative results |
| 3 | Performance and memory | 14–21 | Unified-memory measurement rules, per-call allocation leaks, L2 prefetch conditions, dispatch gates, grouping window, `cp.async` staging, `expect_tx` ordering, graph capture threading |
| 4 | Interfaces and integration | 22–24 | `ctypes` `argtypes` coverage, shared-misconception gates, template-variable defaults |

---

## Hardware facts

### 1. TMA descriptors come from the driver API, not from hand-built bit patterns

**Context**: `cuTensorMapEncodeTiled` failed persistently even with
correct alignment and context binding.

**Fix / Rule**: Generate descriptors with the driver API, keep base
addresses 128-byte aligned, and touch memory before encoding. Hand-built
descriptor bit patterns and stack-level wrappers caused silent failures.

**Confidence**: CONFIRMED

### 2. MMA fragment arguments must be scalar

**Context**: Using CUDA vector types (`uint4`, `uint2`) as inline-asm
operands produced `ptxas` errors: "an asm operand must be scalar".

**Fix / Rule**: Pass individual `uint32_t` scalars and map them in a
fixed sequence (A:4, B:2, Acc:4) to form the vector expressions the
tensor core expects.

**Confidence**: CONFIRMED

### 3. Misaligned shared-memory buffers fault on 128-byte bulk transactions

**Context**: A kernel launched successfully, then crashed immediately
with `misaligned address`.

**Fix / Rule**: On this target, bulk loads move 128-byte transactions.
Every shared-memory buffer used by bulk copies must be `alignas(128)`.

**Confidence**: CONFIRMED

### 4. `sm_121` silently produces zeros — the `a` variant is mandatory

**Context**: Building with `-arch=sm_121` produced no driver errors, but
all outputs were zero.

**Fix / Rule**: Tensor-core SASS generation requires the `121a` variant.
Use `arch=compute_121a, code=sm_121a` everywhere. A silent zero output
is a build-target symptom, not a kernel bug.

**Confidence**: CONFIRMED

### 5. mbarrier hangs mean the descriptor was not authentic

**Context**: Consumers polled an mbarrier forever; the TMA engine never
arrived.

**Fix / Rule**: The TMA engine only signals an mbarrier for descriptors
produced by the driver API, with explicit phase tracking. Mimicking the
binary descriptor layout by hand is not equivalent.

**Confidence**: CONFIRMED

---

## Verification discipline

### 6. "Fundamental incompatibility" was a stride bug

**Context**: An early claim stated that a per-8-group MMA loading pattern
was fundamentally incompatible (cos = -0.05).

**Fix / Rule**: Checking the index expression first exposed a stride bug
(per-8-group stride instead of per-lane). A row-wise path passed with
cos = 1.0 while only the MMA path failed. Exclude "my code has a bug"
before blaming the hardware — see the P0 gate.

**Confidence**: CONFIRMED (original claim invalidated)

### 7. The reference was wrong, not the kernel

**Context**: A kernel failed against its reference, and the first
hypothesis was a kernel byte-swap bug.

**Fix / Rule**: The reference itself used a different scale-index formula
than the kernel. Always verify the oracle against an independent path
and a trivial case before trusting a failure — see the P4 gate.

**Confidence**: CONFIRMED

### 8. A self-consistent gate can pass a wrong block format

**Context**: A quantized-block gate passed, but the implementation and
its test reference shared the same wrong assumption (a 148-byte block
layout instead of the real 144-byte one, with the scale table at a
different offset).

**Fix / Rule**: Real files exposed the error immediately. A gate that
only compares the implementation against a reference sharing its
assumptions proves self-consistency, not correctness. Compare against
an independent authority (the format specification or an independent
implementation) before trusting a gate.

**Confidence**: CONFIRMED

### 9. The unpack bug hid behind a co-conspirator reference

**Context**: A small-M gate for a 6-bit quantized format reported
cos ≈ 0.5. Bisecting the kernel showed the fragment/swizzle path was
innocent. The unpacker reused bytes with a masked index
(`l & 15`) instead of the authoritative index, misreading half the
elements of each 32-element group. The gate reference used the same
wrong index, and additionally missed a scale offset on half the range.

**Fix / Rule**: After correcting both, all shapes passed
(cos 0.9993–0.99999, zero bad elements in 26,624 checked). Test
references must be independently authoritative — when implementation
and reference share a misconception, a passing gate hides the bug.

**Confidence**: CONFIRMED

### 10. Both A/B arms ran a stale binary

**Context**: An A/B experiment produced identical outputs for both arms
and was initially read as "no difference".

**Fix / Rule**: The probe loaded a stale shared library from a copied
directory (hard-coded path), so both arms ran the same old binary.
Record the provenance of every binary used in an A/B — an identical
result is evidence of contamination until proven otherwise.

**Confidence**: CONFIRMED

### 11. A microbench win does not transfer to production

**Context**: A swizzled layout with `ldmatrix` measured 92.5 TFLOPS
(1.26×) in a microbench, but the production kernel showed 0.86–1.08×.

**Fix / Rule**: The production kernel was dominated by a different
bottleneck (one block per SM plus a barrier). A microbench only counts
as evidence when it reproduces production conditions — occupancy,
barrier structure, and pipeline shape. Audit the probe conditions
before transferring a number.

**Confidence**: CONFIRMED

### 12. Promotion requires measured gain

**Context**: A wiring change for an INT8 verify path was completed, but
full A/B sweeps showed ±1% speed, identical memory, and identical
output tokens — the rows=1 GEMV path dominated, and a faster fallback
had removed the benefit.

**Fix / Rule**: Keep it opt-in. Promotion is a two-step process
(verify, then promote on user decision), and the first step requires a
measured gain. A completed implementation is not a promotion.

**Confidence**: CONFIRMED

### 13. Negative experiments must be recorded too

**Context**: Two prefill tile variants (wider tile, deeper ring) each
made a 27B FP8 prefill 1.5× slower.

**Fix / Rule**: Record negative results with the same discipline as
positive ones. An unrecorded negative result invites the next session
to repeat it.

**Confidence**: CONFIRMED

---

## Performance and memory

### 14. `cudaMemGetInfo` is invalid on unified memory — measure `MemAvailable`

**Context**: Device-memory queries on this unified-memory system do not
reflect the shared pool, and large allocations settle with a delay.

**Fix / Rule**: Use the OS `MemAvailable` as the primary signal, isolate
probes in a subprocess, and re-sample after a delay when measuring
deltas after large allocations.

**Confidence**: CONFIRMED

### 15. A per-call allocation leak costs ~1 GB per turn

**Context**: A proposer allocated ~15 MB per call and never freed it;
over a 16-turn run, available memory fell by about 1 GB per turn. A
transformation cache smaller than its working set collapsed throughput
from 24 to 3–4 tok/s by re-converting every step.

**Fix / Rule**: Give every allocation an explicit ownership class
(load-time / grow-once / ring cache / call-scoped) and replace
per-call allocations with reusable buffers. Size caches at or above
the working set. Report speed and memory together.

**Confidence**: CONFIRMED (16-turn flat memory verified)

### 16. L2 prefetch pays only under three conditions

**Context**: `prefetch.global.L2` gave +73% on a GEMV probe and
+14–22% on engine decode, but nothing in other regimes.

**Fix / Rule**: Apply it only when all three hold: the kernel is
bandwidth-bound, reads are distributed sector reads, and the buffer is
a device allocation. A single condition is not enough.

**Confidence**: CONFIRMED

### 17. Suspect the dispatch gate before the kernel

**Context**: Prefill ran at 439 tok/s with the fast TMA path at 80% of
time spent in a fallback. The TMA kernel itself supported any N
(ceil grid + clipping), but dispatch required `N % 128 == 0`, so
hidden sizes of 3136 fell back entirely.

**Fix / Rule**: Relaxing the gate to `M ≥ 256 && K % 64 == 0` (any N)
cut a 2,057-token prefill from 4,684 ms to 648 ms (7.2×). When a fast
kernel exists but is not taken, check the gate first.

**Confidence**: CONFIRMED

### 18. Grouping window: 48 SM

**Context**: A super-tile grouping scheme was a wash at large M
(M = 15,692: grouped 25 TFLOPS vs ungrouped 46 TFLOPS).

**Fix / Rule**: Grouping only helps while the super-tile fits inside
the concurrently resident window (48 SMs). Release the grouping
automatically when it exceeds the window.

**Confidence**: CONFIRMED

### 19. Single-stage beat double-buffering for `cp.async` — mechanism unproven

**Context**: Removing the prefetch stage improved a cp.async kernel;
double-buffering hurt.

**Fix / Rule**: Keep the single-stage form. The suspected mechanism
(prefetch writes competing with compute reads on shared-memory ports)
remains a hypothesis — the form is confirmed, the cause is not.

**Confidence**: LIKELY (form CONFIRMED, mechanism HYPOTHESIS)

### 20. Register `expect_tx` before issuing TMA

**Context**: A TMA pipeline deadlocked: the consumer waited forever
for credits that never arrived.

**Fix / Rule**: Register the expected transaction count before issuing
the bulk copy. The order is load-bearing, not cosmetic.

**Confidence**: CONFIRMED

### 21. Graph capture must run on the main thread

**Context**: A CUDA-graph warm-up job run from a background thread
segfaulted in a later kernel launch.

**Fix / Rule**: Streams created by a statically-linked CUDA runtime
instance on one thread are not visible to sibling instances' launches.
Drain graph warm-up jobs on the process main thread (render tick or
HTTP serve loop), never from a background thread.

**Confidence**: CONFIRMED

---

## Interfaces and integration

### 22. Missing trailing `argtypes` entries read uninitialized registers

**Context**: A C function gained two trailing parameters, but the
Python `ctypes` declaration stopped before them. The function read
uninitialized registers and entered a branch with a garbage pointer.

**Fix / Rule**: After any C signature change, audit every `ctypes`
caller for full `argtypes` coverage. Default arguments do not change
the ABI — callers must declare every parameter.

**Confidence**: CONFIRMED

### 23. Both implementations shared the same wrong layout

**Context**: A vision encoder's pixel-shuffle merge produced wrong
answers for every color, while the unit gate passed. The Python
reference and the C++ implementation both used the same wrong
(channel-major vs position-major) layout, so the gate proved only
agreement.

**Fix / Rule**: An independent implementation on the same weights
disagreed and exposed the error. When reference and implementation
are written by the same author in the same session, treat agreement
as weak evidence — cross-check against an independent source before
trusting a gate.

**Confidence**: CONFIRMED

### 24. An absent template variable defaults to thinking-on

**Context**: Chat templates with an `enable_thinking` variable rendered
thinking-on when the variable was absent, producing monologue output
in non-think profiles.

**Fix / Rule**: Always pass the variable explicitly (on or off) on
every path. Absence is not neutral — it is the template's default,
which may be the opposite of the profile's intent.

**Confidence**: CONFIRMED

---

## How to read this digest

Entries are rewritten from the internal log, which remains the
authoritative record. Confidence tags follow the
[Verification Protocol](Verification_Protocol.md). Where a lesson's
conclusion was later revised, only the revised form appears here.
