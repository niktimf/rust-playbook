#!/usr/bin/env bash
# Measures the roles of rust-playbook on one task outside `claude plugin
# eval`: its sandbox cannot run cargo, and the roles need a real session.
#
# Each run starts `claude -p` with the plugin of this repository in a fresh
# temporary directory that holds only the files of the task (`scripts/`).
# `--setting-sources project` keeps the plugins installed for the user out,
# so rust-playbook is loaded once, from this repository. The runs go in
# parallel and write rust/evals/results/<date>-roles-<task>/run-<i>/:
#
#   trace.jsonl  the session as stream-json, subagents included
#   files.txt    every file the run created
#   docs/, openspec/  copies of the design the run wrote, if any
#   findings.md  lines the run added to the local file of playbook findings
#
# Usage: bash claude-code/eval-roles.sh <task dir> [--runs N]
# The task dir holds task.md (the prompt) and optionally scripts/.
set -uo pipefail

repo=$(cd "$(dirname "$0")/.." && pwd)
case=${1:?usage: eval-roles.sh <task dir> [--runs N]}
case=$(cd "$case" && pwd) || exit 1
runs=3
if [ "${2:-}" = "--runs" ]; then
    runs=${3:?--runs needs a number}
fi

findings_dir="$HOME/.local/state/rust-playbook"
findings="$findings_dir/playbook-findings.md"
mkdir -p "$findings_dir"
out="$repo/rust/evals/results/$(date +%F)-roles-$(basename "$case")"
mkdir -p "$out"

# run_one I: one session in its own directory; writes run-I/.
run_one() {
    local i=$1 dir result
    dir=$(mktemp -d) || return 1
    dir=$(cd "$dir" && pwd -P)
    result="$out/run-$i"
    mkdir -p "$result"
    if [ -d "$case/scripts" ]; then
        cp -R "$case/scripts" "$dir/scripts"
    fi
    (cd "$dir" && claude -p "$(cat "$case/task.md")" --plugin-dir "$repo" \
        --setting-sources project --add-dir "$findings_dir" \
        --allowedTools "Read,Write,Edit,Glob,Grep,Skill,Agent" \
        --output-format stream-json --verbose --max-turns 60) \
        > "$result/trace.jsonl" 2> "$result/stderr.txt"
    (cd "$dir" && find . -type f -not -path './scripts/*' | sort) \
        > "$result/files.txt"
    for sub in docs openspec; do
        if [ -d "$dir/$sub" ]; then
            cp -R "$dir/$sub" "$result/$sub"
        fi
    done
    # The findings file is shared by parallel runs; each line names the
    # project it came from. The model may write the path through /var or
    # /private/var, so the unique name of the directory is what matches.
    grep -F "$(basename "$dir")" "$findings" > "$result/findings.md" \
        2> /dev/null
    printf '%s\n' "$dir" > "$result/workdir.txt"
}

for i in $(seq 1 "$runs"); do
    run_one "$i" &
done
wait
echo "results: $out"
