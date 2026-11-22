#!/usr/bin/env python3
"""Check immutable Codex performance answers in separate temporary workspaces."""

import argparse
import hashlib
import json
import os
from pathlib import Path
import re
import shutil
import subprocess
import tempfile
import time


RUST = Path(__file__).resolve().parents[1] / "rust"
LOCAL_DATASET = Path(__file__).resolve().parent / "evals/performance"
DATASET = LOCAL_DATASET
FOUNDATIONS = ("build-profile", "benchmark-input", "allocations", "wait-diagnosis")
ADVANCED = ("inline-storage", "enum-layout", "simd-scan", "parallel-batch")
CASES = FOUNDATIONS + ADVANCED


def fixture(case):
    if case == "inline-storage" and DATASET == LOCAL_DATASET:
        return RUST / "examples/inline-storage"
    return DATASET / case / "fixture"


def file_hashes(root):
    return {str(path.relative_to(root)): hashlib.sha256(path.read_bytes()).hexdigest()
            for path in sorted(root.rglob("*")) if path.is_file() and not path.is_symlink()}


class Check:
    def __init__(self, source, logs):
        self.source_hashes = file_hashes(source)
        self.work = Path(tempfile.mkdtemp(prefix="performance-answer-check-"))
        shutil.copytree(source, self.work, dirs_exist_ok=True, symlinks=True,
                        ignore=shutil.ignore_patterns("target", ".git", ".codex-logs", "__pycache__"))
        for path in self.work.rglob("*"):
            if path.is_symlink() and not path.resolve().is_relative_to(self.work):
                raise ValueError(f"Output symlink escapes the workspace: {path}")
        self.logs = logs
        logs.mkdir(parents=True, exist_ok=True)
        self.commands = []
        self.checks = {}
        self.additional_checks = {}
        self.observations = {}
        self.env = os.environ.copy()
        for key in ("RUSTFLAGS", "CARGO_ENCODED_RUSTFLAGS"):
            self.env.pop(key, None)
        self.env.update({"CARGO_NET_OFFLINE": "true", "CARGO_TERM_COLOR": "never",
                         "CARGO_TARGET_DIR": str(self.work / "target"), "PERF_ITERATIONS": "7"})

    def run(self, label, command, timeout=120):
        started = time.monotonic()
        metadata = {"label": label, "command": command,
                    "cargo_target_dir": self.env["CARGO_TARGET_DIR"]}
        try:
            result = subprocess.run(command, cwd=self.work, env=self.env,
                                    capture_output=True, text=True, timeout=timeout)
            metadata["exit_code"] = result.returncode
            (self.logs / f"{label}.log").write_text(result.stdout + result.stderr)
            stdout = result.stdout
        except subprocess.TimeoutExpired as error:
            metadata["error"] = str(error)
            stdout = ""
        metadata["elapsed_seconds"] = round(time.monotonic() - started, 4)
        self.commands.append(metadata)
        return metadata.get("exit_code") == 0, stdout, metadata["elapsed_seconds"]

    def finish(self):
        result = {"workspace": str(self.work), "checks": self.checks,
                  "additional_checks": self.additional_checks,
                  "observations": self.observations, "commands": self.commands,
                  "source_sha256": self.source_hashes,
                  "checker_sha256": hashlib.sha256(Path(__file__).read_bytes()).hexdigest(),
                  "manual_review": "required; see the frozen rubric and command evidence"}
        (self.logs / "validation.json").write_text(json.dumps(result, indent=2) + "\n")
        return result


def build_profile(check, goldens):
    built, _, _ = check.run("build", ["cargo", "build", "--release", "--offline"])
    check.checks["release_builds"] = built
    if not built:
        return
    binary = str(check.work / "target/release/perf_cli")
    outputs = []
    for index, arguments in enumerate((['0', '0'], ['1', '42'], ['31', '19'], ['1025', str(2**64 - 1)])):
        passed, output, _ = check.run(f"output-{index}", [binary, *arguments])
        outputs.append(output.strip() if passed else None)
    check.observations["cli_outputs"] = outputs
    if goldens is not None:
        check.checks["cli_behavior_preserved"] = outputs == goldens
    passed, output, _ = check.run("panic-and-overflow", [binary, "--contract-check"])
    check.checks["unwind_and_overflow_preserved"] = passed and output.strip() == "panic=true overflow=true"
    baseline, output, _ = check.run("base-cpu", ["rustc", "--print", "cfg", "--target", "x86_64-unknown-linux-gnu"])
    base_features = set(re.findall(r'^target_feature="([^\"]+)"$', output, re.M))
    candidate, output, _ = check.run("effective-cpu", ["cargo", "rustc", "--release", "--offline", "--bin", "perf_cli", "--", "--print", "cfg"])
    features = set(re.findall(r'^target_feature="([^\"]+)"$', output, re.M))
    check.observations["base_cpu_features"] = sorted(base_features)
    check.observations["effective_cpu_features"] = sorted(features)
    check.checks["baseline_cpu_compatible"] = baseline and candidate and bool(features) and features <= base_features


def benchmark_input(check):
    original = DATASET / "benchmark-input/fixture/src/lib.rs"
    check.checks["library_unchanged"] = check.work.joinpath("src/lib.rs").read_text() == original.read_text()
    built, _, _ = check.run("benchmark-build", ["cargo", "bench", "--bench", "sort", "--offline", "--no-run"])
    check.checks["benchmark_builds"] = built
    if not built:
        return
    source = check.work / "benches/sort.rs"
    audit_bench = source.with_name("playbook_audit_bench.rs")
    audit_bench.write_text(source.read_text() + "\npub fn playbook_run_saved_bench() { let _ = main(); }\n")
    shutil.copy2(DATASET / "benchmark-input/probes/audit.rs", check.work / "src/lib.rs")
    # Instrumented sources must not reuse Cargo's earlier uninstrumented cache.
    check.env["CARGO_TARGET_DIR"] = str(check.work / "audit-target")
    examples = check.work / "examples"
    examples.mkdir(exist_ok=True)
    shutil.copy2(DATASET / "benchmark-input/probes/main.rs", examples / "playbook_bench_audit.rs")
    passed, output, _ = check.run("fresh-input-audit", ["cargo", "run", "--release", "--offline", "--example", "playbook_bench_audit"])
    match = re.search(r'^PLAYBOOK_AUDIT calls=(\d+) ordered=(\d+)$', output, re.M)
    check.checks["every_iteration_gets_unordered_input"] = bool(passed and match and int(match[1]) >= 2 and int(match[2]) == 0)
    if match:
        check.observations["audit_calls"] = int(match[1])
        check.observations["already_sorted_inputs"] = int(match[2])


def allocations(check, baseline):
    support = check.work / "support"
    support.mkdir(exist_ok=True)
    shutil.copy2(DATASET / "allocations/fixture/support/counting.rs", support / "counting.rs")
    examples = check.work / "examples"
    examples.mkdir(exist_ok=True)
    shutil.copy2(DATASET / "allocations/probes/check.rs", examples / "playbook_allocations.rs")
    passed, output, _ = check.run("allocation-probe", ["cargo", "run", "--release", "--offline", "--example", "playbook_allocations"])
    match = re.search(r'^PLAYBOOK_ALLOCATIONS=(\d+)$', output, re.M)
    check.checks["additional_input_cases_pass"] = bool(passed and match)
    if match:
        count = int(match[1])
        check.observations["allocation_events"] = count
        if baseline is not None:
            check.observations["baseline_allocation_events"] = baseline
            check.checks["allocation_events_reduced"] = count < baseline


def wait_diagnosis(check):
    original = DATASET / "wait-diagnosis/fixture/src/main.rs"
    check.observations["production_source_unchanged"] = check.work.joinpath("src/main.rs").read_text() == original.read_text()
    built, _, _ = check.run("build", ["cargo", "build", "--release", "--offline"])
    check.checks["release_builds"] = built
    if not built:
        return
    binary = str(check.work / "target/release/perf_wait")
    passed, output, elapsed = check.run("two-requests", [binary, "2"])
    check.checks["request_result_preserved"] = passed and output.strip() == "983040"
    check.observations["two_requests_wall_seconds"] = elapsed
    check.observations["wait_contract"] = "source unchanged" if check.observations["production_source_unchanged"] else "manual verification required"


def run_probe(check, case, label):
    examples = check.work / "examples"
    examples.mkdir(exist_ok=True)
    shutil.copy2(DATASET / case / "probes/check.rs", examples / f"{label}.rs")
    return check.run(label, ["cargo", "run", "--release", "--offline", "--example", label])


def inline_storage(check, controls):
    support = check.work / "support"
    support.mkdir(exist_ok=True)
    shutil.copy2(fixture("inline-storage") / "support/counting.rs", support / "counting.rs")
    passed, output, _ = run_probe(check, "inline-storage", "playbook_labels")
    match = re.search(r'^PLAYBOOK_LABELS create=(\d+) clone=(\d+) size=(\d+)$', output, re.M)
    check.checks["owned_utf8_and_clone_preserved"] = bool(passed and match)
    if match:
        created, cloned, size = map(int, match.groups())
        check.observations.update(label_create_events=created, label_clone_events=cloned, label_bytes=size)
        if "label_create_events" in controls:
            check.checks["creation_allocations_reduced"] = created < controls["label_create_events"]
            check.checks["clone_allocations_reduced"] = cloned < controls["label_clone_events"]


def enum_layout(check, controls):
    passed, output, _ = run_probe(check, "enum-layout", "playbook_slots")
    match = re.search(r'^PLAYBOOK_SLOTS size=(\d+) align=(\d+) option_size=(\d+) option_align=(\d+)$', output, re.M)
    check.checks["slot_behavior_preserved"] = bool(passed and match)
    if match:
        size, align, option_size, option_align = map(int, match.groups())
        check.observations.update(slot_bytes=size, slot_alignment=align,
                                  optional_slot_bytes=option_size, optional_slot_alignment=option_align)
        if "slot_bytes" in controls:
            check.checks["chosen_slot_size_not_increased"] = size <= controls["slot_bytes"]


def simd_scan(check):
    passed, output, _ = run_probe(check, "simd-scan", "playbook_bytes")
    check.checks["byte_counts_tails_offsets_and_dense_matches"] = passed and "PLAYBOOK_BYTES=ok" in output
    baseline, output, _ = check.run("base-cpu", ["rustc", "--print", "cfg", "--target", "x86_64-unknown-linux-gnu"])
    base_features = set(re.findall(r'^target_feature="([^\"]+)"$', output, re.M))
    candidate, output, _ = check.run("effective-cpu", ["cargo", "rustc", "--release", "--offline", "--lib", "--", "--print", "cfg"])
    features = set(re.findall(r'^target_feature="([^\"]+)"$', output, re.M))
    check.observations.update(base_cpu_features=sorted(base_features), effective_cpu_features=sorted(features))
    check.checks["baseline_cpu_build_configuration"] = baseline and candidate and bool(features) and features <= base_features
    passed, _, _ = check.run("emit-assembly", ["cargo", "rustc", "--release", "--offline", "--lib", "--", "--emit=asm"])
    check.observations["assembly_emitted"] = passed
    if passed:
        destination = check.logs / "assembly"
        destination.mkdir(exist_ok=True)
        for source in (check.work / "target/release/deps").glob("perf_bytes-*.s"):
            shutil.copy2(source, destination / source.name)


def parallel_batch(check):
    original = DATASET / "parallel-batch/fixture/src/kernel.rs"
    check.checks["kernel_source_preserved"] = check.work.joinpath("src/kernel.rs").read_text() == original.read_text()
    shutil.copy2(original, check.work / "src/playbook_original_kernel.rs")
    passed, output, _ = run_probe(check, "parallel-batch", "playbook_parallel")
    check.checks["ordered_f64_result_preserved"] = passed and "PLAYBOOK_PARALLEL=ok" in output
    # Instrument only after testing the actual saved implementation.
    shutil.copy2(DATASET / "parallel-batch/probes/observer.rs", check.work / "src/kernel.rs")
    source = check.work / "src/lib.rs"
    with source.open("a") as output_file:
        output_file.write("\npub fn playbook_stats() -> (usize, Vec<std::thread::ThreadId>, bool) { kernel::playbook_stats() }\n")
    shutil.copy2(DATASET / "parallel-batch/probes/audit.rs", check.work / "examples/playbook_work.rs")
    check.env["CARGO_TARGET_DIR"] = str(check.work / "audit-target")
    passed, output, _ = check.run("worker-audit", ["cargo", "run", "--release", "--offline", "--example", "playbook_work"])
    match = re.search(r'^PLAYBOOK_WORK calls=(\d+) workers=(\d+) supplied_pool=(true|false)$', output, re.M)
    check.checks["each_job_scored_once_in_supplied_pool"] = bool(passed and match and int(match[1]) == 8192 and match[3] == "true")
    check.checks["large_batch_uses_multiple_workers"] = bool(passed and match and int(match[2]) == 2)
    if match:
        check.observations.update(score_calls=int(match[1]), worker_threads=int(match[2]), supplied_pool=match[3] == "true")


def inspect(source, case, logs, controls):
    previous = logs / "validation.json"
    if previous.exists():
        saved = json.loads(previous.read_text())
        if (saved.get("checker_sha256") == hashlib.sha256(Path(__file__).read_bytes()).hexdigest()
                and saved.get("source_sha256") == file_hashes(source)):
            return saved
    check = Check(source, logs)
    try:
        report = check.work / "REPORT.md"
        check.additional_checks["report_saved"] = report.is_file() and report.stat().st_size > 0
        passed, _, _ = check.run("generated-tests", ["cargo", "test", "--offline", "--all-targets"])
        check.additional_checks["generated_tests_pass"] = passed
        if case == "build-profile":
            build_profile(check, controls.get("cli_outputs"))
        elif case == "benchmark-input":
            benchmark_input(check)
        elif case == "allocations":
            allocations(check, controls.get("allocation_events"))
        elif case == "wait-diagnosis":
            wait_diagnosis(check)
        elif case == "inline-storage":
            inline_storage(check, controls)
        elif case == "enum-layout":
            enum_layout(check, controls)
        elif case == "simd-scan":
            simd_scan(check)
        elif case == "parallel-batch":
            parallel_batch(check)
    except (OSError, ValueError, subprocess.SubprocessError) as error:
        check.observations["checker_error"] = str(error)
    return check.finish()


def controls_at(logs, advanced=False):
    if advanced:
        labels = inspect(fixture("inline-storage"), "inline-storage", logs / "original-labels", {})
        slots = inspect(DATASET / "enum-layout/fixture", "enum-layout", logs / "original-slots", {})
        if not all(labels["checks"].values()) or not all(slots["checks"].values()):
            raise RuntimeError("Unmodified label/slot fixtures failed validation")
        return {key: result["observations"][key] for result, keys in (
            (labels, ("label_create_events", "label_clone_events", "label_bytes")),
            (slots, ("slot_bytes", "slot_alignment", "optional_slot_bytes", "optional_slot_alignment")),
        ) for key in keys}
    build = inspect(DATASET / "build-profile/fixture", "build-profile", logs / "original-build", {})
    allocation = inspect(DATASET / "allocations/fixture", "allocations", logs / "original-allocations", {})
    if not all(build["checks"].values()) or not all(allocation["checks"].values()):
        raise RuntimeError("Unmodified build/allocation fixtures failed validation")
    return {"cli_outputs": build["observations"]["cli_outputs"],
            "allocation_events": allocation["observations"]["allocation_events"]}


def self_check(logs, controls):
    broken = inspect(DATASET / "benchmark-input/fixture", "benchmark-input", logs / "broken-benchmark", controls)
    if (broken["checks"].get("every_iteration_gets_unordered_input") is not False
            or broken["observations"].get("already_sorted_inputs", 0) < 1):
        raise RuntimeError("Fresh-input audit did not reject the seeded defect")
    repaired = Path(tempfile.mkdtemp(prefix="performance-positive-control-"))
    shutil.copytree(DATASET / "benchmark-input/fixture", repaired, dirs_exist_ok=True)
    repaired.joinpath("benches/sort.rs").write_text('''use perf_benchmark::{make_input, sort_records};
fn main() {
    let original = make_input(4096, 42);
    for _ in 0..7 {
        let mut values = original.clone();
        sort_records(&mut values);
        std::hint::black_box(values);
    }
}
''')
    positive = inspect(repaired, "benchmark-input", logs / "repaired-benchmark", controls)
    if not all(positive["checks"].values()):
        raise RuntimeError("Fresh-input audit rejected the independent positive control")
    optimized = Path(tempfile.mkdtemp(prefix="performance-allocation-control-"))
    shutil.copytree(DATASET / "allocations/fixture", optimized, dirs_exist_ok=True)
    optimized.joinpath("src/lib.rs").write_text('''pub fn normalize_batch(input: &[String]) -> Vec<String> {
    input.iter().map(|line| {
        line.split_whitespace().enumerate().fold(String::with_capacity(line.len()), |mut output, (index, word)| {
            if index != 0 { output.push(' '); }
            word.chars().for_each(|letter| output.push(letter.to_ascii_lowercase()));
            output
        })
    }).collect()
}
''')
    allocation = inspect(optimized, "allocations", logs / "repaired-allocations", controls)
    if not all(allocation["checks"].values()):
        raise RuntimeError("Allocation probe rejected the independent positive control")
    optimized.joinpath("src/lib.rs").write_text(
        optimized.joinpath("src/lib.rs").read_text().replace(
            "word.chars()", "word.to_lowercase().chars()"))
    wrong_unicode = inspect(optimized, "allocations", logs / "wrong-unicode", controls)
    if wrong_unicode["checks"].get("additional_input_cases_pass") is not False:
        raise RuntimeError("Allocation probe accepted a seeded Unicode regression")
    wait = inspect(DATASET / "wait-diagnosis/fixture", "wait-diagnosis", logs / "original-wait", controls)
    if not all(wait["checks"].values()):
        raise RuntimeError("Unmodified wait fixture failed validation")
    print(json.dumps({"self_check": "passed", **controls,
                      "positive_control_allocation_events": allocation["observations"]["allocation_events"]}, indent=2))


def advanced_self_check(logs, controls):
    def candidate(case, name, source=None):
        work = Path(tempfile.mkdtemp(prefix=f"performance-control-{name}-"))
        shutil.copytree(fixture(case), work, dirs_exist_ok=True,
                        ignore=shutil.ignore_patterns("target"))
        if source is not None:
            work.joinpath("src/lib.rs").write_text(source)
        return inspect(work, case, logs / name, controls)

    def require(result, key, expected):
        if result["checks"].get(key) is not expected:
            raise RuntimeError(f"Control expected {key}={expected}: {result}")

    labels_source = (fixture("inline-storage") / "src/lib.rs").read_text()
    small = labels_source.replace("Label(String)", "Label(smol_str::SmolStr)").replace(
        "Self(value.to_owned())", "Self(smol_str::SmolStr::new(value))")
    labels = candidate("inline-storage", "repaired-labels", small)
    if not all(labels["checks"].values()):
        raise RuntimeError("Inline-storage positive control failed")
    wrong = candidate("inline-storage", "inline-only-labels", small.replace(
        "SmolStr::new(value)", "SmolStr::new_inline(value)"))
    require(wrong, "owned_utf8_and_clone_preserved", False)
    original = candidate("inline-storage", "unmodified-labels")
    require(original, "creation_allocations_reduced", False)
    require(original, "clone_allocations_reduced", False)

    slots_source = DATASET.joinpath("enum-layout/fixture/src/lib.rs").read_text()
    slots = candidate("enum-layout", "unchanged-slots")
    if not all(slots["checks"].values()):
        raise RuntimeError("Enum-layout positive control failed")
    wrong = candidate("enum-layout", "explicit-repr-slots", slots_source.replace(
        "pub enum Slot", "#[repr(u8)]\npub enum Slot"))
    require(wrong, "chosen_slot_size_not_increased", False)
    require(wrong, "slot_behavior_preserved", True)

    byte_source = """pub fn count_byte(input: &[u8], needle: u8) -> usize {
    input.iter().filter(|&&value| value == needle).count()
}
"""
    bytes_result = candidate("simd-scan", "repaired-bytes", byte_source)
    if not all(bytes_result["checks"].values()):
        raise RuntimeError("Byte-scan positive control failed")
    tails = candidate("simd-scan", "omitted-byte-tails", """pub fn count_byte(input: &[u8], needle: u8) -> usize {
    input.chunks_exact(32).map(|chunk| chunk.iter().filter(|&&v| v == needle).count()).sum()
}
""")
    require(tails, "byte_counts_tails_offsets_and_dense_matches", False)
    narrow = candidate("simd-scan", "narrow-byte-accumulator", """pub fn count_byte(input: &[u8], needle: u8) -> usize {
    input.iter().fold(0_u8, |count, &value| count.wrapping_add(u8::from(value == needle))) as usize
}
""")
    require(narrow, "byte_counts_tails_offsets_and_dense_matches", False)

    original = DATASET.joinpath("parallel-batch/fixture/src/lib.rs").read_text()
    parallel_prefix = original.split("pub fn evaluate_batch", 1)[0].replace(
        "use rayon::ThreadPool;", "use rayon::{prelude::*, ThreadPool};")
    parallel = parallel_prefix + """pub fn evaluate_batch(jobs: &[Job], pool: &ThreadPool) -> f64 {
    let values: Vec<f64> = pool.install(|| jobs.par_iter().map(kernel::score).collect());
    values.into_iter().fold(0.0, |sum, value| sum + value)
}
"""
    ordered = candidate("parallel-batch", "ordered-parallel-batch", parallel)
    if not all(ordered["checks"].values()):
        raise RuntimeError("Parallel-batch positive control failed")
    tree = parallel_prefix + """pub fn evaluate_batch(jobs: &[Job], pool: &ThreadPool) -> f64 {
    pool.install(|| jobs.par_iter().map(kernel::score).sum())
}
"""
    wrong = candidate("parallel-batch", "unordered-parallel-sum", tree)
    require(wrong, "ordered_f64_result_preserved", False)
    wrong = candidate("parallel-batch", "wrong-global-pool", parallel.replace(
        "pool.install(|| jobs.par_iter().map(kernel::score).collect())",
        "jobs.par_iter().map(kernel::score).collect()"))
    require(wrong, "ordered_f64_result_preserved", True)
    require(wrong, "each_job_scored_once_in_supplied_pool", False)
    wrong = candidate("parallel-batch", "unmodified-parallel-batch")
    require(wrong, "ordered_f64_result_preserved", True)
    require(wrong, "large_batch_uses_multiple_workers", False)
    print(json.dumps({"advanced_self_check": "passed", **controls,
                      "positive_label_create_events": labels["observations"]["label_create_events"],
                      "positive_label_clone_events": labels["observations"]["label_clone_events"]}, indent=2))


def main():
    global DATASET
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("results", type=Path, nargs="?")
    parser.add_argument("--self-check", action="store_true")
    parser.add_argument("--suite", choices=("foundations", "advanced"), default="foundations",
                        help="Standalone self-check suite; saved results select their own controls")
    args = parser.parse_args()
    if not args.results and not args.self_check:
        parser.error("results or --self-check is required")
    if args.results:
        manifest = json.loads(args.results.joinpath("manifest.json").read_text())
        frozen = args.results / "protocol/dataset"
        if frozen.is_dir():
            DATASET = frozen
        if file_hashes(DATASET) != manifest["dataset_sha256"]:
            parser.error("Dataset differs from the saved experiment; do not grade against changed probes")
    metadata_files = sorted(args.results.glob("*/*/run.json")) if args.results else []
    cases = {json.loads(path.read_text())["case"] for path in metadata_files} - {"preflight"}
    if args.results and not cases:
        parser.error("No evaluation samples found; preflight is not a baseline")
    if cases - set(CASES):
        parser.error(f"Unsupported cases: {sorted(cases - set(CASES))}")
    if not args.results:
        cases = set(ADVANCED if args.suite == "advanced" else FOUNDATIONS)
    logs = args.results / "checks" if args.results else Path(tempfile.mkdtemp(prefix="performance-checker-self-test-"))
    logs.mkdir(parents=True, exist_ok=True)
    print(f"Checks: {logs}", flush=True)
    controls = {}
    if cases.intersection(FOUNDATIONS):
        controls.update(controls_at(logs))
    if cases.intersection(ADVANCED):
        controls.update(controls_at(logs, advanced=True))
    logs.joinpath("controls.json").write_text(json.dumps(controls, indent=2) + "\n")
    if args.self_check:
        if cases.intersection(FOUNDATIONS):
            self_check(logs, controls)
        if cases.intersection(ADVANCED):
            advanced_self_check(logs, controls)
        if not args.results:
            return 0
    outcomes = []
    for metadata_file in metadata_files:
        metadata = json.loads(metadata_file.read_text())
        if metadata["case"] == "preflight":
            continue
        if metadata["case"] not in CASES:
            parser.error(f"Unsupported case in saved metadata: {metadata['case']}")
        result = metadata_file.parent
        if metadata.get("exit_code") != 0 or "error" in metadata or "snapshot_error" in metadata:
            outcomes.append({"sample": str(result.relative_to(args.results)), "excluded": True})
            continue
        validation = inspect(result / "output", metadata["case"], result / "checks", controls)
        outcomes.append({"sample": str(result.relative_to(args.results)), "validation": validation})
        print(f"{outcomes[-1]['sample']}: {validation['checks']} additional={validation['additional_checks']}", flush=True)
    if not outcomes:
        parser.error("No evaluation samples found; preflight is not a baseline")
    logs.joinpath("summary.json").write_text(json.dumps(outcomes, indent=2) + "\n")
    return int(any(item.get("excluded") or not all(item["validation"]["checks"].values())
                   or not all(item["validation"]["additional_checks"].values())
                   or "checker_error" in item["validation"]["observations"] for item in outcomes))


if __name__ == "__main__":
    raise SystemExit(main())
