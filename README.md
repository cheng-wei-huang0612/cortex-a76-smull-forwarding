# Cortex-A76 SMULL/SMLAL forwarding experiments

This directory contains two independent benchmark paths for the signed AdvSIMD
widening multiply instructions `SMULL` and `SMLAL` on a Raspberry Pi 5
(Cortex-A76 r4p1).

The measured results, derivation, and limitations are documented in
[`RESULTS.md`](RESULTS.md).

## Hypotheses

1. `SMULL` and `SMLAL` have reciprocal throughput 1 cycle/instruction and are
   consistent with sharing the documented A76 V0 execution resource.
2. Their ordinary result latency is 4 cycles.
3. `SMULL` to `SMLAL`, when the `SMULL` destination is the `SMLAL`
   accumulator, has a 3-cycle dependency.
4. `SMLAL` to `SMLAL` through only the accumulator has a 1-cycle dependency.

Both 16x16-to-32 (`.4h` to `.4s`) and 32x32-to-64 (`.2s` to `.2d`) forms are
measured.

## Independent timing methods

### `perf/`: hardware cycle counter

The first harness reuses `frameworks/aarch64-bench/hal` with
`CYCLES=PERF`. It opens `PERF_COUNT_HW_CPU_CYCLES`, runs on one pinned core,
and reports medians plus p10/p90 across 31 samples. The tested Pi configuration
allows this per-process counter without root; local `sudo` is used only when
available to control the CPU-frequency governor.

### `frameworks/insn_bench_aarch64/`: ocxtal relative-time method

The second harness is
[`insn_bench_aarch64`](https://github.com/ocxtal/insn_bench_aarch64), created
by [Hajime Suzuki (`@ocxtal`)](https://github.com/ocxtal). It reads
`CLOCK_MONOTONIC`, estimates CPU frequency from a dependent scalar `add` chain
assuming 1-cycle `add` latency, then converts elapsed time into cycles. A
focused source file was added so the output contains only the signed widening
multiply rows needed here.

The vendored upstream snapshots are included so every software component used
by the experiment lives below this directory.

Upstream snapshot provenance:

- `aarch64-bench`: `e83d2d1a950e39480447a1e1f1836866760dd9cf`
- `ocxtal/insn_bench_aarch64`: `2f093eb694b1c418c92641d6968604df7ed59313`

## Dependency construction

The default-latency chains feed the preceding result into a multiplicand:

```asm
smull v0.4s, v0.4h, v16.4h
smlal v0.4s, v0.4h, v16.4h
```

The accumulator-forwarding chain keeps multiplicands constant:

```asm
smlal v0.4s, v16.4h, v17.4h
smlal v0.4s, v16.4h, v17.4h
```

The cross-instruction experiment closes an alternating dependency cycle:

```asm
smull v0.4s, v0.4h, v16.4h
smlal v0.4s, v17.4h, v18.4h
```

The loop-carried edges are:

```text
SMLAL result --ordinary multiplicand edge--> next SMULL
SMULL result --accumulator edge------------> next SMLAL
```

Consequently:

```text
SMULL->SMLAL accumulator latency
  = measured cycles per alternating pair
  - measured SMLAL ordinary multiplicand latency
```

This avoids treating a throughput measurement as a latency measurement.

## V0 pipeline probe

The name `V0` cannot be recovered from an isolated throughput number.  The
port probe therefore uses immediate `SHL`, which the A76 SWOG identifies as a
V1-only operation:

1. measure independent `SMULL`, `SMLAL`, and `SHL` streams separately;
2. measure 1:1 `SMULL`/`SMLAL` mixes, which should remain at 1 cycle per
   instruction if they share one pipeline;
3. measure 1:1 `SMULL`/`SHL` and `SMLAL`/`SHL` mixes, which should reach 0.5
   cycle per instruction if the two operations issue on complementary V0 and
   V1 pipelines.

Thus the black-box experiment establishes the separate execution resource;
the SWOG's V1 label on the control instruction gives the complementary
resource its V0 name.

## Portable local execution

The repository is a self-contained experiment bundle. It does not contact
another machine and does not depend on its checkout or extraction path. Clone
it on the target AArch64 Linux machine and run:

```bash
git clone https://github.com/cheng-wei-huang0612/cortex-a76-smull-forwarding.git
cd cortex-a76-smull-forwarding
./run_exp
```

`run_exp` performs the complete local workflow:

1. checks the architecture and required build tools;
2. builds the perf-counter and ocxtal benchmark paths from the vendored
   sources;
3. acquires local `sudo` permission only when needed for governor control;
4. pins both methods to one CPU and, when permitted, temporarily selects the
   `performance` governor;
5. saves timestamped raw results and the perf machine-code disassembly;
6. restores the original governor, including when the script exits early;
7. prints a statistical summary of the new run.

Defaults:

- pinned CPU: 3
- governor during measurement: `performance`
- five complete runs per timing method
- 250,000 iterations, 31 measured samples, and 5 warm-ups per perf benchmark

The perf cycle counter itself works without root on the tested Pi 5. In an
interactive terminal, `run_exp` may ask for local sudo permission to change the
governor. Without interactive or passwordless sudo it prints a warning and
continues under the current governor; use `SET_GOVERNOR=0` to request that
behavior explicitly.

The useful overrides are shown by `./run_exp --help`.  For example, a short
smoke test is:

```bash
PERF_ROUNDS=1 OCXTAL_ROUNDS=1 \
PERF_ITERATIONS=20000 PERF_REPEATS=5 PERF_WARMUPS=1 \
./run_exp
```

Raw result files and the perf disassembly are collected in `results/`. New
timestamped runs are intentionally ignored by Git; explicitly select any run
that should become part of the published evidence.

## Creating and unpacking an archive

Create a source archive from a committed revision rather than archiving the
working tree directly:

```bash
git archive --format=tar.gz \
    --prefix=cortex-a76-smull-forwarding/ \
    -o ../cortex-a76-smull-forwarding.tar.gz HEAD
```

`git archive` includes only committed files. It therefore excludes `.git/`,
macOS metadata, ignored build products, local benchmark runs, and the
precompiled Xbyak library.

Copy the archive to the target by any method, then run locally:

```bash
tar -xzf cortex-a76-smull-forwarding.tar.gz
cd cortex-a76-smull-forwarding
./run_exp
```

The archive already contains both upstream frameworks and Xbyak_aarch64; no
source download is performed by `run_exp`.

## License

Original project code and documentation are available under the MIT License.
Vendored components retain their upstream licenses; see
[`THIRD_PARTY_NOTICES.md`](THIRD_PARTY_NOTICES.md).

## References

- Arm, *Cortex-A76 Software Optimization Guide*, version 10.0:
  <https://documentation-service.arm.com/static/61c1f57d2183326f217720de>
- mkannwischer, `aarch64-bench`:
  <https://github.com/mkannwischer/aarch64-bench>
- Hajime Suzuki (`@ocxtal`), `insn_bench_aarch64`:
  <https://github.com/ocxtal/insn_bench_aarch64>
- Independent Neoverse N1/A76-family ocxtal result:
  <https://github.com/ocxtal/insn_bench_aarch64/blob/master/results/gcp_ampere_altra.md>
