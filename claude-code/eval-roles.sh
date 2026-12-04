#!/usr/bin/env bash
# Measures the roles of rust-playbook on one task outside `claude plugin
# eval`: its sandbox cannot run cargo, and the roles need a real session.
#
# Each run starts `claude -p` with a package of the plugin built from this
# repository, in a fresh temporary directory that holds only the files of
# the task. The package leaves out rust/evals, so a session cannot read
# the checklist that grades it. `--setting-sources project` keeps the
# plugins installed for the user out, so rust-playbook is loaded once.
# Bash commands of the session run in bash: Claude Code loads the aliases
# of the user's shell, and in a `claude -p` run an `ls` aliased to another
# tool printed nothing, so the session took the run directory for empty.
#
# The task dir holds:
#
#   task.md        the prompt (required)
#   scripts/       copied into the run directory
#   repo           one line `<path> <commit>`: the files of that commit of
#                  a git repository go to the root of the run directory;
#                  a relative path is taken from the current directory.
#                  A commit the repository lacks stops the script with 1
#                  before any run
#   files/         copied into the root of the run directory after the
#                  files of repo, e.g. the diff a review task names
#   allowed-tools  one line for --allowedTools instead of the default
#
# The runs go in parallel and write
# ${ROLES_RESULTS:-rust/evals/results}/<date>-roles-<task>[-<label>]/run-<i>/:
#
#   trace.jsonl   the session as stream-json, subagents included
#   files.txt     every file the run created
#   changes.diff  `diff -ruN` of the run directory against its copy made
#                 before the session started
#   docs/, openspec/  copies of the design the run wrote, if any
#   findings.md   lines the run added to the local file of playbook findings
#
# Both file lists leave out directories named target: a run that builds
# with cargo would list thousands of build files.
#
# The runs write to the author's real file of playbook findings. The script
# copies it to findings-before.md first; if a run rewrote the file instead
# of appending, the lost lines are put back and the script exits with 1.
#
# A result directory that already exists is not overwritten: the script
# exits with 1 before any run. A label tells apart runs of one day.
#
# Usage: bash claude-code/eval-roles.sh <task dir> [--runs N] [--label NAME]
set -uo pipefail

usage='usage: eval-roles.sh <task dir> [--runs N] [--label NAME]'
repo=$(cd "$(dirname "$0")/.." && pwd)
case=${1:?$usage}
case=$(cd "$case" && pwd) || exit 1
shift
runs=3
label=''
while [ $# -gt 0 ]; do
    case $1 in
        --runs) runs=${2:?--runs needs a number} ;;
        --label) label=${2:?--label needs a name} ;;
        *) echo "$usage" >&2; exit 1 ;;
    esac
    shift 2
done

tools='Read,Write,Edit,Glob,Grep,Skill,Agent'
if [ -f "$case/allowed-tools" ]; then
    tools=$(head -n 1 "$case/allowed-tools")
fi

findings_dir="$HOME/.local/state/rust-playbook"
findings="$findings_dir/playbook-findings.md"
mkdir -p "$findings_dir"
name="$(date +%F)-roles-$(basename "$case")${label:+-$label}"
out="${ROLES_RESULTS:-$repo/rust/evals/results}/$name"
if [ -f "$case/repo" ]; then
    read -r source commit < "$case/repo"
    if ! git -C "$source" rev-parse --verify --quiet "$commit^{commit}" \
        > /dev/null; then
        echo "no commit $commit in $source" >&2
        exit 1
    fi
fi
if [ -e "$out" ]; then
    echo "results already exist: $out" >&2
    exit 1
fi
mkdir -p "$out"
touch "$findings"
cp "$findings" "$out/findings-before.md"

package=$(mktemp -d) || exit 1
trap 'rm -rf -- "$package"' EXIT
plugin="$package/rust-playbook"
bash "$repo/rust/scripts/package-plugin.sh" claude-code "$plugin" || exit 1

# list_files: the files under the current directory, sorted, without
# directories named target.
list_files() {
    find . -type d -name target -prune -o -type f -print | sort
}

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
    if [ -f "$case/repo" ]; then
        local source commit
        read -r source commit < "$case/repo"
        git -C "$source" archive "$commit" | tar -x -C "$dir" || return 1
    fi
    if [ -d "$case/files" ]; then
        cp -R "$case/files/." "$dir" || return 1
    fi
    local before="$result/files-before.txt" base
    (cd "$dir" && list_files) > "$before"
    base=$(mktemp -d) || return 1
    cp -R "$dir/." "$base"
    (cd "$dir" && SHELL=/bin/bash claude -p "$(cat "$case/task.md")" \
        --plugin-dir "$plugin" --setting-sources project \
        --add-dir "$findings_dir" --allowedTools "$tools" \
        --output-format stream-json --verbose --max-turns 60) \
        > "$result/trace.jsonl" 2> "$result/stderr.txt"
    (cd "$dir" && list_files) | comm -13 "$before" - > "$result/files.txt"
    diff -ruN -x target "$base" "$dir" > "$result/changes.diff"
    rm -rf -- "$before" "$base"
    for sub in docs openspec; do
        if [ -d "$dir/$sub" ]; then
            cp -R "$dir/$sub" "$result/$sub"
        fi
    done
    printf '%s\n' "$dir" > "$result/workdir.txt"
}

status=0
pids=()
for i in $(seq 1 "$runs"); do
    run_one "$i" &
    pids+=("$!")
done
for pid in "${pids[@]}"; do
    wait "$pid" || status=1
done

before="$out/findings-before.md"
if ! head -c "$(wc -c < "$before")" "$findings" | cmp -s - "$before"; then
    echo "a run rewrote $findings; its lines before the runs are restored" >&2
    cp "$findings" "$out/findings-after.md"
    { cat "$before"; grep -vxF -f "$before" "$out/findings-after.md"; } \
        > "$findings"
    status=1
fi
# The findings file is shared by parallel runs; each line names the
# directory it came from. The model may write the path through /var or
# /private/var, so the unique name of the directory is what matches.
for i in $(seq 1 "$runs"); do
    result="$out/run-$i"
    if [ ! -f "$result/workdir.txt" ]; then
        echo "run $i did not start; see $result" >&2
        continue
    fi
    grep -F "$(basename "$(cat "$result/workdir.txt")")" "$findings" \
        > "$result/findings.md"
done
echo "results: $out"
exit "$status"
