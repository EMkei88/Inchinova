# Verification Protocol — Self-Verification for AI-Led Development

**Purpose**: Prevent unverified conclusions from propagating. One wrong conclusion poisons every subsequent session.

> **Core principle**: A negative conclusion ("X is impossible", "hardware does not support Y") requires *more* evidence than a positive one. The burden of proof is on the claim of limitation, not on the claim of capability.

This document is the public version of the verification system used inside the project. Internal session numbers and project-specific paths have been generalized; the procedure is unchanged.

---

## P0: Environment Blame Gate (highest priority)

### Trigger

Any conclusion that attributes a failure to:

- CUDA version / driver / toolkit
- Hardware (architecture, shared-memory limit, register file)
- "FUNDAMENTAL INCOMPATIBILITY" / "structurally impossible"
- "This environment cannot do X"
- Any form of external or environmental blame

### Mandatory procedure (before recording a conclusion)

| Step | Action | Purpose |
|------|--------|---------|
| 0.1 | **Minimal reproduction**: reduce to a single MMA / M=1 / smallest case | Separate "environment" from "my code" |
| 0.2 | **Spec verification**: cite a documented spec (PTX ISA, CUDA Programming Guide) for the claimed limitation. Memory or recollection is not sufficient. If no verified reference exists, state: *"I do not have the verified reference for this operation."* | Anti-hallucination |
| 0.3 | **Alternative-hypothesis test**: explicitly test "my code has a bug" — check indexing, scale mapping, layout assumption, fragment ordering, stride calculation, in this order | Prevents stride/indexing bugs from being misattributed |
| 0.4 | **Cross-path verification**: perform the same operation via a *different* path (GEMV vs MMA, CPU vs GPU, synthetic vs real). Both fail → environment is possible. Only one fails → code bug confirmed | A single-path failure proves nothing |
| 0.5 | **Decision**: (a) code bug found → fix, re-test, record as P1; (b) environment confirmed with a spec citation → tag `CONFIRMED` + state "no workaround" explicitly | — |

### Key rule

**You must exclude "my code has a bug" before you may blame the environment.** If exclusion is incomplete, the conclusion is `HYPOTHESIS` only.

### Worked example (P0 applied retroactively)

- An early session declared: "per-8-group MMA loading = FUNDAMENTAL INCOMPATIBILITY" (cos = -0.05).
- Step 0.3: checking the index expression exposed a stride bug (per-8-group stride used instead of per-lane).
- Step 0.4: the row-wise GEMV path passed (cos = 1.0) while only the MMA path failed → code bug.
- Conclusion: "FUNDAMENTAL INCOMPATIBILITY" was **invalid**. The correct conclusion was "per-lane fragment loading is required".

---

## P1: Negative Conclusion Gate

### Trigger

Recording any negative or limiting conclusion:

- "X does not work", "X is impossible", "FAIL confirmed"
- "Hardware limitation", "structural constraint"
- Any conclusion that **blocks a future path**

### Mandatory checklist (all must pass before definitive recording)

- [ ] **Measurement integrity**: the reference/oracle was verified correct via an *independent* path (not the same code that produced the failure)
- [ ] **Alternative hypotheses excluded**: code bugs, indexing errors, test-harness issues explicitly tested, or a justification given for "cannot test"
- [ ] **At least two independent evidence points**: a single experiment cannot establish a negative conclusion
- [ ] **Confidence tag assigned**: `CONFIRMED` / `LIKELY` / `HYPOTHESIS` (see P2)

### If the checklist fails

Record it as `HYPOTHESIS (unverified)` plus an explicit falsification condition: *"If X is verified, this conclusion may be overturned."*

---

## P2: Conclusion Confidence Taxonomy

| Tag | Meaning | Required evidence |
|-----|---------|-------------------|
| `CONFIRMED` | Reproducible, independently verified | At least two paths + real data |
| `LIKELY` | Single path, or synthetic only | One path, high reproducibility |
| `HYPOTHESIS` | Untested inference | Reasoning only, no experiment |

### Propagation rule

- `CONFIRMED` → may be used as a premise in later sessions without re-verification.
- `LIKELY` / `HYPOTHESIS` → when used as a premise, the state document must flag it with a warning marker and a "needs verification" note.
- **A `HYPOTHESIS` conclusion cannot block a production path.** Only `CONFIRMED` limitations may do so.

### Recording format (in all documents)

```
[CONCLUSION] <statement> — <TAG> (<evidence source>)
```

---

## P3: Self-Audit at Implementation Start

### Trigger

**All implementation starts** — production transitions, architecture decisions, and every other implementation start. Premises come from the state document's "Next Step" section (session start) or from the implementation plan (mid-session).

### Procedure (target: under 5 minutes)

1. Extract all **premises** from the "Next Step" section (or the implementation plan).
2. Check each premise's confidence tag:
   - `CONFIRMED` → proceed
   - `LIKELY` / `HYPOTHESIS` → flag, and decide: "verify this session" or "accept risk and proceed"
3. Audit the state document's open-hypotheses / negative-conclusions block (already loaded — archive search is not required). Re-run an existing test binary when available.
4. Output: `Self-Audit PASS` or `Self-Audit FLAG: [item] needs re-verification before proceeding`.

The result goes into the session's first log entry (one line).

---

## P4: Measurement Validation Protocol

### Trigger

A test produces cos < 0.99, max error above threshold, or an explicit "FAIL".

### Mandatory procedure (before recording any conclusion from the result)

1. **Reference integrity check**: is the reference/oracle itself correct?
   - Does it use the same scale-index formula as the kernel?
   - Does it read the same input bytes (layout assumption mismatch)?
   - Sanity: does the reference produce the known-correct answer on a trivial case (all-ones, unit scales)?
2. **Input consistency check**: do kernel and reference use identical inputs?
   - Scale byte positions match between kernel load and reference decode.
   - Data layout (row-major vs column-major, packed vs unpacked) is consistent.
3. **Minimal reproduction**: can the failure be reproduced in the smallest case?
4. **Alternative-hypothesis test**: "the measurement itself is wrong" — modify the reference formula and see if the metric improves.

### Decision tree

```
cos < 0.99?
├── Reference integrity FAIL  → fix the reference, re-run
├── Input consistency FAIL    → fix the input layout, re-run
├── Minimal repro FAILs too   → P1 gate (is it really a code/hardware issue?)
└── Minimal repro passes      → boundary/edge-case bug in the kernel
```

---

## P5: Periodic State Re-verification

### Trigger

Every 5 sessions, or immediately before a production transition. Tracked by a `P5 last run` field in the state document (updated at session close) so execution is auditable.

### Procedure

1. Extract the top 5 `CONFIRMED` conclusions that underpin the current architecture.
2. For each: does a verification test binary exist?
3. Re-run 2–3 of them (sample) → still passing?
4. If any fail: downgrade to `LIKELY`, apply the P1 gate, and record it in the lessons log.

---

## Session Closure: Blame Pattern Self-Check

At every session end, ask:

> "Did I attribute any failure to environment / hardware / tooling this session?"

- **YES** → was P0 steps 0.1–0.4 completed? If not → downgrade that conclusion to `HYPOTHESIS` and record it in the lessons log.
- **NO** → skip.

---

## Anti-patterns this protocol prevents

| Anti-pattern | Example | Gate |
|---|---|---|
| Environment blame without code exclusion | "this architecture does not support per-lane fragment loading" | P0 |
| Single failure → definitive conclusion | One cos = -0.05 run → "FUNDAMENTAL INCOMPATIBILITY" | P1 |
| Unverified premise propagating | Later sessions built on an invalid conclusion | P2 |
| Test-harness bug misattributed to the kernel | A reference formula bug → "the kernel needs a byte swap" | P4 |
| Stale `CONFIRMED` going unchallenged | A previously verified fact silently breaks after refactoring | P5 |
