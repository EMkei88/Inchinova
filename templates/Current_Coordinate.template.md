# 📍 Current Coordinate — `<Project>` State Vector

> **Format contract**: This file is a compressed state vector, not a history archive.
> Budget: ≤ `<N>` KB / ≤ `<N>` lines — if over budget at session close, slim down first.
> Keep exactly ONE "Last Session" block (no prev-chains). History = `Session_Log.md`
> + `Session_Archive/`.

## ⛩️ CORE LAW (auto-injected every session)

> Compressed copy of the rules document's core invariants — placed here so it is
> re-read every session without loading the full rules file.

1. `<invariant 1>`
2. `<invariant 2>`
3. `<invariant 3>`

## 👤 User Standing Principles (highest priority)

1. `<standing principle from the user — verbatim intent, source session id>`

## Last Session

**`<session-id>` (`<date>`)** — `<one dense paragraph: what completed, gate
results with evidence ids, and the next work item>`

## ⚠️ MUST READ (every session start)

| Document | Purpose |
|----------|---------|
| `<path>` | `<why it must be read / what it owns>` |

## 1) Phase & Status

| Item | Value |
|------|-------|
| **Phase** | `<current phase / milestone + status>` |
| **Working Dir** | `<active directory>` |
| **Targets** | `<what is being built/verified>` |

## 2) Recent Sessions (exactly `<N>` rows × 1 line each)

| Session | Result (1 line — detail in `Session_Log.md`) |
|---------|----------------------------------------------|
| **`<Sxxx>`** | `<one-line result>` |

## 3) Environment

| Item | Value |
|------|-------|
| Interpreter / toolchain | `<path or version — the one to use, and what NOT to use>` |
| Build commands | see §4 |
| Verification infra | `<canonical test/verify entry points>` |
| Periodic re-verification last run | **`<session-id> (<date> — result)`** |

## 3b) Open Hypotheses / Negative Conclusions (active only)

> Resolved rows are removed at closure — leave only a lesson-number reference.

| Item | Tag | Source | Next verification |
|------|-----|--------|-------------------|
| `<hypothesis or negative conclusion>` | `CONFIRMED`/`LIKELY`/`HYPOTHESIS` | `<session / doc>` | `<what to run next>` |

## 4) Build Commands

```bash
# <canonical build command + timeout convention>
# <canonical test / verify commands>
# <known pitfalls of the toolchain, one line each>
```

## 5) Next Step (resume directive for the next session)

> **At session start**: brief report, then proceed in this order.
> `<completed work item summary from last session>`
> **First action** = `<atomic step>`: `<details — vehicle, gate, expected class>`
> **Open user decisions**: `<list>`
> **Gate vehicles**: `<test/verify entry points + anchors>`

## 🗄️ Archive Pointers (do NOT load at session start)

> `<cold reference topics>` : `<file>`
> Recovery: `<backup pointer for this file>`
