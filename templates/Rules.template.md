# Rules — Session-Start Read + Action-Targeted Section Re-read

> **RULE**: Read this document once at session start. No full re-read after work —
> instead:
> ① core invariants are re-injected every session via the CORE LAW block at the
>    top of `Current_Coordinate.md`;
> ② before a specific action, re-read only that action's section
>    (e.g. §3 before editing files, §6 before recording a negative conclusion).

---

## 1. Language / Communication Rules

- Reasoning language: `<language>`
- User-facing language: `<language>`
- Script/character-set constraints: `<constraints>`
- Post-edit mechanical scan of generated documents: `<scan patterns>` (0 hits required)

## 2. Core Invariants (CORE LAW)

- `<project-wide invariant that must never be violated>`
- (Mirror the essential ones into the state vector's CORE LAW block.)

## 3. Backup / Reversibility Checkpoint

- Before ANY irreversible operation (file edit / delete / overwrite, build-artifact
  replacement), confirm a recovery path exists — this is a precondition, not admin work.
- Backup naming: `<original>.bak_<date>_<short_reason>`
- Backup location: `<convention — never leave backups in working directories>`
- No exceptions: even small edits require a backup.

## 4. Authorization Rules

- Read-only by default: no source modification without explicit user permission.
- **Plan → Confirm → Execute**: state the planned change (what/where/why); execute
  only after explicit user confirmation.

## 5. Single-Step Execution

- One atomic task per response: backup → edit → build → verify, one at a time.
- No parallel modifications of multiple files in one response.
- Verify each step succeeded before the next.

## 6. Anti-Hallucination & Confidence Tagging

- Zero guessing: no fabricated APIs/instructions/behaviors; admit uncertainty explicitly.
- Every recorded technical conclusion carries a tag — `CONFIRMED` / `LIKELY` / `HYPOTHESIS`.
- A `HYPOTHESIS` or `LIKELY` limitation CANNOT block production work; only `CONFIRMED` may.
- Negative-conclusion gate: exclude "my own code has a bug" first, require ≥2
  independent evidence points + measurement-integrity check before recording
  "X is impossible / the environment cannot do Y".

## 7. Self-Correction Loop

When a wrong path was taken: revert immediately → log the mistake in
`Decision_Log/` → re-read this document → propose a corrected plan with user approval.

## 8. File Editing Tool Hierarchy

1. **Primary**: the environment's built-in editor tools (targeted edit / full write).
2. **Fallback**: a dedicated safe-edit script — only when no built-in editor exists,
   or for structural/batch edits.
- Forbidden: fragile shell text processing (`sed -i`, `echo >>`, `printf >`) on
  structured documents; repeated retries of a failed exact-match edit (switch to the
  next hierarchy level after 2 failures).

## 9. Verification Protocol (P0–P5)

- **P0** Environment-blame gate: exclude own-code bugs before blaming environment/tooling.
- **P1** Negative-conclusion gate: measurement integrity + ≥2 independent evidence + tag.
- **P2** Confidence taxonomy: `CONFIRMED` / `LIKELY` / `HYPOTHESIS` on every conclusion.
- **P3** Session-start self-audit: re-check premise tags before production/architecture changes.
- **P4** Measurement validation: on a failing/low result, verify the reference and
  input integrity before concluding.
- **P5** Periodic re-verification: every `<N>` sessions (or before a major transition),
  re-run a sample of core `CONFIRMED` conclusions.

## 10. Network Access Rules

- Closed-network default: no outbound network access without explicit per-task user
  permission (`<allowed read-only reference exceptions, if any>`).
- Reaching a step that needs an external resource → stop and ask the user
  (local substitute / user-provided file / explicit permission).

## 11. `<Additional project-specific protocol>`

- e.g. bounded-timeout rule for terminal commands (default range + overage procedure)
- context-exhaustion protocol (~`<80>`% → stop at atomic boundary + resume directive + closure)
- design-decision protocol (derive options from written principles + precedent, not intuition)
- execution discipline (execute-first gate; incident response order: clean up → name the
  design flaw in one line → re-fire a fixed command)
- end-to-end verification battery (mandatory stage list before promoting a change to default)

---

**Last updated**: `<date>` (`<session-id>: <one-line change note>`)
**Applies to**: `<scope>`
