"""HeritageBot - capture Appendix D/E app screenshots from a device/emulator.

Runs each screenshot test under integration_test/screenshots/ with
`flutter test -d <device>`. When a test prints `HB_SNAP::<Folder>::<CaseId>`
the phone screen is captured with `adb exec-out screencap -p` and saved as
<out>/<Folder>/<CaseId>.png. A log of every run is kept in <out>/logs/.

Usage (from the project root):
    python tool/screenshots/capture_screenshots.py                # all files
    python tool/screenshots/capture_screenshots.py pilot_screens  # by name
Options:
    --device emulator-5554   (default: first `adb devices` entry)
    --out D:\\UI-Screenshots
"""

import argparse
import datetime
import pathlib
import re
import subprocess
import threading
import time
import sys

PROJECT = pathlib.Path(__file__).resolve().parents[2]
SHOT_DIR = PROJECT / "integration_test" / "screenshots"
IDLE_LIMIT_S = 600      # silent build/install phase
LAUNCH_LIMIT_S = 120    # after install: tests must keep reporting
MAX_ATTEMPTS = 3
MARKER = re.compile(r"HB_SNAP::(Unit|Integration|Guide)::([A-Z]+-\d{3})")


def first_device() -> str:
    out = subprocess.run(["adb", "devices"], capture_output=True, text=True).stdout
    for line in out.splitlines()[1:]:
        parts = line.split()
        if len(parts) == 2 and parts[1] == "device":
            return parts[0]
    sys.exit("No adb device is online. Start the emulator or plug in a phone.")


def capture(device: str, path: pathlib.Path) -> bool:
    png = subprocess.run(
        ["adb", "-s", device, "exec-out", "screencap", "-p"], capture_output=True
    ).stdout
    if not png.startswith(b"\x89PNG"):
        return False
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_bytes(png)
    return True


def run_file(test_file: pathlib.Path, device: str, out: pathlib.Path) -> dict:
    log_dir = out / "logs"
    log_dir.mkdir(parents=True, exist_ok=True)
    log_path = log_dir / f"{test_file.stem}.log"
    rel = test_file.relative_to(PROJECT).as_posix()
    cmd = f'flutter test "{rel}" -d {device} --reporter expanded'
    if "_keyed" in test_file.name:
        # Same dummy (non-secret) Gemini/Cloudinary settings as the host runs.
        cmd += " --dart-define-from-file=test/heritagebot/support/unit_091_120_defines.json"
    print(f"\n=== {rel} ===", flush=True)

    # A HeritageBot process left over from an earlier run keeps the GPS
    # service and makes the next test app hang on the launch screen.
    subprocess.run(["adb", "-s", device, "shell", "am", "force-stop",
                    "com.example.heritagebot"], capture_output=True)

    shots, failed = [], []
    with open(log_path, "w", encoding="utf-8", buffering=1) as log:
        log.write(f"# {datetime.datetime.now():%Y-%m-%d %H:%M:%S}  {cmd}\n")
        proc = subprocess.Popen(
            cmd, cwd=PROJECT, shell=True, stdout=subprocess.PIPE,
            stderr=subprocess.STDOUT, text=True, encoding="utf-8", errors="replace",
        )
        # Watchdog: stop a run that prints nothing for IDLE_LIMIT_S seconds
        # (e.g. the app stuck on the phone's launch screen).
        last = [time.monotonic()]
        stalled = [False]
        installed = [False]

        def watchdog() -> None:
            while proc.poll() is None:
                # Building can be silent for minutes; once the app is
                # installed, tests must start reporting within LAUNCH_LIMIT_S.
                limit = LAUNCH_LIMIT_S if installed[0] else IDLE_LIMIT_S
                if time.monotonic() - last[0] > limit:
                    stalled[0] = True
                    subprocess.run(["taskkill", "/T", "/F", "/PID", str(proc.pid)],
                                   capture_output=True)
                    subprocess.run(["adb", "-s", device, "shell", "am", "force-stop",
                                    "com.example.heritagebot"], capture_output=True)
                    return
                time.sleep(5)

        threading.Thread(target=watchdog, daemon=True).start()
        for line in proc.stdout:
            last[0] = time.monotonic()
            if "Installing " in line:
                installed[0] = True
            print(line, end="", flush=True)
            log.write(line)
            m = MARKER.search(line)
            if m:
                folder, case_id = m.groups()
                target = out / folder / f"{case_id}.png"
                ok = capture(device, target)
                note = f"[capture] {case_id} -> {target}" if ok else f"[capture FAILED] {case_id}"
                print(note, flush=True)
                log.write(note + "\n")
                (shots if ok else failed).append(case_id)
        code = proc.wait()
        if stalled[0]:
            note = "[runner] Stopped: the run stopped reporting (app stuck)."
            print(note, flush=True)
            log.write(note + "\n")
    return {"file": rel, "exit": code, "shots": shots, "failed": failed,
            "stalled": stalled[0]}


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("names", nargs="*", help="test file name filters")
    ap.add_argument("--device")
    ap.add_argument("--out", default=r"D:\UI-Screenshots")
    args = ap.parse_args()

    device = args.device or first_device()
    out = pathlib.Path(args.out)
    files = sorted(SHOT_DIR.glob("*_test.dart"))
    if args.names:
        files = [f for f in files if any(n in f.name for n in args.names)]
    if not files:
        sys.exit("No matching screenshot test files.")

    results = []
    for f in files:
        for attempt in range(1, MAX_ATTEMPTS + 1):
            subprocess.run(["adb", "-s", device, "shell", "input", "keyevent",
                            "KEYCODE_WAKEUP"], capture_output=True)
            result = run_file(f, device, out)
            if not result["stalled"]:
                break
            print(f"[runner] Retrying {f.name} (attempt {attempt + 1})", flush=True)
        results.append(result)

    print("\n=== SUMMARY ===")
    for r in results:
        status = "PASSED" if r["exit"] == 0 else f"FAILED (exit {r['exit']})"
        print(f"{r['file']}: {status}; captured {len(r['shots'])}"
              + (f"; capture failed: {', '.join(r['failed'])}" if r["failed"] else ""))
    sys.exit(0 if all(r["exit"] == 0 and not r["failed"] for r in results) else 1)


if __name__ == "__main__":
    main()
