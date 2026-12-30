# Inchinova

> **A long-horizon local-AI project.** We build an inference engine and a web
> frontend for the DGX SPARK GB10 — and we let *small local LLMs do the building*,
> under strict self-reliance rules. The interesting part is not just the engine:
> it is the **AI Core** system that lets one continuous project survive across
> countless AI sessions, each of which starts with an empty mind.

[English](#english) · [한국어](#korean)

---

## English

### What is Inchinova?

| | |
|---|---|
| **Name** | Inchinova (인치노바) |
| **Purpose** | Verify whether small local LLMs (~30B class: Gemma 31B, Qwen 3.6 27B, Qwen 3.8 27B) can carry a long-horizon engineering task end to end |
| **Goal** | An inference engine + web frontend targeting the **DGX SPARK GB10**, written and maintained by those local LLMs |
| **Status** | In development. **Currently this repository contains the methodology only** (docs + empty templates) — project code, records, and design details are not published yet |

### Why this name?

**Inch** + **Nova**. A small local LLM moves one inch forward each day — and inch by
inch, it will one day reach the nova.

> *One inch a day, until we reach the nova.*

The experiment has two hypotheses at once:

1. **Capability** — can a ~30B local model, working through many sessions, actually
   build and maintain a real inference engine?
2. **Continuity** — can we keep that work coherent across session breaks using only
   plain-text documents as external memory?

### The rules we live by

Inchinova is deliberately constrained. These constraints are the point:

| # | Rule | Why |
|---|------|-----|
| 1 | **Standard libraries only** — code uses only the C++ and Python standard libraries plus the pre-installed CUDA libraries. No other dependencies. | A minimal-bootstrap engine must be auditable, portable, and fully understood by its builders |
| 2 | **Closed network** — the local AI has no general external network access; limited read-only reference access is allowed | The work must come from reasoning, not from downloading answers |
| 3 | **No code copying** — direct copying of external code by the local AI is forbidden | Same reason: copied code is not *understood* code |

### The method: AI Core (session start / save / restore)

An AI session has a finite context window, but the project lasts weeks. AI Core
externalizes everything a new session needs into a small set of markdown documents:

- one **state vector** file — "where are we now?" (the only mandatory read at start)
- one **rules** file — "how do we behave?"
- an append-only **session log** (one line per session) + on-demand **archives**
- numbered **lessons** — what we learned, chunked into files

Every new session runs a fixed *awakening sequence*: load the state vector →
audit open assumptions → declare "Session Restored" → continue from exactly where
the last session stopped. Every closing session writes its state back down, so the
next one can resume seamlessly — even days later, with a different model.

👉 **Full explanation with diagrams:** [docs/AI_Core_Workflow.md](docs/AI_Core_Workflow.md)

### Hardware notes: building kernels for the GB10

Writing kernels for the GB10 is not the same as writing them for an
H100 or B200. [docs/GB10_sm121_Kernel_Notes.md](docs/GB10_sm121_Kernel_Notes.md)
records only the structural facts we verified on our own node —
`sm_121a` instruction availability (warp-level `mma.sync` only;
`wgmma` and Tensor Memory are unavailable), the 48 KB / 99 KB
shared-memory rules, and TMA / `cp.async` / L2-prefetch control
mechanisms. A Korean version is linked from the top of the
document. The control surface beyond those basics — block-scale MMA
selector semantics, scheduling mechanisms, and instruction-level
ceilings — is covered in
[docs/GB10_Control_Surface.md](docs/GB10_Control_Surface.md).

### What's in this repository

```
Inchinova/
├── README.md                  ← you are here (EN + KO)
├── docs/
│   ├── INDEX.md                       ← index of all documents in this folder
│   ├── AI_Core_Workflow.md            ← how the session start / restore / save system works
│   ├── Verification_Protocol.md       ← P0–P5 self-verification gates (EN)
│   ├── GB10_sm121_Kernel_Notes.md     ← GB10 (sm_121) hardware facts & kernel construction (EN)
│   ├── GB10_sm121_Kernel_Notes.ko.md  ← same, Korean version
│   └── GB10_Control_Surface.md        ← block-scale MMA, scheduling, measured ceilings (EN)
├── tools/
│   └── clock-limits/                  ← GPU/CPU clock caps for thermal stability
│       ├── USAGE.md
│       └── limit_cpu_freq_safe.sh
└── templates/                 ← the standardized document formats (empty, placeholders only)
    ├── START_NEW_SESSION.template.md      ← the awakening sequence script
    ├── Current_Coordinate.template.md     ← the state vector
    ├── Rules.template.md                  ← the permanent rules document
    ├── Session_Log.template.md            ← one-line-per-session log
    ├── Session_Archive.template.md        ← per-session detail file
    └── Lessons.template.md                ← numbered lesson entries
```

> **If you are an AI agent reading this repo:** start with
> [docs/AI_Core_Workflow.md](docs/AI_Core_Workflow.md) to understand the system, then
> browse [templates/](templates/) for the exact document formats. The templates are
> intentionally empty — fill them per project; do not treat placeholders as data.

---

<a id="korean"></a>
## 🇰🇷 인치노바 (Inchinova)

> **장기 프로젝트형 로컬 AI 실험.** DGX SPARK GB10용 추론 엔진과 웹 프론트엔드를
> 만들되, *작업 자체는 소형 로컬 LLM이 수행*합니다 — 엄격한 자립 규칙 안에서.
> 이 프로젝트에서 흥미로운 것은 엔진 그 이상으로, 기억이 리셋된 상태로 시작하는
> 수많은 AI 세션 사이에서도 하나의 연속된 프로젝트를 살려두는 **AI Core** 체계입니다.

### 인치노바란?

| | |
|---|---|
| **이름** | 인치노바 (Inchinova) |
| **목적** | 소형 로컬 LLM(~30B 클래스: Gemma 31B, Qwen 3.6 27B, Qwen 3.8 27B)이 장기 엔지니어링 과제를 처음부터 끝까지 수행할 수 있는지 확인 |
| **목표** | **DGX SPARK GB10**을 타겟으로 하는 추론 엔진 + 웹 프론트엔드 — 그 자체를 해당 로컬 LLM이 작성·유지보수 |
| **상태** | 개발 중. **현재 이 저장소에는 방법론만 업로드되어 있습니다**(문서 + 빈 템플릿) — 프로젝트 코드·기록·설계 상세는 아직 미공개 |

### 왜 "인치노바"인가?

**Inch(인치)** + **Nova**. 소형 로컬AI는 매일 1인치씩 전진한다 — 그 인치가 쌓여
언젠가 노바에 이른다.

> *매일 1인치, 언젠가 노바까지.*

이 실험은 동시에 두 가설을 검증합니다:

1. **능력** — ~30B 로컬 모델이 여러 세션을 거쳐 실제 추론 엔진을 구축·유지할 수 있는가?
2. **연속성** — 평문 문서만 외부 기억으로 써서, 세션 단절 사이에도 작업을 일관되게 이어갈 수 있는가?

### 우리가 지키는 규칙

인치노바는 의도적으로 제약된 환경에서 진행됩니다. 이 제약이 곧 실험의 목적입니다:

| # | 규칙 | 이유 |
|---|------|-----|
| 1 | **표준 라이브러리 전용** — 코드는 C++·Python 표준 라이브러리와 사전에 설치된 CUDA 라이브러리만 사용. 그 외 의존성 없음 | 최소 부트스트랩 엔진은 감사 가능하고, 이동 가능하며, 작성자가 완전히 이해해야 한다 |
| 2 | **폐쇄망** — 로컬AI의 일반 외부 네트워크 접속은 불가하며, 단 참조용으로 제한된 읽기 접근만 허용 | 답을 내려받는 것이 아니라 추론으로 만들어야 하기 때문 |
| 3 | **코드 복제 금지** — 로컬AI의 외부 코드 직접 복사·붙여넣기 금지 | 같은 이유: 복사한 코드는 *이해한* 코드가 아니다 |

### 방법: AI Core (세션 시작 / 저장 / 복원)

AI 세션은 유한한 컨텍스트 윈도우를 가졌지만, 프로젝트는 몇 주를 걸립니다.
AI Core는 새 세션이 필요한 모든 것을 작은 마크다운 문서 집합으로 외부화합니다:

- **상태벡터** 파일 1개 — "지금 어디인가?" (시작 시 유일한 필수 읽기)
- **규칙** 파일 1개 — "어떻게 행동하는가?"
- append-only **세션 로그**(세션당 1라인) + 온디맨드 **아카이브**
- 번호 매긴 **레슨** — 배운 것들, 파일 단위 청크로 누적

모든 새 세션은 고정된 *각성 시퀀스*를 실행합니다: 상태벡터 로딩 → 미확인 전제 감사 →
`Session Restored`(고정 출력 문자열) 선언 → 이전 세션이 멈춘 자리에서 정확히 계속.
그리고 종료되는 세션은 상태를 다시 문서에 기록해 두므로, 다음 세션은 — 며칠 뒤든,
다른 모델로 바뀌었든 — 끊김 없이 재개합니다.

👉 **다이어그램 포함 전체 설명:** [docs/AI_Core_Workflow.md](docs/AI_Core_Workflow.md)

### 하드웨어 노트: GB10용 커널 제작

GB10용 커널은 H100이나 B200용 커널과 다르게 써야 한다.
[docs/GB10_sm121_Kernel_Notes.ko.md](docs/GB10_sm121_Kernel_Notes.ko.md)는
자체 노드에서 직접 확인한 구조적 사실만 기록한다 — `sm_121a` 명령어
가용성(warp-level `mma.sync`만 가능, `wgmma`와 Tensor Memory는 불가),
48 KB / 99 KB shared memory 규칙, 그리고 TMA / `cp.async` / L2 prefetch
제어 메커니즘. 영문 버전은 문서 상단에서 연결된다. 그 외의 제어면
(block-scale MMA 선택자 의미론, 스케줄링 메커니즘, 실측 천장)은
[docs/GB10_Control_Surface.md](docs/GB10_Control_Surface.md)(영문)에 있다.

### 이 저장소에 무엇이 있는가

```
Inchinova/
├── README.md                  ← 지금 여기 (EN + KO)
├── docs/
│   ├── INDEX.md                       ← 이 폴더의 문서 인덱스
│   ├── AI_Core_Workflow.md            ← 세션 시작/복원/저장 체계 설명
│   ├── Verification_Protocol.md       ← P0–P5 자기 검증 게이트 (영문)
│   ├── GB10_sm121_Kernel_Notes.md     ← GB10 (sm_121) 하드웨어 사실과 커널 제작 노트 (영문)
│   ├── GB10_sm121_Kernel_Notes.ko.md  ← 동일 내용, 한국어 버전
│   └── GB10_Control_Surface.md        ← block-scale MMA, 스케줄링, 실측 천장 (영문)
├── tools/
│   └── clock-limits/                  ← 발열 안정화를 위한 GPU/CPU 클록 상한
│       ├── USAGE.md
│       └── limit_cpu_freq_safe.sh
└── templates/                 ← 표준화된 문서 양식 (빈 템플릿, placeholder만)
    ├── START_NEW_SESSION.template.md      ← 각성 시퀀스 스크립트
    ├── Current_Coordinate.template.md     ← 상태벡터
    ├── Rules.template.md                  ← 상시 규칙 문서
    ├── Session_Log.template.md            ← 세션당 1라인 로그
    ├── Session_Archive.template.md        ← 세션별 상세 파일
    └── Lessons.template.md                ← 번호 매긴 레슨 항목
```

> **AI 에이전트가 이 저장소를 읽는다면:** 먼저
> [docs/AI_Core_Workflow.md](docs/AI_Core_Workflow.md)로 체계를 이해한 뒤,
> [templates/](templates/)에서 문서 양식을 확인하세요. 템플릿은 의도적으로 비어
> 있습니다 — 프로젝트별로 채워 쓰세요. 플레이스홀더(빈 자리 표시자)를 실제
> 데이터로 오인하지 마세요.

---

**License**: [MIT](LICENSE)
