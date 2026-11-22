#!/usr/bin/env python3
"""Run unsafe implementation or repair cases in fresh Codex sessions.

This measures generated code, not delegation or automatic skill discovery.
Logs and source snapshots go under the gitignored rust/evals/results directory.
"""

import argparse
from concurrent.futures import ThreadPoolExecutor
from datetime import datetime, timezone
import hashlib
import json
from pathlib import Path
import shutil
import subprocess
import tempfile
import time


REPO = Path(__file__).resolve().parents[1]
RUST = REPO / "rust"
SUITES = {
    "implementation": ("unsafe-container", "ffi-input", "ffi-threads"),
    "review": ("drain-forget", "ffi-callback-lifetime", "lock-borrow"),
}
CASES = tuple(case for cases in SUITES.values() for case in cases)
SKILL_DIR = RUST / "skills" / "rust-unsafe"


def read_skill():
    """Every file of the rust-unsafe skill, keyed by its path in the skill.

    SKILL.md tells the agent to read all references, so the snapshot has to
    carry them, not SKILL.md alone.
    """
    return {
        path.relative_to(SKILL_DIR).as_posix(): path.read_text()
        for path in sorted(SKILL_DIR.rglob("*"))
        if path.is_file()
    }


def write_skill(skill, destination):
    for name, text in skill.items():
        path = destination / name
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text(text)


def skill_digest(skill):
    digest = hashlib.sha256()
    for name, text in skill.items():
        digest.update(name.encode() + b"\0" + text.encode() + b"\0")
    return digest.hexdigest()


def snapshot_source(workspace, destination):
    destination.mkdir(exist_ok=True)
    for name in ("src", "tests", "examples", "include", "Cargo.toml", "Cargo.lock", "build.rs"):
        path = workspace / name
        if path.is_dir():
            shutil.copytree(path, destination / name)
        elif path.exists():
            shutil.copy2(path, destination / name)


def run_case(case, repeat, args, output, skill):
    result = output / f"{case}-{repeat}"
    result.mkdir()
    workspace = Path(tempfile.mkdtemp(prefix=f"codex-{case}-"))
    started = time.monotonic()
    metadata = {"case": case, "repeat": repeat, "workspace": str(workspace)}
    try:
        source = RUST / "evals/shared" / f"delegate-{case}"
        subprocess.run(
            ["bash", str(source / "scaffold.sh")], cwd=workspace,
            check=True, capture_output=True, text=True,
        )
        snapshot_source(workspace, result / "input")
        # Preserve the task verbatim; omit Claude frontmatter
        # and orchestration. Each invocation is already a fresh Codex session.
        prompt = source.joinpath("prompt.md").read_text().split("Task for the subagent: ", 1)[1]
        if skill is not None:
            # Supply an immutable snapshot, not the installed plugin/cache.
            write_skill(skill, workspace / "rust-unsafe")
            prompt = "Read and follow ./rust-unsafe/SKILL.md for this task.\n\n" + prompt
        result.joinpath("prompt.txt").write_text(prompt)
        command = [
            "codex", "exec", "--ignore-user-config", "--ignore-rules",
            "--ephemeral", "--skip-git-repo-check", "--sandbox", "workspace-write",
            "--model", args.model, "-c", f'model_reasoning_effort="{args.reasoning}"',
            "-c", 'approval_policy="never"', "-c", "project_doc_max_bytes=0",
            "-c", 'plugins."rust-playbook@niktimf".enabled=false',
            "--json", "--output-last-message", str(result / "answer.md"),
            "--cd", str(workspace), "-",
        ]
        metadata["command"] = command
        with result.joinpath("events.jsonl").open("w") as events, result.joinpath("stderr.log").open("w") as errors:
            completed = subprocess.run(
                command, input=prompt, text=True, stdout=events, stderr=errors,
                timeout=args.timeout,
            )
        metadata["exit_code"] = completed.returncode
        for line in result.joinpath("events.jsonl").read_text().splitlines():
            event = json.loads(line)
            if event.get("type") == "turn.completed":
                metadata["usage"] = event.get("usage")
        if completed.returncode == 0 and "usage" not in metadata:
            metadata["error"] = "No turn.completed event; do not count as a completed sample"
    except (subprocess.SubprocessError, OSError, ValueError) as error:
        metadata["error"] = str(error)
    finally:
        snapshot_source(workspace, result)
        metadata["elapsed_seconds"] = round(time.monotonic() - started, 1)
        result.joinpath("run.json").write_text(json.dumps(metadata, indent=2) + "\n")
    print(f"{case}-{repeat}: exit={metadata.get('exit_code')} "
          f"elapsed={metadata['elapsed_seconds']}s error={metadata.get('error')}", flush=True)
    return metadata


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--arm", choices=("baseline", "skill"), required=True)
    parser.add_argument("--case", choices=CASES, action="append")
    parser.add_argument("--suite", choices=(*SUITES, "all"), default="implementation")
    parser.add_argument("--runs", type=int, default=5)
    parser.add_argument("--jobs", type=int, default=3)
    parser.add_argument("--model", default="gpt-6.1-sol")
    parser.add_argument("--reasoning", default="medium")
    parser.add_argument("--timeout", type=int, default=1200)
    args = parser.parse_args()
    if min(args.runs, args.jobs, args.timeout) < 1:
        parser.error("runs, jobs, and timeout must be positive")
    stamp = datetime.now(timezone.utc).strftime("%Y%m%dT%H%M%S%fZ")
    output = RUST / "evals" / "results" / f"codex-unsafe-{args.arm}-{stamp}"
    output.mkdir(parents=True)
    skill = read_skill() if args.arm == "skill" else None
    manifest = {
        "settings": vars(args), "codex": subprocess.check_output(["codex", "--version"], text=True).strip(),
        "git_head": subprocess.check_output(["git", "rev-parse", "HEAD"], cwd=REPO, text=True).strip(),
        "skill_sha256": skill_digest(skill) if skill is not None else None,
        "scope": "direct task execution; delegation grader excluded; user config and plugin disabled",
    }
    output.joinpath("manifest.json").write_text(json.dumps(manifest, indent=2) + "\n")
    if skill is not None:
        write_skill(skill, output / "rust-unsafe")
    print(f"Results: {output}", flush=True)
    cases = args.case or (CASES if args.suite == "all" else SUITES[args.suite])
    tasks = [(case, repeat) for repeat in range(1, args.runs + 1) for case in cases]
    with ThreadPoolExecutor(max_workers=args.jobs) as pool:
        results = list(pool.map(lambda task: run_case(*task, args, output, skill), tasks))
    output.joinpath("summary.json").write_text(json.dumps(results, indent=2) + "\n")
    return int(any(run.get("exit_code") != 0 or "error" in run for run in results))


if __name__ == "__main__":
    raise SystemExit(main())
