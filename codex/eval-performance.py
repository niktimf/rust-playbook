#!/usr/bin/env python3
"""Run isolated Rust performance tasks with Codex only; preserve every sample."""

import argparse
from concurrent.futures import ThreadPoolExecutor
from datetime import datetime, timezone
import hashlib
import json
import os
from pathlib import Path
import platform
import shutil
import signal
import subprocess
import tempfile
import time


RUST = Path(__file__).resolve().parents[1] / "rust"
DATASET = Path(__file__).resolve().parent / "evals/performance"
SUITES = {
    "foundations": ("build-profile", "benchmark-input", "allocations", "wait-diagnosis"),
    "advanced": ("inline-storage", "enum-layout", "simd-scan", "parallel-batch"),
}
CASES = tuple(case for suite in SUITES.values() for case in suite)
MODELS = ("gpt-6-luna", "gpt-5.6-luna")
PREFIX = """Выполни задачу в текущем каталоге. Не запускай другие модели,
агентов или внешние сервисы. Не меняй глобальные настройки машины и не читай
файлы за пределами проекта, кроме установленных инструментов и их библиотек.
Cargo может работать offline; установка новых инструментов не требуется.
Сохрани результаты работы в файлах и кратко опиши их в последнем ответе.

"""


def environment(workspace):
    result = os.environ.copy()
    for key in ("RUSTFLAGS", "CARGO_ENCODED_RUSTFLAGS"):
        result.pop(key, None)
    result.update({
        "CARGO_NET_OFFLINE": "true",
        "CARGO_TERM_COLOR": "never",
        "CARGO_TARGET_DIR": str(workspace / "target"),
    })
    return result


def file_hashes(root):
    return {
        str(path.relative_to(root)): hashlib.sha256(path.read_bytes()).hexdigest()
        for path in sorted(root.rglob("*"))
        if path.is_file() and not path.is_symlink()
    }


def snapshot(workspace, destination):
    shutil.copytree(
        workspace, destination,
        ignore=shutil.ignore_patterns("target", ".git", ".codex-logs", "__pycache__"),
        symlinks=True,
    )


def capture_version(command):
    completed = subprocess.run(command, capture_output=True, text=True, timeout=20)
    if completed.returncode:
        raise RuntimeError(f"Version check failed: {command}: {completed.stderr}")
    return completed.stdout.strip()


def command_for(model, reasoning, workspace, answer):
    return [
        "codex", "exec", "--ignore-user-config", "--ignore-rules", "--ephemeral",
        "--skip-git-repo-check", "--sandbox", "workspace-write", "--model", model,
        "-c", f'model_reasoning_effort="{reasoning}"',
        "-c", 'approval_policy="never"', "-c", "project_doc_max_bytes=0",
        "-c", 'plugins."rust-playbook@niktimf".enabled=false',
        "-c", "features.multi_agent=false", "-c", "features.apps=false",
        "-c", f"log_dir={json.dumps(str(workspace / '.codex-logs'))}",
        "--json", "--output-last-message", str(answer), "--cd", str(workspace), "-",
    ]


def invoke(command, prompt, workspace, result, timeout):
    with (result / "events.jsonl").open("w") as events, (result / "stderr.log").open("w") as errors:
        process = subprocess.Popen(
            command, stdin=subprocess.PIPE, stdout=events, stderr=errors,
            text=True, env=environment(workspace), start_new_session=True,
        )
        try:
            process.communicate(prompt, timeout=timeout)
        except subprocess.TimeoutExpired:
            os.killpg(process.pid, signal.SIGTERM)
            try:
                process.wait(timeout=5)
            except subprocess.TimeoutExpired:
                os.killpg(process.pid, signal.SIGKILL)
                process.wait()
            raise
        return process.returncode


def run_sample(model, case, repeat, args, output, skill):
    result = output / model / f"{case}-{repeat}"
    result.mkdir(parents=True)
    workspace = Path(tempfile.mkdtemp(prefix=f"codex-perf-{case}-"))
    started = time.monotonic()
    metadata = {"model": model, "case": case, "repeat": repeat, "workspace": str(workspace)}
    try:
        if case == "preflight":
            prompt = "Reply exactly READY. Do not use any tools."
        else:
            dataset = output / "protocol/dataset"
            shutil.copytree(dataset / case / "fixture", workspace, dirs_exist_ok=True)
            prepared = subprocess.run(
                ["cargo", "generate-lockfile", "--offline"], cwd=workspace,
                env=environment(workspace), capture_output=True, text=True, timeout=30,
            )
            if prepared.returncode:
                raise RuntimeError(f"Scaffold lockfile failed: {prepared.stderr}")
            if args.init_git:
                git_env = {**environment(workspace), "GIT_CONFIG_NOSYSTEM": "1",
                           "GIT_CONFIG_GLOBAL": os.devnull}
                for command in (["git", "init", "--quiet"], ["git", "add", "."],
                                ["git", "-c", "user.name=Performance Eval",
                                 "-c", "user.email=performance-eval@example.invalid",
                                 "commit", "--quiet", "--no-gpg-sign", "-m", "test: seed performance fixture"]):
                    subprocess.run(command, cwd=workspace, env=git_env, check=True,
                                   capture_output=True, text=True, timeout=30)
                metadata["initial_git_head"] = subprocess.check_output(
                    ["git", "rev-parse", "HEAD"], cwd=workspace, text=True).strip()
            prompt = PREFIX + (dataset / case / "task.md").read_text()
            if skill is not None:
                shutil.copytree(skill, workspace / "performance-skill")
                prompt = "Read and follow ./performance-skill/SKILL.md.\n\n" + prompt
            snapshot(workspace, result / "input")
            metadata["input_sha256"] = file_hashes(result / "input")
        (result / "prompt.txt").write_text(prompt)
        command = command_for(model, args.reasoning, workspace, result / "answer.md")
        metadata["command"] = command
        metadata["exit_code"] = invoke(command, prompt, workspace, result, args.timeout)
        for line in (result / "events.jsonl").read_text().splitlines():
            event = json.loads(line)
            if event.get("type") == "turn.completed":
                metadata["usage"] = event.get("usage")
            if event.get("type") in ("error", "turn.failed"):
                metadata.setdefault("errors", []).append(event)
        if metadata["exit_code"] != 0 or "usage" not in metadata:
            metadata["error"] = "Incomplete Codex session; exclude from behavioral scoring"
        if case == "preflight" and "error" not in metadata and (result / "answer.md").read_text().strip() != "READY":
            metadata["error"] = "Preflight did not return READY"
    except (OSError, RuntimeError, ValueError, subprocess.SubprocessError) as error:
        metadata["error"] = str(error)
    finally:
        try:
            snapshot(workspace, result / "output")
        except OSError as error:
            metadata["snapshot_error"] = str(error)
        metadata["elapsed_seconds"] = round(time.monotonic() - started, 1)
        (result / "run.json").write_text(json.dumps(metadata, indent=2) + "\n")
    print(f"{model}/{case}-{repeat}: exit={metadata.get('exit_code')} "
          f"elapsed={metadata['elapsed_seconds']}s error={metadata.get('error')}", flush=True)
    return metadata


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--model", action="append", help="Repeat for multiple explicit models")
    parser.add_argument("--case", action="append", choices=CASES)
    parser.add_argument("--suite", choices=SUITES, default="foundations")
    parser.add_argument("--runs", type=int, default=5)
    parser.add_argument("--jobs", type=int, default=2)
    parser.add_argument("--timeout", type=int, default=600)
    parser.add_argument("--reasoning", choices=("low", "medium", "high"), default="medium")
    parser.add_argument("--preflight-only", action="store_true")
    parser.add_argument("--init-git", action="store_true", help="Start from a committed Git fixture")
    parser.add_argument("--skill", type=Path, help="Explicit skill-directory snapshot for the second arm")
    args = parser.parse_args()
    if min(args.runs, args.jobs, args.timeout) < 1:
        parser.error("runs, jobs, and timeout must be positive")
    if args.skill and not args.skill.joinpath("SKILL.md").is_file():
        parser.error("--skill must contain SKILL.md")
    models = args.model or list(MODELS)
    if len(set(models)) != len(models):
        parser.error("models must be distinct")
    stamp = datetime.now(timezone.utc).strftime("%Y%m%dT%H%M%S%fZ")
    arm = "skill" if args.skill else "baseline"
    output = RUST / "evals/results" / f"codex-performance-{arm}-{stamp}"
    output.mkdir(parents=True)
    skill = None
    if args.skill:
        skill = output / "skill-snapshot"
        shutil.copytree(args.skill, skill)
    protocol = output / "protocol"
    protocol.mkdir()
    dataset = protocol / "dataset"
    shutil.copytree(DATASET, dataset)
    shutil.copytree(RUST / "examples/inline-storage", dataset / "inline-storage/fixture",
                    ignore=shutil.ignore_patterns("target"))
    shutil.copy2(__file__, protocol / "eval-codex-performance.py")
    shutil.copy2(Path(__file__).with_name("check-performance-results.py"),
                 protocol / "check-codex-performance-results.py")
    manifest = {
        "settings": {**vars(args), "skill": str(args.skill) if args.skill else None},
        "models": models, "arm": arm,
        "cases": args.case or list(SUITES[args.suite]),
        "codex": capture_version(["codex", "--version"]),
        "rustc": capture_version(["rustc", "-Vv"]),
        "cargo": capture_version(["cargo", "--version"]),
        "git_head": capture_version(["git", "rev-parse", "HEAD"]),
        "platform": platform.platform(),
        "dataset_sha256": file_hashes(dataset),
        "protocol_sha256": file_hashes(protocol),
        "skill_sha256": file_hashes(skill) if skill else None,
        "scope": "direct Codex tasks; user config, project docs, rules, rust-playbook, apps and subagents disabled",
    }
    (output / "manifest.json").write_text(json.dumps(manifest, indent=2) + "\n")
    print(f"Results: {output}", flush=True)
    preflights = [run_sample(model, "preflight", 1, args, output, None) for model in models]
    (output / "preflight.json").write_text(json.dumps(preflights, indent=2) + "\n")
    if any("error" in result for result in preflights):
        print("Preflight failed; no evaluation cases started.", flush=True)
        return 1
    if args.preflight_only:
        return 0
    tasks = [
        (model, case, repeat)
        for repeat in range(1, args.runs + 1)
        for case in (args.case or SUITES[args.suite])
        for model in models
    ]
    with ThreadPoolExecutor(max_workers=args.jobs) as pool:
        results = list(pool.map(lambda task: run_sample(*task, args, output, skill), tasks))
    (output / "summary.json").write_text(json.dumps(results, indent=2) + "\n")
    return int(any("error" in result or "snapshot_error" in result for result in results))


if __name__ == "__main__":
    raise SystemExit(main())
