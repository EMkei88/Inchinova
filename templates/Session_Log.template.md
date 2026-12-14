# Session Log (append-only — one dense line per session)

> Discipline: exactly ONE line per session. The line is dense but self-contained:
> what completed, key gate results (with evidence/run ids), and the next step.
> Full detail belongs in `Session_Archive/` — never here.
> This file is a work-record backup; it is NOT loaded at session start.

| Date | ID | One-line result (+ key artifacts / run ids) | Archive pointer |
|------|----|----------------------------------------------|-----------------|
| `<YYYY-MM-DD>` | `<Sxxx>` | `<status icon> <work item> COMPLETE/IN PROGRESS — <gate results, evidence ids> · next = <next work item>` | `Session_Archive/<date>_<suffix>.md` |
