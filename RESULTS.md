# Raspberry Pi 5 Cortex-A76 signed-long-multiply measurements

## Result

The retained end-to-end run supports all five parameters of the proposed
single-core Cortex-A76 model. The 16x16-to-32 (`.4h` to `.4s`) and
32x32-to-64 (`.2s` to `.2d`) forms produce the same result.

| Hypothesis | Perf hardware cycles | Ocxtal relative time | Interpretation |
|---|---:|---:|---|
| `SMULL` and `SMLAL` share a V0-class resource | Their independent 1:1 mix remains at 1.00004 cycle/instruction; mixing either with V1-only `SHL` reaches 0.50004 cycle/instruction | Their mutual mix reaches 1.00 instruction/cycle; either mixed with `SHL` reaches 2.00 instructions/cycle | Consistent with V0/ASIMD0 |
| Reciprocal throughput | 1.00004 cycle/instruction | 1.00 instruction/cycle, or 1.00 cycle/instruction after inversion | 1 cycle/instruction |
| Ordinary result latency | 4.00004 cycles | 4.00 cycles | 4 cycles |
| `SMULL -> SMLAL`, shared accumulator | 3.00004 cycles, derived from a closed chain | 3.00 cycles, derived from a closed chain | 3 cycles |
| `SMLAL -> SMLAL`, shared accumulator | 1.00004-1.00005 cycles | 1.00 cycle | 1 cycle |

For a SLOTHY target model, these measurements support ordinary
`SMULL`/`SMLAL` latency 4, reciprocal throughput 1, `SMLAL` accumulator
self-forwarding latency 1, and a special latency 3 when a `SMULL` result feeds
the accumulator of the following `SMLAL`.

## Test environment

- Host: Raspberry Pi 5
- CPU: Cortex-A76, stepping r4p1
- Affinity: CPU 3
- Governor during measurement: `performance`
- Kernel: Linux `6.12.47+rpt-rpi-2712`
- Compiler: GCC 14.2.0
- Perf run: 5 warm-ups, 31 measured samples, and 250,000 loop iterations per
  benchmark
- Ocxtal run: frequency recalibrated with a dependent scalar `add` chain
- Ocxtal frequency estimates: 2398.71-2399.13 MHz
- Throttling at start and finish: `throttled=0x0`
- Temperature: approximately 61 degrees Celsius

The public raw files are the final pinned-source end-to-end run stamped
`20260809-005532`. They retain the per-benchmark sample percentiles produced by
the perf path. New runs are ignored by Git unless deliberately selected for
publication.

## Deriving the dependency latency

The 3-cycle `SMULL -> SMLAL` edge cannot be obtained from independent
instruction throughput. The experiment therefore uses this closed dependency
cycle:

```asm
smull v0.4s, v0.4h, v16.4h
smlal v0.4s, v17.4h, v18.4h
```

Each pair contains two dependency edges:

```text
previous SMLAL result -> next SMULL multiplicand = 4 cycles
SMULL result          -> SMLAL accumulator       = unknown L
```

Perf measures the alternating chain at approximately 3.50004
cycles/instruction, or 7.00008 cycles per pair:

```text
L = 2 * 3.50004 - 4.00004 = 3.00004 cycles
```

The independent ocxtal path obtains `3.50 * 2 - 4.00 = 3.00 cycles`. This
closed-chain construction avoids confusing throughput with operand-to-operand
latency.

## Black-box identification of V0

An isolated throughput of 1 cycle/instruction reveals a bottleneck but cannot
name its execution unit. The port probe therefore uses immediate `SHL`, which
the Cortex-A76 Software Optimization Guide identifies as V1-only:

- Independent `SMULL`, `SMLAL`, and `SHL` streams each run at approximately
  1 cycle/instruction.
- A 1:1 independent `SMULL`/`SMLAL` mix remains at approximately
  1 cycle/instruction, showing that the two operations compete for one
  resource.
- A 1:1 `SMULL`/`SHL` or `SMLAL`/`SHL` mix reaches approximately
  0.5 cycle/instruction, showing simultaneous use of complementary vector
  pipelines.

The black-box data therefore identifies a single ASIMD resource complementary
to V1. The SWOG pipeline naming supplies the name V0. This is contention
triangulation, not a direct PMU event counting V0 use.

## Independent timing methods

1. The perf path reuses the vendored `aarch64-bench` HAL and reads
   `PERF_COUNT_HW_CPU_CYCLES` directly. It reports p10, median, and p90 values.
2. The ocxtal path reads only `CLOCK_MONOTONIC`. It assumes scalar 64-bit `add`
   latency is one cycle, estimates current frequency from a dependent addition
   chain, and converts elapsed time into cycles.

The ocxtal table reports latency in cycles but throughput in
instructions/cycle. Compare it with reciprocal throughput only after taking
the inverse.

## Comparison with public information

- Cortex-A76 SWOG version 10.0 lists `SMLAL(2)` as latency `4(1)`, throughput
  1, V0, and `SMULL(2)` as latency 4, throughput 1, V0. The parenthesized 1
  describes late forwarding between accumulate operations; the guide does not
  explicitly list the 3-cycle `SMULL -> SMLAL` accumulator edge measured here.
- Ocxtal's public Ampere Altra result for Neoverse N1, a member of the A76
  family, reports approximately 4/1 latency/throughput for both `SMULL` and
  `SMLAL`, plus accumulator forwarding near 1 cycle.
- An Arm Community MegPeak report for the RK3588S Cortex-A76 likewise reports
  nearly equal `SMULL` and `SMLAL` throughput, but does not isolate this
  operand-specific forwarding edge.

References:

- [Arm Cortex-A76 Software Optimization Guide](https://documentation-service.arm.com/static/61c1f57d2183326f217720de)
- [Ocxtal Ampere Altra measurements](https://github.com/ocxtal/insn_bench_aarch64/blob/master/results/gcp_ampere_altra.md)
- [RK3588S Cortex-A76 MegPeak report](https://community.arm.com/support-forums/f/architectures-and-processors-forum/55994/arm-a76-rk3588s-stp-instruction-take-a-long-time)

## Raw data and reproduction

- Perf raw data: [`results/perf-20260809-005532.txt`](results/perf-20260809-005532.txt)
- Ocxtal raw data: [`results/ocxtal-20260809-005532.txt`](results/ocxtal-20260809-005532.txt)
- Perf machine code: [`results/perf-disasm-20260809-005532.txt`](results/perf-disasm-20260809-005532.txt)
- Statistical summarizer: [`scripts/summarize.py`](scripts/summarize.py)

Run the complete experiment locally on the target machine:

```bash
./run_exp
```

`run_exp` validates the environment, builds both benchmark paths, pins them to
one CPU, temporarily selects the `performance` governor when local permission
allows, records the measurements, restores the original governor, and prints
the statistical summary. It neither connects to another computer nor depends
on a fixed installation path.

## Limitations

- The conclusion applies directly to the tested Raspberry Pi 5 Cortex-A76
  r4p1. Other SoCs, steppings, and cores should be measured separately.
- The name V0 comes from cross-identification against the known V1-only
  control and the SWOG naming scheme, not from a unit-specific hardware event.
- Static disassembly of the ocxtal binary cannot contain its runtime-generated
  JIT body. Inspect
  [`frameworks/insn_bench_aarch64/src/smullforwarding.cc`](frameworks/insn_bench_aarch64/src/smullforwarding.cc)
  for the exact generated sequence. The perf path is directly auditable from
  the retained machine-code disassembly.
