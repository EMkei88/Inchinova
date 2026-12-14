# Inchinova

## English

**Name**: Inchinova (인치노바)

**Purpose**: Verify long-horizon task execution capability using small local LLMs
(Gemma 31B, Qwen 3.6 27B, Qwen 3.8 27B).

**Goal**: Development of an inference engine and a web frontend targeting the DGX SPARK GB10.

**Rules**:
- Code is written using only the C++ and Python standard libraries, plus the pre-installed CUDA libraries — nothing else.
- The local AI's external network access is restricted (limited read-only access for reference is allowed).
- Direct copying of external code by the local AI is forbidden.

**Method**: Long-running work survives session breaks by following a documented
session start / save / restore procedure — the "AI Core" system.
See [docs/AI_Core_Workflow.md](docs/AI_Core_Workflow.md) for the full explanation,
and [templates/](templates/) for the standardized document formats.

> **Note on repository contents**: This public repository contains only the
> methodology documentation and empty document *templates* (formats with
> placeholders). No actual project content, code, session records, or design
> details are published here.

---

## 한국어

**이름**: 인치노바 (Inchinova)

**목적**: 30B 정도의 소형 로컬AI(Gemma 31B, Qwen 3.6 27B, Qwen 3.8 27B)를 이용하여
장기 과제 수행 능력을 확인한다.

**목표**: DGX SPARK GB10을 타겟으로 하는 추론 엔진 및 웹 프론트엔드 개발.

**규칙**:
- 미리 설치되어 있는 CUDA 라이브러리 외에는 C++와 Python의 스탠다드 라이브러리만 사용하여 코드를 작성한다.
- 로컬AI의 외부 네트워크 접속은 제한된다(참조용 제한적 읽기 접근은 허용).
- 로컬AI의 직접적인 외부 코드 복제는 금지된다.

**방법**: 명문화된 세션 시작 / 저장 / 복원 절차(AI Core 체계)를 활용하여
장기 작업 중의 세션 간 단절을 극복하고 작업을 계속 이어나간다.
전체 설명은 [docs/AI_Core_Workflow.md](docs/AI_Core_Workflow.md),
표준화된 문서 양식은 [templates/](templates/) 참조.

> **저장소 내용 안내**: 이 공개 저장소는 방법론 문서와 빈 문서 *양식*(placeholder
> 포함 포맷)만 담고 있습니다. 실제 프로젝트 내용, 코드, 세션 기록, 설계 상세는
> 여기에는 공개되지 않습니다.
