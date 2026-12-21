# GB10 (sm_121) — 하드웨어 사실과 커널 제작 노트

[English version](GB10_sm121_Kernel_Notes.md)

> 이 문서는 DGX SPARK GB10 노드에서 직접 확인한 내용을 기록한 제작 참조 문서이다.

## 1. 하드웨어 사실 (구조적 사실만)

| 항목 | 값 |
|---|---|
| 디바이스 / 아키텍처 | NVIDIA GB10, compute capability 12.1 (`sm_121`) |
| 빌드 타깃 | `-arch=sm_121a` (`a` 변형이 중요하다: §2 참조) |
| Streaming Multiprocessor (SM) 수 | 48 |
| L2 cache | 24 MB |
| SM당 Shared Memory | 전체 100 KB; 블록당 최대 **99 KB (101,376 B)** (opt-in) |
| Shared Memory, 정적 선언 | **48 KB 하드 상한** — §3.1 참조 |
| Register file | SM당 65,536개 레지스터 |
| 블록당 최대 스레드 수 | 1,024 |
| SM당 최대 스레드 수 | 1,536 |
| SM당 최대 블록 수 | 24 |
| 시스템 메모리 | 127.5 GB unified 풀 — Grace CPU와 Blackwell GPU가 C2C로 동일한 LPDDR5x (256-bit 버스)를 공유 |
| Managed memory | `cudaMallocManaged`은 별도 device heap이 아니라 **동일한 물리 풀**에서 할당한다 (zero-copy) |

이 두 가지 특징이 뒤의 모든 내용을 결정한다.

- **Decode는 가중치를 읽어 오는 작업, prefill은 연산과 오버헤드의 싸움이다.**
  L2는 24 MB에 불과하지만 전체 가중치는 훨씬 크기 때문에, decode는
  매번 메인 메모리에서 가중치를 다시 읽어 와야 한다. 반면 prefill은
  연산 자체와 launch/pipeline 오버헤드가 성능을 좌우한다.
- **Unified memory는 하나의 풀이다.** 흔히 생각하는 것처럼 “host”와
  “device”가 따로 있어 그 사이를 복사하는 구조가 아니다. residency
  결정은 버스 간 이동 문제가 아니라, 어떤 방식으로 할당하고 cache를
  쓰느냐의 문제이다.

## 2. sm_121a에서 쓸 수 있는 Tensor Core 연산

GB10은 데이터센터용 GPU가 아니라 GeForce 계열 Blackwell이다.
sm_90 / sm_100 커널이 당연하게 쓰던 연산 상당수가 여기에 없고,
사용 가능한 연산도 warpgroup 단위가 아니라 warp 단위이다.

### 2.1 사용 가능한 연산: warp-level `mma.sync`

| Dtype | 명령어 형태 | 비고 |
|---|---|---|
| BF16 | `mma.sync` m16n8k16 | 표준 warp MMA |
| FP8 (E4M3) | `mma.sync` m16n8k32 | 명령어 하나당 BF16보다 K 폭이 두 배 |
| NVFP4 | `mma.sync` m16n8k64, `kind::mxf4nvf4`, block-scale | block scale을 하드웨어가 **MMA 내부에서** 적용한다. shared memory를 거치는 dequant 과정이 필요 없다 |

Block-scale 형태는 `sm_120a` 이상을 위한 타깃 노트
(`.kind` / `.block_scale` / `.scale_vec_size`)를 요구하는데,
`sm_121a`는 이를 충족한다.

### 2.2 없는 연산 — 전제로 삼지 말 것

| 명령어 | 이유 |
|---|---|
| `wgmma.mma_async` | `sm_121a` 빌드에서 `ptxas` 단계가 거부한다. 이 타깃의 기본 단위는 warpgroup이 아니라 **warp**이다. |
| `tcgen05.mma` + Tensor Memory | 데이터센터 전용이다: `sm_100a` / `sm_101a`. GeForce 계열 Blackwell에는 Tensor Memory가 없다. |
| 데이터센터용 grouped-GEMM 경로 | 여러 upstream grouped GEMM 구현이 `sm_121`에서 assertion을 일으켜 빌드가 거부된다. 특정 커널이 이 타깃에서 검증되기 전에는 warp-MMA + TMA를 전제로 삼아야 한다. |

§2.1–§2.2에서 도출되는 실무적인 조합은 다른 sm_12x 로컬 추론
작업에서도 쓰는 방식과 같다: warpgroup MMA나 Tensor-Memory
파이프라인 대신 **warp-level MMA + TMA bulk copy + tile scheduler**를
쓴다.

## 3. 메모리 시스템 규칙

### 3.1 Shared Memory: 48 KB 정적 선언의 벽

- 정적으로 선언한 `__shared__` 배열은 `cudaFuncSetAttribute`를
  호출하든 말든 **48 KB**가 상한이다. 넘기면 launch 시
  invalid-argument 오류로 실패한다.
- 48 KB를 넘기려면 **dynamic shared memory만** 써야 한다.
  `extern __shared__ char`로 선언하고, launch 시 크기를 넘기며,
  launch **전에** `cudaFuncSetAttribute(..., cudaFuncAttributeMaxDynamicSharedMemorySize, ...)`를
  호출한다.
- 96 KB와 99 KB는 opt-in으로 동작하고, **100 KB는 항상 실패한다**.
  99 KB가 절대적인 상한이다.
- Occupancy 비용은 구조적인 문제이다. 96–99 KB를 쓰면 블록 하나가
  SMEM 예산 전체를 차지하므로 **SM당 블록 1개**만 들어간다. Shared
  memory를 키우면 pipeline depth는 얻지만 latency hiding은 잃는다.
  연산 밀도 이득이 occupancy 손실을 이길 때만 써야 한다. 그리고
  SMEM이 병목이 되면 레지스터 수를 줄여도 occupancy는 회복되지 않는다.
- TMA/MMA feed에 쓰는 shared memory 버퍼는 모두 `alignas(128)`이어야
  하고, 행(row) 크기는 128바이트의 배수여야 한다.

### 3.2 TMA를 위한 Global Memory 정렬

- TMA descriptor의 베이스 주소는 **128바이트 정렬**이어야 하고,
  stride는 16바이트의 배수여야 한다 (128 권장).
- 이 타깃에서 실패를 통해 확인한 descriptor 규칙:
  - 2-D 텐서에서는 `globalStrides`에 **rank − 1**개 항목
    (배열 원소 하나)만 넣는다. 차원 수만큼 넣지 않는다.
  - `elementStrides`는 null이 아니어야 하며 8 이하이다.
  - NVFP4 packed 데이터에서는 `boxDim[0]`이 **128**이어야 한다.
  - `cuTensorMapEncodeTiled`가 성공 외의 결과를 반환하면 중단한다.
    의심스러운 descriptor로 launch하지 않는다.

### 3.3 128바이트 swizzle은 하드웨어의 몫이다

`CU_TENSOR_MAP_SWIZZLE_128B`를 켜면 TMA 엔진이 shared memory로
쓰는 순간 swizzle을 수행한다. 그 위에 수동 swizzle/offset 함수를
덧붙이지 말 것. linear indexing을 쓰고, bank 매핑은 하드웨어에
맡긴다. 하드웨어 swizzle 위에 수동 swizzling을 겹치면 성능이 좋아지지
않고, 조용히 잘못된 결과가 나오는 원인이 된다.

## 4. 데이터 이동 방식

### 4.1 TMA + mbarrier (prefill, M이 큰 경우)

- 적재: 완료 신호로 `mbarrier`를 받는 `cp.async.bulk.tensor.2d` (TMA).
- 파이프라인: **ring-2** (stage 2개, issue-ahead 1)이며, stage별
  parity를 추적한다.
- TMA load를 발행하기 **전에** `expect_tx`를 등록한다. 나중에
  등록하면 lost-credit deadlock 위험이 있다.
- BF16 prefill 경로의 참조 타일: BM=256, BN=128, BK=64,
  스레드 512개, 128바이트 하드웨어 swizzle, `ldmatrix` feed.
- 128바이트 swizzle은 K에 조건을 둔다: 이 경로에서는 K가
  64의 배수여야 한다. 조건에 맞지 않는 shape은 single-stage 변형이나
  `cp.async` (§4.2)로 폴백한다.
- FP8 prefill은 단순한 파라미터 조정이 아니라 별개의 정본 형태이다:
  `mma.sync` m16n8k32에 feeding하는 3 stage `cp.async`
  (BM=128, BN=64, BK=32). FP8 명령어의 K 폭 이점이 타일 설계의
  경제성을 바꾸기 때문이다.

### 4.2 `cp.async` (M이 중간 크기이거나 swizzle 조건에 맞지 않는 shape)

`cp.async` (16바이트 단위 vectored async copy)는 TMA가 이득이
없는 shape의 대안이다: M이 더 작은 경우, 또는 swizzle 조건에
맞지 않는 K. 이것은 임시방편이 아니라 본격적인 경로이며, dispatch는
dtype이 아니라 shape 기준으로 TMA와 `cp.async`를 고른다.

### 4.3 Decode를 위한 L2 prefetch (`prefetch.global.L2`)

Decode GEMV는 bandwidth-bound이며, `prefetch.global.L2`는 decode
설계의 일부이다. 다만 다음 세 조건이 **모두** 맞아야 한다.

1. 커널이 bandwidth-bound이다 (latency-bound나 compute-bound가 아니다).
2. 읽기가 분산된 sector read이다 (한 방향으로 읽는 순차 스트림이 아니다).
3. allocation이 device-resident이다.

Prefetch를 무조건 켜거나, 읽기 순서를 바꾸는 스케줄링 변경과
함께 쓰면 오히려 나빠질 수 있다. residency class와 prefetch는
따로 평가하지 말고 함께 봐야 한다.

## 5. 주의사항

- 이 노드에서 실행해 보지 않은 명령어나 라이브러리에는 주장을
  하지 않는다. §2.1에 없는 것은 “여기서는 검증되지 않음”을 뜻할 뿐,
  “불가능함이 증명됨”을 뜻하지 않는다. 단, §2.2에 빌드 시 거부
  (build-time rejection)가 기록된 경우는 예외이다.

---

*Inchinova는 소형 로컬 LLM이 폐쇄망과 표준 라이브러리 전용 규칙
아래에서 엔진을 만들고 유지하는 장기 실험이다. 방법론은 저장소
README와 `docs/AI_Core_Workflow.md`를 참조하라.*
