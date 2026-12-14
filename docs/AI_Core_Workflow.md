# AI Core — Session Start / Restore / Save Workflow

## English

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

---

## 한국어

### 왜 이런 체계인가

AI 코딩 세션은 유한한 컨텍스트 윈도우를 가진다. 몇 주에 걸친 누적 작업은 한 세션에
담기지 못하고, 모든 새 세션은 빈 머리로 시작한다. **AI Core**는 프로젝트의 상태를
작은 마크다운 문서 집합으로 외부화해서 이 문제를 해결한다:

- **상태**("지금 어디인가?") = 압축된 1개 파일 — *상태벡터(state vector)*
- **규칙**("어떻게 행동하는가?") = 상시 규칙 문서 1개
- **역사**("이전에 무슨 일이 있었나?") = 세션당 1라인 append-only 로그 + 세션별 상세 아카이브 (온디맨드 로드)
- **교훈**("무엇을 배웠나?") = 번호 매겨진 레슨 항목의 누적

새 세션은 아무것도 "기억"하지 않는다 — 상태벡터를 *읽어* 위치를 재파생하고,
이전 세션이 멈춘 자리에서 정확히 계속한다.

### 문서 레이아웃 (일반화 포맷)

```
Project/
├── AI_Core/
│   ├── START_NEW_SESSION.md      # awakening script (매 세션 시작 시 실행)
│   ├── Rules.md                  # 상시 규칙 & 프로토콜
│   ├── Phase_State/
│   │   ├── Current_Coordinate.md # 압축 상태벡터 (예산 이내)
│   │   ├── Session_Log.md        # 세션당 1라인 (append-only)
│   │   └── Session_Archive/      # 세션별 상세 파일
│   ├── Decision_Log/             # 레슨 (#NNN 항목, 청크 단위 파일)
│   └── Design_Blueprint/         # 컴포넌트 레지스트리 & 설계 문서
```

| 문서 | 역할 | 로드 시점 |
|------|------|-----------|
| `START_NEW_SESSION.md` | 세션 시작 실행 스크립트 | 매 세션 시작 |
| `Rules.md` | 상시 규칙 (1회 독서 + 행동별 대상 재독서) | 세션 시작 + 특정 행동 전 |
| `Current_Coordinate.md` | 압축 상태벡터 — 유일한 "지금" 파일 | 매 세션 시작 (유일한 필수 로드) |
| `Session_Log.md` | 세션당 1 dense line | 온디맨드 (역사 조회) |
| `Session_Archive/` | 한 세션의 전체 상세 | 온디맨드 |
| `Decision_Log/` (Lessons) | 번호 매긴 레슨, 청크 파일 | 관련 컴포넌트 작업 시 |
| `Design_Blueprint/` | 컴포넌트 레지스트리 / 설계 SSoT | 컴포넌트 수정·신규 구현 전 |

### 세션 라이프사이클

```
        ┌─────────────────────────────────────────────────────────┐
        │                  새 세션 시작 (NEW SESSION)              │
        └────────────────────────────┬────────────────────────────┘
                                     ▼
                        ┌────────────────────────┐
   PHASE 0  상태 로딩   │ Current_Coordinate 읽기│  (단일 파일 = 상태벡터)
                        └───────────┬────────────┘
                                    ▼
                  ┌─────────────────────────────────────┐
   PHASE 0b 자가- │ 전제 & 활성 가설 감사               │
      감사        │   CONFIRMED → 진행                  │
                  │   LIKELY / HYPOTHESIS → 이번 세션에 │
                  │   검증하거나 명시적으로 리스크 수용   │
                  └───────────┬─────────────────────────┘
                              ▼
                   ┌──────────────────────┐
   PHASE 1  선언   │ "Session Restored:   │
                   │  <페이즈> — <목표>"  │
                   │ "Next Step: <행동>"  │
                   └──────────┬───────────┘
                              ▼
        ┌──────────────────────────────────────────┐
        │          작업 루프 (원자 단계)            │◄────────┐
        │  백업 → 편집 → 빌드 → 검증 → 기록         │         │
        └──────────────┬───────────────────────────┘          │
                       ▼                                       │
              컨텍스트 ~80%? / 사용자가 종료 지시?               │
                 │예                  │아니오 ────────────────►│
                 ▼
   CLOSURE  ┌──────────────────────────────────────────────┐
            │ 1. Current_Coordinate 갱신 (다음 단계)        │
            │ 2. Session_Log에 1라인 append                │
            │ 3. Session_Archive 상세 파일 작성             │
            │ 4. 레슨 판단 (기록 또는 "NO + 사유")          │
            │ 5. 비가역성 감사                              │
            └──────────────────────────────────────────────┘
                              ▼
              다음 세션이 Phase 0에서 자동 재개
```

### 핵심 메커니즘

1. **단일 파일 상태 로딩**: 세션 시작 시 필수 로드는 정확히 1개 파일(상태벡터)이다.
   크기 예산(수십 KB)으로 컨텍스트에 항상 들어오도록 유지하고, 나머지는 온디맨드 로드.
2. **핵심 불변식 재주입(CORE LAW)**: 프로젝트 전체 불변식은 상태벡터 상단에 복사해 두어,
   규칙 문서 전체를 다시 읽지 않아도 매 세션 재독서된다.
3. **신뢰도 태깅**: 기록된 모든 기술 결론에 `CONFIRMED` / `LIKELY` / `HYPOTHESIS` 태그를
   붙인다. CONFIRMED 제한만 작업을 block할 수 있고, 가설은 Phase 0b에서 검증 대상이 된다.
4. **세션당 1라인 규율**: 로그는 영원히 작게 유지된다 — 로그에는 세션당 1 dense line,
   상세는 아카이브 파일이 소유. 시작 시 역사를 로드하지 않고 특정 과거 주제 필요 시에만 조회.
5. **비가역성 체크포인트**: 비가역 연산(편집/삭제/덮어쓰기) 직전 회복 수단(백업)이 존재해야
   하고, 세션 종료 감사에서 본 세션의 모든 비가역 연산에 회복 수단이 있었는지 회고한다.
6. **컨텍스트 고갈 프로토콜**: 컨텍스트가 ~80%에 도달하면 다음 원자 경계에서 작업을 멈추고,
   재개 지시서를 상태벡터에 기록한 뒤 closure를 실행 — 다음 세션이 끊김 없이 이어서 진행한다.

이 체계가 사용하는 문서 양식은 [../templates/](../templates/) 에 빈 템플릿으로 제공된다.
