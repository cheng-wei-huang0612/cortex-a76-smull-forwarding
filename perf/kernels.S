.arch armv8.2-a
.text

.macro FUNC name
  .global \name
  .type \name, %function
  .p2align 7
\name:
.endm

.macro END_FUNC name
  ret
  .size \name, .-\name
.endm

FUNC bench_empty
  cbz x0, 2f
1:
  subs x0, x0, #1
  b.ne 1b
2:
  END_FUNC bench_empty

/* Eight destination-renamed, independent signed widening multiplies. */
FUNC bench_smull_h_tp
  cbz x0, 2f
  movi v16.8h, #3
  movi v17.8h, #5
  movi v18.8h, #7
  movi v19.8h, #9
  movi v20.8h, #11
  movi v21.8h, #13
  movi v22.8h, #15
  movi v23.8h, #17
1:
  smull v0.4s, v16.4h, v20.4h
  smull v1.4s, v17.4h, v21.4h
  smull v2.4s, v18.4h, v22.4h
  smull v3.4s, v19.4h, v23.4h
  smull v4.4s, v20.4h, v16.4h
  smull v5.4s, v21.4h, v17.4h
  smull v6.4s, v22.4h, v18.4h
  smull v7.4s, v23.4h, v19.4h
  subs x0, x0, #1
  b.ne 1b
2:
  END_FUNC bench_smull_h_tp

FUNC bench_smull_s_tp
  cbz x0, 2f
  movi v16.4s, #3
  movi v17.4s, #5
  movi v18.4s, #7
  movi v19.4s, #9
  movi v20.4s, #11
  movi v21.4s, #13
  movi v22.4s, #15
  movi v23.4s, #17
1:
  smull v0.2d, v16.2s, v20.2s
  smull v1.2d, v17.2s, v21.2s
  smull v2.2d, v18.2s, v22.2s
  smull v3.2d, v19.2s, v23.2s
  smull v4.2d, v20.2s, v16.2s
  smull v5.2d, v21.2s, v17.2s
  smull v6.2d, v22.2s, v18.2s
  smull v7.2d, v23.2s, v19.2s
  subs x0, x0, #1
  b.ne 1b
2:
  END_FUNC bench_smull_s_tp

/* Eight accumulator streams hide dependencies while preserving SMLAL semantics. */
FUNC bench_smlal_h_tp
  cbz x0, 2f
  movi v0.4s, #1
  movi v1.4s, #2
  movi v2.4s, #3
  movi v3.4s, #4
  movi v4.4s, #5
  movi v5.4s, #6
  movi v6.4s, #7
  movi v7.4s, #8
  movi v16.8h, #3
  movi v17.8h, #5
1:
  smlal v0.4s, v16.4h, v17.4h
  smlal v1.4s, v16.4h, v17.4h
  smlal v2.4s, v16.4h, v17.4h
  smlal v3.4s, v16.4h, v17.4h
  smlal v4.4s, v16.4h, v17.4h
  smlal v5.4s, v16.4h, v17.4h
  smlal v6.4s, v16.4h, v17.4h
  smlal v7.4s, v16.4h, v17.4h
  subs x0, x0, #1
  b.ne 1b
2:
  END_FUNC bench_smlal_h_tp

FUNC bench_smlal_s_tp
  cbz x0, 2f
  movi v0.4s, #1
  movi v1.4s, #2
  movi v2.4s, #3
  movi v3.4s, #4
  movi v4.4s, #5
  movi v5.4s, #6
  movi v6.4s, #7
  movi v7.4s, #8
  movi v16.4s, #3
  movi v17.4s, #5
1:
  smlal v0.2d, v16.2s, v17.2s
  smlal v1.2d, v16.2s, v17.2s
  smlal v2.2d, v16.2s, v17.2s
  smlal v3.2d, v16.2s, v17.2s
  smlal v4.2d, v16.2s, v17.2s
  smlal v5.2d, v16.2s, v17.2s
  smlal v6.2d, v16.2s, v17.2s
  smlal v7.2d, v16.2s, v17.2s
  subs x0, x0, #1
  b.ne 1b
2:
  END_FUNC bench_smlal_s_tp

/* V1-only controls from the A76 SWOG.  Eight independent destinations avoid
 * turning the two-cycle SHL latency into a throughput bottleneck. */
FUNC bench_shl_h_tp
  cbz x0, 2f
  movi v16.8h, #3
  movi v17.8h, #5
  movi v18.8h, #7
  movi v19.8h, #9
  movi v20.8h, #11
  movi v21.8h, #13
  movi v22.8h, #15
  movi v23.8h, #17
1:
  shl v0.8h, v16.8h, #1
  shl v1.8h, v17.8h, #1
  shl v2.8h, v18.8h, #1
  shl v3.8h, v19.8h, #1
  shl v4.8h, v20.8h, #1
  shl v5.8h, v21.8h, #1
  shl v6.8h, v22.8h, #1
  shl v7.8h, v23.8h, #1
  subs x0, x0, #1
  b.ne 1b
2:
  END_FUNC bench_shl_h_tp

FUNC bench_shl_s_tp
  cbz x0, 2f
  movi v16.4s, #3
  movi v17.4s, #5
  movi v18.4s, #7
  movi v19.4s, #9
  movi v20.4s, #11
  movi v21.4s, #13
  movi v22.4s, #15
  movi v23.4s, #17
1:
  shl v0.4s, v16.4s, #1
  shl v1.4s, v17.4s, #1
  shl v2.4s, v18.4s, #1
  shl v3.4s, v19.4s, #1
  shl v4.4s, v20.4s, #1
  shl v5.4s, v21.4s, #1
  shl v6.4s, v22.4s, #1
  shl v7.4s, v23.4s, #1
  subs x0, x0, #1
  b.ne 1b
2:
  END_FUNC bench_shl_s_tp

/* A 1:1 independent mix checks whether SMULL and SMLAL share one bottleneck. */
FUNC bench_smull_smlal_h_mix_tp
  cbz x0, 2f
  movi v4.4s, #1
  movi v5.4s, #2
  movi v6.4s, #3
  movi v7.4s, #4
  movi v16.8h, #3
  movi v17.8h, #5
  movi v18.8h, #7
  movi v19.8h, #9
1:
  smull v0.4s, v16.4h, v17.4h
  smlal v4.4s, v18.4h, v19.4h
  smull v1.4s, v17.4h, v18.4h
  smlal v5.4s, v19.4h, v16.4h
  smull v2.4s, v18.4h, v19.4h
  smlal v6.4s, v16.4h, v17.4h
  smull v3.4s, v19.4h, v16.4h
  smlal v7.4s, v17.4h, v18.4h
  subs x0, x0, #1
  b.ne 1b
2:
  END_FUNC bench_smull_smlal_h_mix_tp

FUNC bench_smull_smlal_s_mix_tp
  cbz x0, 2f
  movi v4.4s, #1
  movi v5.4s, #2
  movi v6.4s, #3
  movi v7.4s, #4
  movi v16.4s, #3
  movi v17.4s, #5
  movi v18.4s, #7
  movi v19.4s, #9
1:
  smull v0.2d, v16.2s, v17.2s
  smlal v4.2d, v18.2s, v19.2s
  smull v1.2d, v17.2s, v18.2s
  smlal v5.2d, v19.2s, v16.2s
  smull v2.2d, v18.2s, v19.2s
  smlal v6.2d, v16.2s, v17.2s
  smull v3.2d, v19.2s, v16.2s
  smlal v7.2d, v17.2s, v18.2s
  subs x0, x0, #1
  b.ne 1b
2:
  END_FUNC bench_smull_smlal_s_mix_tp

/* Port-complement probes.  SHL-immediate is documented as V1-only.  If the
 * widening multiply uses V0, four of each operation can execute in four
 * cycles, i.e. 0.5 cycles per instruction across the eight-instruction mix. */
FUNC bench_smull_shl_h_mix_tp
  cbz x0, 2f
  movi v16.8h, #3
  movi v17.8h, #5
  movi v18.8h, #7
  movi v19.8h, #9
  movi v20.8h, #11
  movi v21.8h, #13
  movi v22.8h, #15
  movi v23.8h, #17
1:
  smull v0.4s, v16.4h, v17.4h
  shl v8.8h, v20.8h, #1
  smull v1.4s, v17.4h, v18.4h
  shl v9.8h, v21.8h, #1
  smull v2.4s, v18.4h, v19.4h
  shl v10.8h, v22.8h, #1
  smull v3.4s, v19.4h, v16.4h
  shl v11.8h, v23.8h, #1
  subs x0, x0, #1
  b.ne 1b
2:
  END_FUNC bench_smull_shl_h_mix_tp

FUNC bench_smull_shl_s_mix_tp
  cbz x0, 2f
  movi v16.4s, #3
  movi v17.4s, #5
  movi v18.4s, #7
  movi v19.4s, #9
  movi v20.4s, #11
  movi v21.4s, #13
  movi v22.4s, #15
  movi v23.4s, #17
1:
  smull v0.2d, v16.2s, v17.2s
  shl v8.4s, v20.4s, #1
  smull v1.2d, v17.2s, v18.2s
  shl v9.4s, v21.4s, #1
  smull v2.2d, v18.2s, v19.2s
  shl v10.4s, v22.4s, #1
  smull v3.2d, v19.2s, v16.2s
  shl v11.4s, v23.4s, #1
  subs x0, x0, #1
  b.ne 1b
2:
  END_FUNC bench_smull_shl_s_mix_tp

FUNC bench_smlal_shl_h_mix_tp
  cbz x0, 2f
  movi v0.4s, #1
  movi v1.4s, #2
  movi v2.4s, #3
  movi v3.4s, #4
  movi v16.8h, #3
  movi v17.8h, #5
  movi v20.8h, #11
  movi v21.8h, #13
  movi v22.8h, #15
  movi v23.8h, #17
1:
  smlal v0.4s, v16.4h, v17.4h
  shl v8.8h, v20.8h, #1
  smlal v1.4s, v16.4h, v17.4h
  shl v9.8h, v21.8h, #1
  smlal v2.4s, v16.4h, v17.4h
  shl v10.8h, v22.8h, #1
  smlal v3.4s, v16.4h, v17.4h
  shl v11.8h, v23.8h, #1
  subs x0, x0, #1
  b.ne 1b
2:
  END_FUNC bench_smlal_shl_h_mix_tp

FUNC bench_smlal_shl_s_mix_tp
  cbz x0, 2f
  movi v0.4s, #1
  movi v1.4s, #2
  movi v2.4s, #3
  movi v3.4s, #4
  movi v16.4s, #3
  movi v17.4s, #5
  movi v20.4s, #11
  movi v21.4s, #13
  movi v22.4s, #15
  movi v23.4s, #17
1:
  smlal v0.2d, v16.2s, v17.2s
  shl v8.4s, v20.4s, #1
  smlal v1.2d, v16.2s, v17.2s
  shl v9.4s, v21.4s, #1
  smlal v2.2d, v16.2s, v17.2s
  shl v10.4s, v22.4s, #1
  smlal v3.2d, v16.2s, v17.2s
  shl v11.4s, v23.4s, #1
  subs x0, x0, #1
  b.ne 1b
2:
  END_FUNC bench_smlal_shl_s_mix_tp

/* Result feeds the low-half multiplicand of the next SMULL. */
FUNC bench_smull_h_muldep
  cbz x0, 2f
  movi v0.4s, #1
  movi v16.8h, #7
1:
  .rept 8
  smull v0.4s, v0.4h, v16.4h
  .endr
  subs x0, x0, #1
  b.ne 1b
2:
  END_FUNC bench_smull_h_muldep

FUNC bench_smull_s_muldep
  cbz x0, 2f
  movi v0.4s, #1
  movi v16.4s, #7
1:
  .rept 8
  smull v0.2d, v0.2s, v16.2s
  .endr
  subs x0, x0, #1
  b.ne 1b
2:
  END_FUNC bench_smull_s_muldep

/* SMLAL output is reused as both accumulator and a multiplicand; the slow
 * multiplicand edge dominates the 1-cycle accumulator edge. */
FUNC bench_smlal_h_muldep
  cbz x0, 2f
  movi v0.4s, #1
  movi v16.8h, #7
1:
  .rept 8
  smlal v0.4s, v0.4h, v16.4h
  .endr
  subs x0, x0, #1
  b.ne 1b
2:
  END_FUNC bench_smlal_h_muldep

FUNC bench_smlal_s_muldep
  cbz x0, 2f
  movi v0.4s, #1
  movi v16.4s, #7
1:
  .rept 8
  smlal v0.2d, v0.2s, v16.2s
  .endr
  subs x0, x0, #1
  b.ne 1b
2:
  END_FUNC bench_smlal_s_muldep

/* Only the accumulator is loop-carried. */
FUNC bench_smlal_h_accdep
  cbz x0, 2f
  movi v0.4s, #1
  movi v16.8h, #7
  movi v17.8h, #11
1:
  .rept 8
  smlal v0.4s, v16.4h, v17.4h
  .endr
  subs x0, x0, #1
  b.ne 1b
2:
  END_FUNC bench_smlal_h_accdep

FUNC bench_smlal_s_accdep
  cbz x0, 2f
  movi v0.4s, #1
  movi v16.4s, #7
  movi v17.4s, #11
1:
  .rept 8
  smlal v0.2d, v16.2s, v17.2s
  .endr
  subs x0, x0, #1
  b.ne 1b
2:
  END_FUNC bench_smlal_s_accdep

/* Closed alternating dependency cycle:
 *   SMLAL result --(default multiplicand edge)--> SMULL
 *   SMULL result --(accumulator edge)-----------> SMLAL
 * Four pairs per loop; measured pair latency is 2 * cycles/instruction. */
FUNC bench_smull_smlal_h_alt
  cbz x0, 2f
  movi v0.4s, #1
  movi v16.8h, #7
  movi v17.8h, #11
  movi v18.8h, #13
1:
  .rept 4
  smull v0.4s, v0.4h, v16.4h
  smlal v0.4s, v17.4h, v18.4h
  .endr
  subs x0, x0, #1
  b.ne 1b
2:
  END_FUNC bench_smull_smlal_h_alt

FUNC bench_smull_smlal_s_alt
  cbz x0, 2f
  movi v0.4s, #1
  movi v16.4s, #7
  movi v17.4s, #11
  movi v18.4s, #13
1:
  .rept 4
  smull v0.2d, v0.2s, v16.2s
  smlal v0.2d, v17.2s, v18.2s
  .endr
  subs x0, x0, #1
  b.ne 1b
2:
  END_FUNC bench_smull_smlal_s_alt

.section .note.GNU-stack,"",%progbits
