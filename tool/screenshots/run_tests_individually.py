"""HeritageBot - run every unit/integration test file on its own and keep
the real terminal output (evidence for the Appendix D/E "Test Result" figures).

For each test file it runs exactly:
    flutter test --reporter expanded <file>
and saves the command, output, exit code and run date to
    <out>/logs/test-runs/<CASE-xxx|INT-xxx>.json
A summary is written to <out>/logs/test-runs/summary.txt.

Usage (from the project root):
    python tool/screenshots/run_tests_individually.py              # all 160
    python tool/screenshots/run_tests_individually.py CASE-001 INT-001
    python tool/screenshots/run_tests_individually.py --skip-existing
"""

import argparse
import datetime
import json
import pathlib
import re
import subprocess
import sys

PROJECT = pathlib.Path(__file__).resolve().parents[2]
UNIT = PROJECT / "test" / "heritagebot" / "unit"
INTEG = PROJECT / "test" / "heritagebot" / "integration"
# Dummy (non-secret) test values: fake Gemini key and Cloudinary names.
DEFINES = "test/heritagebot/support/unit_091_120_defines.json"


TIMEOUT_S = 300


def run(cmd: str) -> tuple[int, str]:
    """Run [cmd]; a run longer than TIMEOUT_S is stopped and reported."""
    proc = subprocess.Popen(
        cmd, cwd=PROJECT, shell=True, stdout=subprocess.PIPE,
        stderr=subprocess.STDOUT, text=True, encoding="utf-8", errors="replace",
    )
    try:
        out, _ = proc.communicate(timeout=TIMEOUT_S)
        return proc.returncode, out or ""
    except subprocess.TimeoutExpired:
        subprocess.run(["taskkill", "/T", "/F", "/PID", str(proc.pid)],
                       capture_output=True)
        out, _ = proc.communicate()
        return -1, (out or "") + f"\n[runner] Stopped: no result after {TIMEOUT_S} s.\n"


def case_files() -> list[tuple[str, pathlib.Path]]:
    files = []
    for f in sorted(UNIT.glob("case_*_test.dart")):
        files.append((f"CASE-{re.search(r'case_(\d+)', f.name).group(1)}", f))
    for f in sorted(INTEG.glob("int_*_test.dart")):
        files.append((f"INT-{re.search(r'int_(\d+)', f.name).group(1)}", f))
    return files


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("ids", nargs="*")
    ap.add_argument("--out", default=r"D:\UI-Screenshots")
    ap.add_argument("--skip-existing", action="store_true")
    args = ap.parse_args()

    out_dir = pathlib.Path(args.out) / "logs" / "test-runs"
    out_dir.mkdir(parents=True, exist_ok=True)

    todo = case_files()
    if args.ids:
        todo = [t for t in todo if t[0] in args.ids]

    for case_id, path in todo:
        target = out_dir / f"{case_id}.json"
        if args.skip_existing and target.exists():
            continue
        rel = path.relative_to(PROJECT).as_posix()
        cmd = f"flutter test --reporter expanded {rel}"
        started = datetime.datetime.now()
        code, output = run(cmd)
        # Some tests need dummy compile-time settings (fake Gemini key /
        # Cloudinary names). Only tests that do not pass without them are
        # re-run with them, because e.g. CASE-034 checks behaviour when the
        # key is MISSING. The recorded command is the one actually used.
        if "All tests passed!" not in output:
            cmd = f"flutter test --reporter expanded --dart-define-from-file={DEFINES} {rel}"
            started = datetime.datetime.now()
            code, output = run(cmd)
        record = {
            "case_id": case_id,
            "file": rel,
            "command": cmd,
            "cwd": str(PROJECT),
            "exit_code": code,
            "passed": code == 0 and "All tests passed!" in output,
            "started": started.isoformat(timespec="seconds"),
            "seconds": round((datetime.datetime.now() - started).total_seconds(), 1),
            "output": output,
        }
        target.write_text(json.dumps(record, indent=2), encoding="utf-8")
        status = "PASSED" if record["passed"] else f"FAILED (exit {code})"
        print(f"{case_id}: {status} in {record['seconds']}s", flush=True)

    records = [json.loads(p.read_text(encoding="utf-8"))
               for p in sorted(out_dir.glob("*-*.json"))]
    passed = [r for r in records if r["passed"]]
    failed = [r for r in records if not r["passed"]]
    lines = [f"Runs recorded: {len(records)}  Passed: {len(passed)}  Failed: {len(failed)}"]
    lines += [f"FAILED: {r['case_id']} ({r['file']})" for r in failed]
    (out_dir / "summary.txt").write_text("\n".join(lines) + "\n", encoding="utf-8")
    print("\n".join(lines))
    sys.exit(0 if not failed else 1)


if __name__ == "__main__":
    main()
