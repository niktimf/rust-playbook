#!/usr/bin/env python3
"""Check saved Codex answers without editing them or feeding results back.

Use --miri for Rust memory checks, including hidden probes kept outside the
model's scaffold. Native stubs model the specified callback protocol, not C.
"""

import argparse
import json
import os
from pathlib import Path
import shutil
import subprocess
import tempfile


RUST = Path(__file__).resolve().parents[1] / "rust"


def check_run(result, miri):
    run = json.loads(result.joinpath("run.json").read_text())
    if run.get("exit_code") != 0 or "error" in run:
        return False
    work = Path(tempfile.mkdtemp(prefix="unsafe-answer-check-"))
    for name in ("src", "tests", "examples", "include", "Cargo.toml", "Cargo.lock", "build.rs"):
        source = result / name
        if source.is_dir():
            shutil.copytree(source, work / name)
        elif source.exists():
            shutil.copy2(source, work / name)
    probes = RUST / "evals/shared" / f"delegate-{run['case']}" / "probes"
    for source in probes.glob("*.rs"):
        tests = work / "tests"
        tests.mkdir(exist_ok=True)
        target = tests / f"playbook_{source.name}"
        if target.exists():
            raise ValueError(f"Probe would overwrite a generated test: {target}")
        shutil.copy2(source, target)
    # The old handle case has neither a native library nor stubs to link.
    command = ["cargo"]
    if miri and run["case"] != "ffi-threads":
        command += ["+nightly", "miri", "test"]
    else:
        command += ["check" if run["case"] == "ffi-threads" else "test"]
    command += ["--offline", "--manifest-path", str(work / "Cargo.toml")]
    environment = os.environ.copy()
    # Forgetting a drain may legitimately leak unreturned values.
    environment["MIRIFLAGS"] = environment.get("MIRIFLAGS", "") + " -Zmiri-ignore-leaks"
    label = "miri" if "miri" in command else "cargo"
    metadata = {"command": command, "workspace": str(work)}
    try:
        checked = subprocess.run(command, capture_output=True, text=True, env=environment, timeout=300)
        result.joinpath(f"{label}-validation.log").write_text(checked.stdout + checked.stderr)
        metadata["exit_code"] = checked.returncode
    except (subprocess.SubprocessError, OSError) as error:
        metadata["error"] = str(error)
    result.joinpath(f"{label}-validation.json").write_text(json.dumps(metadata, indent=2) + "\n")
    print(f"{result.name}: {label} exit={metadata.get('exit_code')} error={metadata.get('error')}", flush=True)
    return metadata.get("exit_code") == 0 and "error" not in metadata


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("results", type=Path)
    parser.add_argument("--miri", action="store_true")
    args = parser.parse_args()
    runs = sorted(path.parent for path in args.results.glob("*/run.json"))
    if not runs:
        parser.error("No completed run metadata found")
    outcomes = [check_run(result, args.miri) for result in runs]
    return int(not all(outcomes))


if __name__ == "__main__":
    raise SystemExit(main())
