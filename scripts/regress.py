#!/usr/bin/env python3
"""Run all CBB quality checks and directed testbenches.

Usage: python3 scripts/regress.py [--timeout SECONDS] [--only SUBSTRING]
Build artifacts are created in a fresh build/cbb-regress-* directory and removed.
"""
from __future__ import annotations

import argparse
import os
import re
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]


def output(proc: subprocess.CompletedProcess) -> str:
    return (proc.stdout + proc.stderr).strip()


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--timeout", type=int, default=60)
    parser.add_argument("--only", help="Only run testbenches whose filename contains this text")
    args = parser.parse_args()

    skill = Path(os.environ.get("SKILL", "~/.claude/skills/rtl-developer")).expanduser()
    gate = skill / "scripts/quality_gate.py"
    if not gate.is_file():
        print(f"FAIL: quality gate not found: {gate}", file=sys.stderr)
        return 2
    if shutil.which("iverilog") is None or shutil.which("vvp") is None:
        print("FAIL: iverilog/vvp is required", file=sys.stderr)
        return 2

    all_rtl = sorted((ROOT / "rtl").glob("*.sv"))
    rtl = all_rtl
    tbs = sorted((ROOT / "tb").glob("*_tb.sv"))
    if args.only:
        rtl = [source for source in rtl if args.only in source.name]
        tbs = [tb for tb in tbs if args.only in tb.name]
    if not rtl or not tbs:
        print("FAIL: no matching RTL or testbench files", file=sys.stderr)
        return 2

    failures: list[tuple[str, str]] = []
    passed = 0
    (ROOT / "build").mkdir(exist_ok=True)
    with tempfile.TemporaryDirectory(prefix="cbb-regress-", dir=ROOT / "build") as tmp:
        work = Path(tmp)
        for source in rtl:
            proc = subprocess.run(
                [sys.executable, str(gate), str(source)],
                cwd=ROOT,
                capture_output=True,
                text=True,
                timeout=args.timeout,
            )
            if proc.returncode:
                failures.append((f"quality_gate/{source.name}", output(proc)))
            else:
                passed += 1
        print(f"quality gate: {passed}/{len(rtl)} passed", flush=True)

        tb_passed = 0
        for tb in tbs:
            top = tb.stem
            binary = work / f"{top}.simv"
            try:
                comp = subprocess.run(
                    ["iverilog", "-g2012", "-s", top, "-o", str(binary),
                     *map(str, all_rtl), str(tb)],
                    cwd=work,
                    capture_output=True,
                    text=True,
                    timeout=args.timeout,
                )
                if comp.returncode:
                    failures.append((f"compile/{tb.name}", output(comp)))
                    print(f"COMPILE_FAIL {tb.name}", flush=True)
                    continue
                sim = subprocess.run(
                    ["vvp", str(binary)],
                    cwd=work,
                    capture_output=True,
                    text=True,
                    timeout=args.timeout,
                )
                log = output(sim)
                # Several existing TBs print FAIL and call $finish with exit code 0.
                if sim.returncode or re.search(r"\bFAIL(?:ED)?\b", log, re.IGNORECASE):
                    failures.append((f"sim/{tb.name}", log))
                    print(f"FAIL {tb.name}", flush=True)
                else:
                    tb_passed += 1
                    print(f"PASS {tb.name}", flush=True)
            except subprocess.TimeoutExpired:
                failures.append((f"timeout/{tb.name}", f"exceeded {args.timeout}s"))
                print(f"TIMEOUT {tb.name}", flush=True)

    print(f"\nsummary: quality_gate={passed}/{len(rtl)}, testbenches={tb_passed}/{len(tbs)}, failures={len(failures)}")
    for name, log in failures:
        print(f"\n--- {name} ---\n{log[-4000:]}")
    return 1 if failures else 0


if __name__ == "__main__":
    raise SystemExit(main())
