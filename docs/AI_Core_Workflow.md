# AI Core — Session Start / Restore / Save Workflow

### Why this system exists

An AI coding session has a finite context window. A project that takes weeks of
cumulative work cannot fit in one session, and every new session starts with an
empty mind. The **AI Core** solves this by externalizing the project's state into
a small set of markdown documents:

- The **state** ("where are we now?") lives in one compressed file — the *state vector*.
- The **rules** ("how do we behave?") live in one permanent rules document.
- The **history** ("what happened before?") lives in an append-only one-line log
  plus per-session detail archives, loaded only on demand.
- The **lessons** ("what did we learn?") accumulate as numbered entries.

A new session never "remembers" anything — it *reads* the state vector, re-derives
its position, and continues from exactly where the previous session stopped.

### Document layout (generalized format)

```
Project/
├── AI_Core/
│   ├── START_NEW_SESSION.md      # awakening script (run at every session start)
│   ├── Rules.md                  # permanent rules & protocols
│   ├── Phase_State/
│   │   ├── Current_Coordinate.md # compressed state vector (≤ budget)
│   │   ├── Session_Log.md        # one line per session (append-only)
│   │   └── Session_Archive/      # per-session detail files
│   ├── Decision_Log/             # lessons (#NNN entries, chunked)
│   └── Design_Blueprint/         # component registry & design docs
```

| Document | Role | Loaded when |
|----------|------|-------------|
| `START_NEW_SESSION.md` | Execution script for session start | Every session start |
| `Rules.md` | Permanent rules (read once, re-read per action) | Session start + before specific actions |
| `Current_Coordinate.md` | Compressed state vector — the single "now" file | Every session start (the only mandatory load) |
| `Session_Log.md` | One dense line per session | On demand (history lookup) |
| `Session_Archive/` | Full detail of one session | On demand |
| `Decision_Log/` (Lessons) | Numbered lessons, chunked files | When touching the related component |
| `Design_Blueprint/` | Component registry / design SSoT | When modifying or creating components |

### Session lifecycle

```
        ┌─────────────────────────────────────────────────────────┐
        │                    NEW SESSION STARTS                   │
        └────────────────────────────┬────────────────────────────┘
                                     ▼
                        ┌────────────────────────┐
   PHASE 0   STATE LOAD │ Read Current_Coordinate│  (single file = state vector)
                        └───────────┬────────────┘
                                    ▼
                  ┌─────────────────────────────────────┐
   PHASE 0b SELF- │ Audit premises & open hypotheses    │
      AUDIT       │   CONFIRMED → proceed               │
                  │   LIKELY / HYPOTHESIS → verify this │
                  │   session, or explicitly accept risk│
                  └───────────┬─────────────────────────┘
                              ▼
                   ┌──────────────────────┐
   PHASE 1    STATE│ "Session Restored:   │
     DECLARATION   │  <phase> — <goal>"   │
                   │ "Next Step: <action>"│
                   └──────────┬───────────┘
                              ▼
        ┌──────────────────────────────────────────┐
        │           WORK LOOP (atomic steps)       │◄────────┐
        │  backup → edit → build → verify → log    │         │
        └──────────────┬───────────────────────────┘          │
                       ▼                                       │
              context ~80%? / user says stop?                  │
                 │yes                │no ─────────────────────►│
                 ▼
   CLOSURE  ┌──────────────────────────────────────────────┐
            │ 1. Update Current_Coordinate (next step)     │
            │ 2. Append ONE line to Session_Log            │
            │ 3. Write Session_Archive detail file         │
            │ 4. Lesson judgment (record or "NO + reason") │
            │ 5. Reversibility audit                       │
            └──────────────────────────────────────────────┘
                              ▼
              next session auto-resumes from Phase 0
```

### Key mechanisms

1. **Single-file state load.** At session start, exactly one file is mandatory:
   the state vector. It is size-budgeted (a few tens of KB) so it always fits in
   context. Everything else is loaded on demand.
2. **Core law re-injection.** The handful of project-wide invariants are copied
   into the top of the state vector, so they are re-read every session even if
   the full rules document is not.
3. **Confidence tagging.** Every recorded technical conclusion carries a tag —
   `CONFIRMED` / `LIKELY` / `HYPOTHESIS`. Only confirmed limitations may block
   work; hypotheses must be flagged for verification at session start (Phase 0b).
4. **One-line-per-session discipline.** The log stays tiny forever: one dense
   line per session in the log, full detail in the archive file. History is
   never loaded at start — only when a specific past topic is needed.
5. **Reversibility checkpoint.** Before any irreversible operation (edit /
   delete / overwrite), a recovery path (backup) must exist. Session closure
   includes an audit that every irreversible operation of the session had one.
6. **Context exhaustion protocol.** When the context window reaches ~80%, work
   stops at the next atomic boundary, a resume directive is written into the
   state vector, and closure runs — so the next session picks up seamlessly.

The document formats used by this system are provided as empty templates in
[../templates/](../templates/).
