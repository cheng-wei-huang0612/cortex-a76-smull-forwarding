/**
 * Focused signed widening-multiply experiment for Cortex-A76.
 *
 * This keeps ocxtal's original clock_gettime/add-calibration machinery and
 * emits only the rows needed for the SMULL/SMLAL forwarding hypotheses.
 */
#include "utils.h"

void bench_smullforwarding(bool md, double freq)
{
  table t(md, "Signed long multiplication forwarding");
  bench one(freq);
  bench pair(freq, 1, 1, 1, 1, 1, 1, 2);

  op_t const smull_shl_h =
      [](CodeGenerator *g, AReg const *d, AReg const *s, Label *gl) -> size_t {
    (void)gl;
    g->smull(d->v.s, s->v.h4, g->v28.h4);
    g->shl(d[1].v.h, s[1].v.h, 1);
    return 2;
  };
  op_t const smull_shl_s =
      [](CodeGenerator *g, AReg const *d, AReg const *s, Label *gl) -> size_t {
    (void)gl;
    g->smull(d->v.d, s->v.s2, g->v28.s2);
    g->shl(d[1].v.s, s[1].v.s, 1);
    return 2;
  };
  op_t const smlal_shl_h =
      [](CodeGenerator *g, AReg const *d, AReg const *s, Label *gl) -> size_t {
    (void)gl;
    g->smlal(d->v.s, s->v.h4, g->v28.h4);
    g->shl(d[1].v.h, s[1].v.h, 1);
    return 2;
  };
  op_t const smlal_shl_s =
      [](CodeGenerator *g, AReg const *d, AReg const *s, Label *gl) -> size_t {
    (void)gl;
    g->smlal(d->v.d, s->v.s2, g->v28.s2);
    g->shl(d[1].v.s, s[1].v.s, 1);
    return 2;
  };

  op_t const alt_h =
      [](CodeGenerator *g, AReg const *d, AReg const *s, Label *gl) -> size_t {
    (void)gl;
    g->smull(d->v.s, d->v.h4, s->v.h4);
    g->smlal(d->v.s, g->v28.h4, g->v29.h4);
    return 2;
  };
  op_t const alt_s =
      [](CodeGenerator *g, AReg const *d, AReg const *s, Label *gl) -> size_t {
    (void)gl;
    g->smull(d->v.d, d->v.s2, s->v.s2);
    g->smlal(d->v.d, g->v28.s2, g->v29.s2);
    return 2;
  };

  t.put("smull.h (default)",
        both(one, op(g->smull(d->v.s, d->v.h4, s->v.h4))));
  t.put("smull.s (default)",
        both(one, op(g->smull(d->v.d, d->v.s2, s->v.s2))));

  t.put("smlal.h (multiplicand dependency)",
        both(one, op(g->smlal(d->v.s, d->v.h4, s->v.h4))));
  t.put("smlal.s (multiplicand dependency)",
        both(one, op(g->smlal(d->v.d, d->v.s2, s->v.s2))));

  t.put("smlal.h (accumulator forwarding)",
        lat(one, op(g->smlal(g->v28.s, s->v.h4, s->v.h4))));
  t.put("smlal.s (accumulator forwarding)",
        lat(one, op(g->smlal(g->v28.d, s->v.s2, s->v.s2))));

  t.put("shl.h immediate (V1 control; per instruction)",
        thr(one, op(g->shl(d->v.h, s->v.h, 1))));
  t.put("shl.s immediate (V1 control; per instruction)",
        thr(one, op(g->shl(d->v.s, s->v.s, 1))));
  t.put("smull.h + shl.h (V0/V1 probe; per instruction)",
        thr(pair, smull_shl_h));
  t.put("smull.s + shl.s (V0/V1 probe; per instruction)",
        thr(pair, smull_shl_s));
  t.put("smlal.h + shl.h (V0/V1 probe; per instruction)",
        thr(pair, smlal_shl_h));
  t.put("smlal.s + shl.s (V0/V1 probe; per instruction)",
        thr(pair, smlal_shl_s));

  t.put("smull+smlal.h alternating (per instruction)", both(pair, alt_h));
  t.put("smull+smlal.s alternating (per instruction)", both(pair, alt_s));

  notes n(md, "Alternating-chain interpretation", 2);
  n.put("Each alternating body contains two instructions and closes the dependency cycle.");
  n.put("pair latency = 2 * reported alternating latency.");
  n.put("SMULL->SMLAL accumulator latency = pair latency - SMLAL->SMULL multiplicand latency.");

  notes p(md, "Pipeline-contention interpretation", 2);
  p.put("A76 SWOG identifies SHL-immediate as a V1-only operation.");
  p.put("A 1.0-instruction/cycle SHL control plus a 2.0-instruction/cycle SMULL/SHL or SMLAL/SHL mix indicates complementary V0+V1 issue (0.5-cycle reciprocal throughput).");
}
