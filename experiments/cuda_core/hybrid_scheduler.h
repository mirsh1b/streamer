#pragma once
#include <stdint.h>
#include "cuda_core.h"
#ifdef __cplusplus
extern "C" {
#endif
/* Scheduler kind: 0 FACEIT, 1 NPC-only DM.
 * Mode 0 disabled, 1 shadow-only, 2 explicitly qualified experimental hybrid.
 * Caller owns all input and output buffers; no Godot object crosses threads.
 */
NR_CUDA_API int nr_hybrid_mode(void);
/* Set the actual Godot CPU dispatch ceiling, not the physical core count. */
NR_CUDA_API void nr_hybrid_configure_cpu_workers(int workers);
/* Cheap health gate; does not initialize CUDA or enqueue work. */
NR_CUDA_API int nr_hybrid_available(int kind);
/* Nonblocking observation of a real CPU result. Copies data before returning.
 * A dropped observation has no effect on authoritative simulation.
 */
NR_CUDA_API int nr_hybrid_observe(int kind,const double* input,int input_len,uint64_t state,
    const double* reference,int ref_len,uint64_t ref_state,uint64_t cpu_us);
/* Worker-only, bounded wait. Returns 1 on candidate, 0 to use exact CPU path.
 * Never modifies caller output on rejection, timeout or GPU failure.
 */
NR_CUDA_API int nr_hybrid_offer(int kind,const double* input,int input_len,uint64_t state,
    double* out,int capacity,int* length,uint64_t* next_state);
/* Explicit FACEIT waves can use 256 slots. DM stays at 64; its event
 * budget and renderer deadline are unchanged. */
#define NR_CUDA_FACEIT_WAVE_MAX 256
#define NR_CUDA_DM_WAVE_MAX 64
/* Wave ABI: FACEIT input stride 934/output 384;
 * DM input stride 516/output 4416. Each actual length is supplied separately.
 * offer_wave returns number accepted; zero length per slot means CPU fallback.
 * Observe only CPU-authored results, with no side effect on simulation.
 */
NR_CUDA_API int nr_hybrid_observe_wave(int kind,const double* inputs,const int* lengths,const uint64_t* states,
    const double* references,const int* ref_lengths,const uint64_t* ref_states,const uint64_t* cpu_us,int count);
NR_CUDA_API int nr_hybrid_offer_wave(int kind,const double* inputs,const int* lengths,const uint64_t* states,int count,
    double* outputs,int* out_lengths,uint64_t* next_states);
NR_CUDA_API void nr_hybrid_quarantine(int kind);
NR_CUDA_API void nr_hybrid_pressure(int busy);
/* Each mode: observed, matched, mismatch, dropped, offered, accepted, fallback,
 * GPU batches, GPU jobs, CPU mean us, GPU mean batch us, quarantined.
 * 24 entries total, then queue depth, renderer pressure, GPU residency bytes,
 * GPU successful batches, uploaded bytes, downloaded bytes (30 total).
 */
NR_CUDA_API int nr_hybrid_metrics(uint64_t* out,int capacity);
NR_CUDA_API void nr_hybrid_shutdown(void);
#ifdef __cplusplus
}
#endif
