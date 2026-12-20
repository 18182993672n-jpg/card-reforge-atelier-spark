"""Import Spark, run its tests, and fail on script errors even when Godot exits 0."""
from pathlib import Path
import argparse
import os
import subprocess
import sys

ROOT = Path(__file__).resolve().parents[1]
LOGIC = "run marks temper forecast lantern migration loop trial movement fx campaign paths advice orders balance decisions handling oath lessons warnings drain journey".split()
WINDOW = "touch touch_marks touch_lantern touch_intro touch_oath touch_history duels backdrop surfaces atelier_motion".split()


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--godot", default=os.getenv("GODOT", "godot"))
    parser.add_argument("--window", action="store_true", help="also run graphical touch suites")
    parser.add_argument("--resolution", default="1200x540")
    args = parser.parse_args()
    failed = []
    suites = ["import", *LOGIC, *(WINDOW if args.window else [])]
    for name in suites:
        if name == "import":
            command = ["--headless", "--import"]
        else:
            mode = ["--audio-driver", "Dummy", "--resolution", args.resolution] if name in WINDOW else ["--headless", "--quit"]
            command = [*mode, "--script", f"res://tests/{name}.gd"]
        if name == "duels":
            command.extend(["--", "scan"])
        print(f"=== {name} ===", flush=True)
        try:
            proc = subprocess.run([args.godot, *command], cwd=ROOT, timeout=240,
                                  stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
                                  encoding="utf-8", errors="replace")
        except subprocess.TimeoutExpired:
            print("Timeout")
            failed.append(name)
            continue
        print(proc.stdout.strip(), flush=True)
        if proc.returncode or "ERROR:" in proc.stdout or "FAIL " in proc.stdout:
            failed.append(name)
    print(f"Passed {len(suites)-len(failed)}/{len(suites)} (including import)")
    if failed:
        sys.exit("Failed " + ", ".join(failed))


if __name__ == "__main__":
    main()
