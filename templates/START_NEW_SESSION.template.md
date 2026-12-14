# ⚡ START_NEW_SESSION — Awakening Sequence

**WARNING**: This is an EXECUTION SCRIPT, not a guide.

### TRIGGER (mandatory — every new session)

> This sequence MUST be executed at the start of EVERY new AI session related to
> this project, regardless of how the user phrases the request.
>
> 1. Read `Phase_State/Current_Coordinate.md` first (the only mandatory load).
> 2. Then proceed through Phase 0 → 0b → 1 in order.
> 3. Do NOT wait for explicit instruction to "continue from last session".
>
> If the user's immediate request is unrelated to this project, skip this
> sequence and answer directly.

---

## Phase 0: State Load (SINGLE FILE)

```
READ: <path>/AI_Core/Phase_State/Current_Coordinate.md
```

This file is a **compressed state vector**: core laws + user standing principles
+ last session (1 entry) + phase/status + environment + active hypotheses only +
build commands + next step.

- Budget: ≤ `<N>` KB / ≤ `<N>` lines. If over budget at closure, slim down first.
- History = `Session_Log.md` (one line per session) + `Session_Archive/`.
  **Never load history at session start** — on demand only.
- Core laws at the top of the state vector are re-injected every session;
  a full re-read of `Rules.md` is NOT required (re-read only the section that
  matches the action you are about to take).

---

## Phase 0b: Self-Audit (production-change / architecture-decision sessions ONLY)

1. Extract all **premises** from the state vector's "Next Step" section.
2. Check each premise's confidence tag:
   - `CONFIRMED` → proceed
   - `LIKELY` / `HYPOTHESIS` → flag: "verify this session" or "accept risk"
3. Audit the active open-hypotheses block; re-verify cheap ones if test assets exist.
4. Output: `Self-Audit PASS` or `Self-Audit FLAG: <item> needs re-verification`

---

## Phase 1: Surgical Declaration

After loading the state vector, issue:

> **Session Restored**: `<phase> — <immediate goal>`
> **Next Step**: `<first atomic action>`
> *"Ready. One atomic operation at a time."*

---

## Session Closure (minimal)

When the user requests session end, or context reaches ~`<80>`%:

1. Update `Current_Coordinate.md` — next step + this session's result.
   Slim down if over budget before closing.
2. Append **ONE line** to `Phase_State/Session_Log.md` (mandatory, silent skip
   forbidden) + create `Phase_State/Session_Archive/<date>_<session-id>.md`.
3. Lesson judgment (unconditional — every session):
   - ≥1 lesson-worthy event → append to the next chunk file in `Decision_Log/`
     using the next available `#NNN`.
   - 0 matches → write `Lesson judgment: NO (<1-line reason>)` inside the
     archive file. Both branches produce a record; no branch is silent.
4. Reversibility audit: did every irreversible operation this session (edit /
   delete / overwrite) have a recovery path? Fix gaps or record them.
5. Component registry update for new/changed components (or note "none").

---

## Context Rules

1. Do NOT load archive files at start — only the latest, on demand.
2. Load reference material only when the immediate next step needs it.
3. Backups: `<backup naming + location convention>`. Never leave stray backup
   files in working directories.
4. Session_Log row discipline: one dense line per session; detail belongs in
   the archive file, not the log.

---

**Surgical Note**: Context is a finite resource. Load only what is needed for
the immediate next step.
