#pragma once
#include <stdint.h>
#ifdef _WIN32
#define NR_CUDA_API __declspec(dllexport)
#else
#define NR_CUDA_API __attribute__((visibility("default")))
#endif
#ifdef __cplusplus
extern "C" {
#endif
/* ABI 2. Each job has an independent Godot RNG state (not a seed).
 * FACEIT: 934 input doubles, 384 output doubles; lengths report used trace.
 * DM: input rows padded to 516 doubles, output rows padded to 4416.
 * Inputs, states and outputs must not overlap. On any failure outputs and
 * states are unchanged. 0 = success, nonzero = discard batch / CPU fallback.
 * Calls are synchronous; use a dedicated coordinator, not the UI thread.
 */
NR_CUDA_API int nr_cuda_device_count(void);
/* Metadata-only compatibility query; device selection belongs to the worker. */
NR_CUDA_API int nr_cuda_device_compatible(int ordinal);
NR_CUDA_API int nr_cuda_select_device(int ordinal);
NR_CUDA_API int nr_cuda_abi_version(void);
/* out: resident device buffer bytes, successful batches, H2D bytes, D2H bytes. */
NR_CUDA_API int nr_cuda_memory_stats(uint64_t *out, int count);
/* Release only after callers have stopped. The owning CUDA device must be current. */
NR_CUDA_API int nr_cuda_release(void);
NR_CUDA_API int nr_cuda_faceit_batch(const double *inputs, const uint64_t *states,
    int jobs, double *traces, int *lengths, uint64_t *next_states);
NR_CUDA_API int nr_cuda_dm_batch(const double *inputs, const int *input_lengths,
    const uint64_t *states, int jobs, double *results, int *lengths, uint64_t *next_states);
#ifdef __cplusplus
}
#endif
