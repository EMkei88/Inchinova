# Documentation Index

All documents in this repository, in reading order. English is the primary
language for new documents; Korean companions are linked from the English
originals where they exist.

## Start here

| Document | What it covers |
|---|---|
| [../README.md](../README.md) | Project overview, rules, and repository layout (EN + KO) |
| [AI_Core_Workflow.md](AI_Core_Workflow.md) | Session start / restore / save system, with diagrams |

## Verification

| Document | What it covers |
|---|---|
| [Verification_Protocol.md](Verification_Protocol.md) | P0–P5 self-verification gates: environment-blame, negative conclusions, confidence taxonomy, measurement validation, periodic re-verification |
| [Selected_Lessons.md](Selected_Lessons.md) | Curated digest of 24 lessons: hardware facts, verification failures, performance and memory, integration pitfalls (EN) |

## Hardware (GB10 / sm_121)

| Document | What it covers |
|---|---|
| [GB10_sm121_Kernel_Notes.md](GB10_sm121_Kernel_Notes.md) | Hardware facts and kernel-construction rules (EN). `sm_121a` instruction availability (warp-level `mma.sync` only; `wgmma` and Tensor Memory are unavailable), the 48 KB / 99 KB shared-memory rules, and TMA / `cp.async` / L2-prefetch control mechanisms — verified on our own node |
| [GB10_sm121_Kernel_Notes.ko.md](GB10_sm121_Kernel_Notes.ko.md) | Same, Korean version |
| [GB10_Control_Surface.md](GB10_Control_Surface.md) | The control surface beyond those basics (EN): block-scale MMA selector semantics (1X/2X/4X, byte-id/thread-id), scheduling mechanisms (PDL, thread-block clusters), and instruction-level ceilings measured under stated clock caps |

## Tools

| Document | What it covers |
|---|---|
| [../tools/clock-limits/USAGE.md](../tools/clock-limits/USAGE.md) | GPU/CPU clock caps for thermal stability (GPU lock command + CPU cap script) |

## Templates

The `templates/` folder holds the standardized, intentionally empty
document formats (session start script, state vector, rules, session log,
session archive, lessons). See the root README for the full list.
