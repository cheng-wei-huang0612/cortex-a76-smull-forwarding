#!/usr/bin/env python3
"""Summarize the saved five-round perf and ocxtal result files."""

from __future__ import annotations

import argparse
import collections
import statistics
from pathlib import Path


def select_result(results: Path, pattern: str) -> Path:
    candidates = [path for path in results.glob(pattern) if "disasm" not in path.name]
    if not candidates:
        raise SystemExit(f"no result matching {pattern} in {results}")
    # The formal multi-round file is larger than any later smoke-test file.
    return max(candidates, key=lambda path: (path.stat().st_size, path.name))


def parse_perf(path: Path) -> dict[str, list[float]]:
    rows: dict[str, list[float]] = collections.defaultdict(list)
    for line in path.read_text().splitlines():
        fields = line.split()
        if len(fields) < 8 or fields[0] in {"name", "empty"}:
            continue
        try:
            value = float(fields[7])
        except ValueError:
            continue
        rows[fields[0]].append(value)
    return dict(rows)


def parse_ocxtal(path: Path) -> dict[str, list[tuple[float | None, float | None]]]:
    rows: dict[str, list[tuple[float | None, float | None]]] = collections.defaultdict(list)
    for line in path.read_text().splitlines():
        if not line.startswith("|") or "--------" in line:
            continue
        fields = [field.strip() for field in line.strip("|").split("|")]
        if len(fields) != 3 or fields[0] == "instruction":
            continue
        try:
            latency = None if fields[1] == "-" else float(fields[1])
            throughput = None if fields[2] == "-" else float(fields[2])
        except ValueError:
            continue
        rows[fields[0]].append((latency, throughput))
    return dict(rows)


def fmt(values: list[float]) -> str:
    return f"{statistics.mean(values):.5f} [{min(values):.5f}, {max(values):.5f}]"


def oc_values(
    rows: dict[str, list[tuple[float | None, float | None]]], name: str, index: int
) -> list[float]:
    return [row[index] for row in rows[name] if row[index] is not None]


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--results", type=Path, default=Path(__file__).resolve().parent.parent / "results")
    parser.add_argument("--perf", type=Path)
    parser.add_argument("--ocxtal", type=Path)
    args = parser.parse_args()

    perf_path = args.perf or select_result(args.results, "perf-*.txt")
    ocxtal_path = args.ocxtal or select_result(args.results, "ocxtal-*.txt")
    perf = parse_perf(perf_path)
    ocxtal = parse_ocxtal(ocxtal_path)

    print(f"perf file: {perf_path}")
    print(f"ocxtal file: {ocxtal_path}")
    print("values are mean [min, max] across saved rounds")
    print()
    print("perf (cycles/instruction or dependency edge)")
    for name in (
        "smull_h_tp", "smull_s_tp", "smlal_h_tp", "smlal_s_tp",
        "smull_smlal_h_mix_tp", "smull_smlal_s_mix_tp",
        "smull_shl_h_mix_tp", "smull_shl_s_mix_tp",
        "smlal_shl_h_mix_tp", "smlal_shl_s_mix_tp",
        "smull_h_muldep", "smull_s_muldep", "smlal_h_muldep", "smlal_s_muldep",
        "smlal_h_accdep", "smlal_s_accdep",
        "smull_smlal_h_alt", "smull_smlal_s_alt",
    ):
        print(f"  {name:27s} {fmt(perf[name])}")

    for width in ("h", "s"):
        alt = perf[f"smull_smlal_{width}_alt"]
        back = perf[f"smlal_{width}_muldep"]
        derived = [2.0 * pair_cpi - return_edge for pair_cpi, return_edge in zip(alt, back)]
        print(f"  derived smull->{width} smlal acc {fmt(derived)}")

    print()
    print("ocxtal (latency=cycles; throughput=instructions/cycle)")
    oc_names = (
        "smull.h (default)", "smull.s (default)",
        "smlal.h (multiplicand dependency)", "smlal.s (multiplicand dependency)",
        "smlal.h (accumulator forwarding)", "smlal.s (accumulator forwarding)",
        "shl.h immediate (V1 control; per instruction)",
        "shl.s immediate (V1 control; per instruction)",
        "smull.h + shl.h (V0/V1 probe; per instruction)",
        "smull.s + shl.s (V0/V1 probe; per instruction)",
        "smlal.h + shl.h (V0/V1 probe; per instruction)",
        "smlal.s + shl.s (V0/V1 probe; per instruction)",
        "smull+smlal.h alternating (per instruction)",
        "smull+smlal.s alternating (per instruction)",
    )
    for name in oc_names:
        latency = oc_values(ocxtal, name, 0)
        throughput = oc_values(ocxtal, name, 1)
        parts = []
        if latency:
            parts.append(f"lat {fmt(latency)}")
        if throughput:
            parts.append(f"thr {fmt(throughput)}")
        print(f"  {name}: {', '.join(parts)}")

    for width in ("h", "s"):
        alt = oc_values(ocxtal, f"smull+smlal.{width} alternating (per instruction)", 0)
        back = oc_values(ocxtal, f"smlal.{width} (multiplicand dependency)", 0)
        derived = [2.0 * pair_cpi - return_edge for pair_cpi, return_edge in zip(alt, back)]
        print(f"  derived smull->{width} smlal acc {fmt(derived)}")


if __name__ == "__main__":
    main()
