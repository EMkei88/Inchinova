# GB10 (sm_121) — Hardware Facts and Kernel Construction Notes

[한국어 버전](GB10_sm121_Kernel_Notes.ko.md)

> This document records what we verified on our own DGX SPARK GB10 node
> and serves as a construction reference.

## 1. Hardware facts (structural only)

| Item | Value |
|---|---|
| Device / architecture | NVIDIA GB10, compute capability 12.1 (`sm_121`) |
| Build target | `-arch=sm_121a` (the `a` variant matters: see §2) |
| Streaming multiprocessors | 48 |
| L2 cache | 24 MB |
| Shared memory per SM | 100 KB total; **99 KB (101,376 B) maximum per block** (opt-in) |
| Shared memory, static declarations | **48 KB hard cap** — see §3.1 |
| Register file | 65,536 registers per SM |
| Max threads per block | 1,024 |
| Max threads per SM | 1,536 |
| Max blocks per SM | 24 |
| System memory | 127.5 GB unified pool — Grace CPU and Blackwell GPU share the same LPDDR5x (256-bit bus) over C2C |
| Managed memory | `cudaMallocManaged` allocates from the **same physical pool** as device memory (zero-copy), not from a separate device heap |

Two consequences shape everything below:

- **Decode is weight-streaming, prefill is compute/overhead.** The L2 is
  24 MB while a full weight set is far larger, so decode re-streams
  weights from main memory; prefill is dominated by compute and by
  launch/pipeline overhead instead.
- **Unified memory is one pool.** There is no separate "host" and
  "device" memory to copy between in the usual sense; residency
  decisions are about allocation class and cache behavior, not about
  moving data across a bus.

## 2. Tensor-core reality on sm_121a

The GB10 is a GeForce-class Blackwell part, not a datacenter part.
Several instructions that sm_90 / sm_100 kernels rely on do not exist
here, and the ones that do exist are warp-level, not warpgroup-level.

### 2.1 Available: warp-level `mma.sync`

| Dtype | Instruction shape | Notes |
|---|---|---|
| BF16 | `mma.sync` m16n8k16 | Standard warp MMA |
| FP8 (E4M3) | `mma.sync` m16n8k32 | Double the K width of BF16 per instruction |
| NVFP4 | `mma.sync` m16n8k64, `kind::mxf4nvf4`, block-scale | The hardware applies the block scale **inside** the MMA — no dequantization pass through shared memory is needed |

Block-scale forms require the `sm_120a`-or-later target notes
(`.kind` / `.block_scale` / `.scale_vec_size`); `sm_121a` satisfies
them.

### 2.2 Not available — do not plan around these

| Instruction | Why not |
|---|---|
| `wgmma.mma_async` | Our `sm_121a` builds reject it at the `ptxas` stage. The design unit on this target is the **warp**, not the warpgroup. |
| `tcgen05.mma` + Tensor Memory | Datacenter-only: `sm_100a` / `sm_101a`. GeForce-class Blackwell has no Tensor Memory. |
| Datacenter grouped-GEMM code paths | Several upstream grouped GEMM implementations assert on `sm_121` and refuse to build. Assume warp-MMA + TMA until a specific kernel is verified on this target. |

The practical recipe that follows from §2.1–§2.2 is the one used by
other sm_12x local-inference work as well: **warp-level MMA + TMA
bulk copies + a tile scheduler**, instead of warpgroup MMA or
Tensor-Memory pipelines.

## 3. Memory-system rules that bite

### 3.1 Shared memory: the 48 KB static wall

- A statically declared `__shared__` array is capped at **48 KB**,
  regardless of any `cudaFuncSetAttribute` call. Exceeding it fails
  at launch with an invalid-argument error.
- Above 48 KB, use **dynamic shared memory only**: declare
  `extern __shared__ char`, pass the size at launch, and call
  `cudaFuncSetAttribute(..., cudaFuncAttributeMaxDynamicSharedMemorySize, ...)`
  **before** launch.
- 96 KB and 99 KB both work with opt-in; **100 KB always fails**.
  99 KB is the absolute wall.
- Occupancy cost is structural: at 96–99 KB a block occupies the
  whole SMEM budget, so only **1 block/SM** fits. Larger shared
  memory trades latency hiding for pipeline depth — use it only
  when the compute density gain outweighs the occupancy loss.
  Reducing register counts does not restore occupancy once SMEM is
  the bottleneck.
- All shared-memory buffers used for TMA/MMA feed must be
  `alignas(128)`, and row sizes must be multiples of 128 bytes.

### 3.2 Global-memory alignment for TMA

- TMA descriptor base addresses must be **128-byte aligned**; strides
  should be multiples of 16 bytes (128 preferred).
- Descriptor rules verified by failure on this target:
  - For a 2-D tensor, `globalStrides` holds **rank − 1** entries
    (one array element), not one per dimension.
  - `elementStrides` must be non-null and ≤ 8.
  - For NVFP4 packed data, `boxDim[0]` must be **128**.
  - If `cuTensorMapEncodeTiled` returns anything other than success,
    stop — do not launch with a suspect descriptor.

### 3.3 The 128-byte swizzle is hardware work

With `CU_TENSOR_MAP_SWIZZLE_128B`, the TMA engine swizzles during the
write to shared memory. Do not add manual swizzle/offset functions on
top of it; use linear indexing and let the hardware map to banks.
Manual swizzling layered over hardware swizzling is a source of
silent corruption, not of extra performance.

## 4. Data movement: what we actually use

### 4.1 TMA + mbarrier (prefill, large M)

- Loads: `cp.async.bulk.tensor.2d` (TMA) with `mbarrier` completion.
- Pipeline: **ring-2** (two stages, issue-ahead by one) with
  per-stage parity tracking.
- Register `expect_tx` **before** issuing the TMA load. Registering
  it afterwards risks a lost-credit deadlock.
- Reference tile for the BF16 prefill path: BM=256, BN=128, BK=64,
  512 threads, 128-byte hardware swizzle, `ldmatrix` feed.
- The 128-byte swizzle imposes a K gate: the K dimension must be a
  multiple of 64 for this path. Shapes that fail the gate fall back
  to a single-stage variant or to `cp.async` (§4.2).
- FP8 prefill is a different canonical shape, not a parameter tweak:
  `cp.async` with 3 stages feeding `mma.sync` m16n8k32 (BM=128,
  BN=64, BK=32). The K-width advantage of the FP8 instruction
  changes the tile economics.

### 4.2 `cp.async` (mid M, and non-swizzle-gated shapes)

`cp.async` (16-byte vectored async copies) is the fallback for
shapes where TMA does not pay: smaller M bands and K dimensions
that fail the swizzle gate. It is a first-class path, not a
placeholder — dispatch selects between TMA and `cp.async` by shape,
not by dtype alone.

### 4.3 L2 prefetch for decode (`prefetch.global.L2`)

Decode GEMV is bandwidth-bound, and `prefetch.global.L2` is part of
the decode design — but only under three conditions, all of which
must hold:

1. The kernel is bandwidth-bound (not latency- or compute-bound).
2. Reads are scattered sector reads (not a single sequential stream).
3. The allocation is device-resident.

Applying the prefetch unconditionally, or combining it with
work-scheduling changes that alter read order, can make things
worse. Evaluate residency class and prefetch together, never
independently.

## 5. Cautions

- No claim is made about instructions or libraries not exercised on
  this node. Absence from §2.1 means "not verified here", not
  "proven impossible" — except where §2.2 records a build-time
  rejection.

---

*Inchinova is a long-horizon experiment in which small local LLMs
build and maintain this engine under closed-network, standard-
library-only rules. See the repository README and
`docs/AI_Core_Workflow.md` for the methodology.*
