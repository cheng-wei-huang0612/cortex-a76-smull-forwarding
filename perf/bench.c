#define _POSIX_C_SOURCE 200809L

#include <errno.h>
#include <inttypes.h>
#include <stdbool.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#include "hal.h"
#include "kernels.h"

#define MAX_REPEATS 101U

struct benchmark_def
{
  const char *name;
  const char *mode;
  benchmark_kernel_fn *kernel;
  unsigned target_instructions_per_iteration;
  const char *notes;
};

static const struct benchmark_def benchmarks[] = {
    {"empty", "loop-control", bench_empty, 0U, "subs+b.ne only"},
    {"smull_h_tp", "throughput", bench_smull_h_tp, 8U, "8 independent 16x16->32 SMULL"},
    {"smull_s_tp", "throughput", bench_smull_s_tp, 8U, "8 independent 32x32->64 SMULL"},
    {"smlal_h_tp", "throughput", bench_smlal_h_tp, 8U, "8 accumulator streams, 16x16->32"},
    {"smlal_s_tp", "throughput", bench_smlal_s_tp, 8U, "8 accumulator streams, 32x32->64"},
    {"shl_h_tp", "V1-control", bench_shl_h_tp, 8U, "8 independent SHL-immediate (SWOG: V1)"},
    {"shl_s_tp", "V1-control", bench_shl_s_tp, 8U, "8 independent SHL-immediate (SWOG: V1)"},
    {"smull_smlal_h_mix_tp", "mixed-throughput", bench_smull_smlal_h_mix_tp, 8U, "1:1 independent SMULL/SMLAL"},
    {"smull_smlal_s_mix_tp", "mixed-throughput", bench_smull_smlal_s_mix_tp, 8U, "1:1 independent SMULL/SMLAL"},
    {"smull_shl_h_mix_tp", "V0+V1-probe", bench_smull_shl_h_mix_tp, 8U, "1:1 independent SMULL/SHL"},
    {"smull_shl_s_mix_tp", "V0+V1-probe", bench_smull_shl_s_mix_tp, 8U, "1:1 independent SMULL/SHL"},
    {"smlal_shl_h_mix_tp", "V0+V1-probe", bench_smlal_shl_h_mix_tp, 8U, "1:1 independent SMLAL/SHL"},
    {"smlal_shl_s_mix_tp", "V0+V1-probe", bench_smlal_shl_s_mix_tp, 8U, "1:1 independent SMLAL/SHL"},
    {"smull_h_muldep", "latency", bench_smull_h_muldep, 8U, "SMULL result feeds next multiplicand"},
    {"smull_s_muldep", "latency", bench_smull_s_muldep, 8U, "SMULL result feeds next multiplicand"},
    {"smlal_h_muldep", "latency", bench_smlal_h_muldep, 8U, "SMLAL result feeds next multiplicand"},
    {"smlal_s_muldep", "latency", bench_smlal_s_muldep, 8U, "SMLAL result feeds next multiplicand"},
    {"smlal_h_accdep", "acc-forwarding", bench_smlal_h_accdep, 8U, "only accumulator is loop-carried"},
    {"smlal_s_accdep", "acc-forwarding", bench_smlal_s_accdep, 8U, "only accumulator is loop-carried"},
    {"smull_smlal_h_alt", "cross-latency", bench_smull_smlal_h_alt, 8U, "4 closed SMULL/SMLAL pairs"},
    {"smull_smlal_s_alt", "cross-latency", bench_smull_smlal_s_alt, 8U, "4 closed SMULL/SMLAL pairs"},
};

static int cmp_u64(const void *lhs, const void *rhs)
{
  const uint64_t a = *(const uint64_t *)lhs;
  const uint64_t b = *(const uint64_t *)rhs;
  return (a > b) - (a < b);
}

static bool parse_u64(const char *text, uint64_t *out)
{
  char *end = NULL;
  unsigned long long value;

  errno = 0;
  value = strtoull(text, &end, 10);
  if (errno != 0 || end == text || *end != '\0' || value == 0ULL)
  {
    return false;
  }
  *out = (uint64_t)value;
  return true;
}

static bool parse_unsigned(const char *text, unsigned *out)
{
  uint64_t value;
  if (!parse_u64(text, &value) || value > MAX_REPEATS)
  {
    return false;
  }
  *out = (unsigned)value;
  return true;
}

static uint64_t measure_once(benchmark_kernel_fn *kernel, uint64_t iterations)
{
  uint64_t begin;
  uint64_t end;

  __asm__ volatile("" ::: "memory");
  begin = get_cyclecounter();
  __asm__ volatile("" ::: "memory");
  kernel(iterations);
  __asm__ volatile("" ::: "memory");
  end = get_cyclecounter();
  __asm__ volatile("" ::: "memory");
  return end - begin;
}

static void usage(const char *argv0)
{
  fprintf(stderr, "usage: %s [--iterations N] [--repeats N] [--warmups N]\n", argv0);
}

int main(int argc, char **argv)
{
  uint64_t iterations = 250000ULL;
  unsigned repeats = 31U;
  unsigned warmups = 5U;
  uint64_t samples[MAX_REPEATS];
  size_t argi;
  size_t bi;

  for (argi = 1; argi < (size_t)argc; ++argi)
  {
    if (strcmp(argv[argi], "--iterations") == 0)
    {
      if (++argi >= (size_t)argc || !parse_u64(argv[argi], &iterations))
      {
        usage(argv[0]);
        return 1;
      }
    }
    else if (strcmp(argv[argi], "--repeats") == 0)
    {
      if (++argi >= (size_t)argc || !parse_unsigned(argv[argi], &repeats))
      {
        usage(argv[0]);
        return 1;
      }
    }
    else if (strcmp(argv[argi], "--warmups") == 0)
    {
      if (++argi >= (size_t)argc || !parse_unsigned(argv[argi], &warmups))
      {
        usage(argv[0]);
        return 1;
      }
    }
    else
    {
      usage(argv[0]);
      return 1;
    }
  }

  enable_cyclecounter();

  printf("# harness=aarch64-bench-hal\n");
  printf("# counter=PERF_COUNT_HW_CPU_CYCLES\n");
  printf("# iterations=%" PRIu64 "\n", iterations);
  printf("# repeats=%u\n", repeats);
  printf("# warmups=%u\n", warmups);
  printf("# columns=name mode target_insn_per_iter p10_total median_total p90_total median_cycles_per_iter median_cycles_per_target notes\n");
  printf("%-26s %-18s %9s %14s %14s %14s %14s %14s %s\n",
         "name", "mode", "insn/iter", "p10_total", "median_total", "p90_total",
         "cycles/iter", "cycles/target", "notes");

  for (bi = 0; bi < sizeof(benchmarks) / sizeof(benchmarks[0]); ++bi)
  {
    unsigned i;
    uint64_t p10;
    uint64_t median;
    uint64_t p90;
    double cycles_per_iter;

    for (i = 0; i < warmups; ++i)
    {
      (void)measure_once(benchmarks[bi].kernel, iterations);
    }
    for (i = 0; i < repeats; ++i)
    {
      samples[i] = measure_once(benchmarks[bi].kernel, iterations);
    }
    qsort(samples, repeats, sizeof(samples[0]), cmp_u64);

    p10 = samples[((size_t)(repeats - 1U) * 10U) / 100U];
    median = samples[repeats / 2U];
    p90 = samples[((size_t)(repeats - 1U) * 90U) / 100U];
    cycles_per_iter = (double)median / (double)iterations;

    printf("%-26s %-18s %9u %14" PRIu64 " %14" PRIu64 " %14" PRIu64 " %14.5f ",
           benchmarks[bi].name,
           benchmarks[bi].mode,
           benchmarks[bi].target_instructions_per_iteration,
           p10,
           median,
           p90,
           cycles_per_iter);
    if (benchmarks[bi].target_instructions_per_iteration == 0U)
    {
      printf("%14s ", "-");
    }
    else
    {
      const double denom =
          (double)iterations * (double)benchmarks[bi].target_instructions_per_iteration;
      printf("%14.5f ", (double)median / denom);
    }
    printf("%s\n", benchmarks[bi].notes);
  }

  disable_cyclecounter();
  return 0;
}
