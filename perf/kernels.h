#ifndef SMULLFORWARDING_KERNELS_H
#define SMULLFORWARDING_KERNELS_H

#include <stdint.h>

typedef void benchmark_kernel_fn(uint64_t iterations);

void bench_empty(uint64_t iterations);

void bench_smull_h_tp(uint64_t iterations);
void bench_smull_s_tp(uint64_t iterations);
void bench_smlal_h_tp(uint64_t iterations);
void bench_smlal_s_tp(uint64_t iterations);
void bench_shl_h_tp(uint64_t iterations);
void bench_shl_s_tp(uint64_t iterations);
void bench_smull_smlal_h_mix_tp(uint64_t iterations);
void bench_smull_smlal_s_mix_tp(uint64_t iterations);
void bench_smull_shl_h_mix_tp(uint64_t iterations);
void bench_smull_shl_s_mix_tp(uint64_t iterations);
void bench_smlal_shl_h_mix_tp(uint64_t iterations);
void bench_smlal_shl_s_mix_tp(uint64_t iterations);

void bench_smull_h_muldep(uint64_t iterations);
void bench_smull_s_muldep(uint64_t iterations);
void bench_smlal_h_muldep(uint64_t iterations);
void bench_smlal_s_muldep(uint64_t iterations);
void bench_smlal_h_accdep(uint64_t iterations);
void bench_smlal_s_accdep(uint64_t iterations);
void bench_smull_smlal_h_alt(uint64_t iterations);
void bench_smull_smlal_s_alt(uint64_t iterations);

#endif
