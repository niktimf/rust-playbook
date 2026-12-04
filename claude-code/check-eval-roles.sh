#!/usr/bin/env bash
# Checks claude-code/eval-roles.sh against a stub `claude`: no model is
# called and nothing is written outside a temporary directory.
set -uo pipefail

repo=$(cd "$(dirname "$0")/.." && pwd)
work=$(mktemp -d) || exit 1
trap 'rm -rf -- "$work"' EXIT
status=0

# check NAME COMMAND...: prints the result of one check.
check() {
    if "${@:2}"; then
        printf 'ok   %s\n' "$1"
    else
        printf 'FAIL %s\n' "$1"
        status=1
    fi
}

# The stub reports what the session would see, adds a line to the
# findings file (with STUB_REWRITE=1 it rewrites the file instead), changes
# a file of the task and writes a build file under target/.
mkdir -p "$work/bin" "$work/home"
cat > "$work/bin/claude" << 'STUB'
#!/usr/bin/env bash
plugin='' tools=''
while [ $# -gt 0 ]; do
    case $1 in
        --plugin-dir) plugin=$2 ;;
        --allowedTools) tools=$2 ;;
    esac
    shift
done
findings="$HOME/.local/state/rust-playbook/playbook-findings.md"
if [ "${STUB_REWRITE:-}" = 1 ]; then
    printf -- '- stub | %s\n' "$PWD" > "$findings"
else
    printf -- '- stub | %s\n' "$PWD" >> "$findings"
fi
printf 'made\n' > made.txt
printf 'changed\n' >> old.txt
mkdir -p target
printf 'built\n' > target/build.txt
seen() { if [ -e "$1" ]; then echo yes; else echo no; fi; }
jq -cn --arg evals "$(seen "$plugin/rust/evals")" --arg tools "$tools" \
    --arg old "$(seen old.txt)" --arg new "$(seen new.txt)" \
    --arg shell "$SHELL" --arg given "$(seen given.diff)" \
    '{evals: $evals, tools: $tools, old: $old, new: $new, shell: $shell,
      given: $given}'
STUB
chmod +x "$work/bin/claude"

# A source repository with two commits; the task names the first one.
source="$work/source"
git init -q "$source"
printf 'old\n' > "$source/old.txt"
git -C "$source" add old.txt
git -C "$source" -c user.name=check -c user.email=check@example.invalid \
    commit -q -m old
first=$(git -C "$source" rev-parse HEAD)
printf 'new\n' > "$source/new.txt"
git -C "$source" add new.txt
git -C "$source" -c user.name=check -c user.email=check@example.invalid \
    commit -q -m new

task="$work/selftest"
mkdir -p "$task"
printf 'task\n' > "$task/task.md"
printf '%s %s\n' "$source" "$first" > "$task/repo"
printf 'Read,Glob\n' > "$task/allowed-tools"
mkdir -p "$task/files"
printf 'diff\n' > "$task/files/given.diff"
findings="$work/home/.local/state/rust-playbook/playbook-findings.md"
mkdir -p "$(dirname "$findings")"
printf -- '- before 1\n- before 2\n' > "$findings"

# run LABEL [VAR=VALUE...]: one run of the task; prints the exit code.
run() {
    local label=$1
    shift
    env HOME="$work/home" PATH="$work/bin:$PATH" \
        ROLES_RESULTS="$work/results" "$@" \
        bash "$repo/claude-code/eval-roles.sh" "$task" --runs 1 \
        --label "$label" > /dev/null 2>&1
    echo $?
}

day=$(date +%F)
first_exit=$(run x)
trace="$work/results/$day-roles-selftest-x/run-1/trace.jsonl"
field() { jq -r ".$1" "$trace" 2> /dev/null; }

check 'a labelled run writes <date>-roles-<task>-<label>' test -f "$trace"
check 'a run that appends to the findings file exits with 0' \
    test "$first_exit" = 0
check 'the session gets the plugin package without rust/evals' \
    test "$(field evals)" = no
check 'the run directory holds the commit named in repo' \
    test "$(field old)" = yes
check 'the run directory has no file added after that commit' \
    test "$(field new)" = no
check 'allowed-tools of the task reaches --allowedTools' \
    test "$(field tools)" = Read,Glob
check 'the session runs its Bash commands in bash, not the user shell' \
    test "$(field shell)" = /bin/bash
check 'files/ of the task lands in the root of the run directory' \
    test "$(field given)" = yes
check 'files.txt lists only the files the run created' \
    test "$(cat "$(dirname "$trace")/files.txt" 2> /dev/null)" = ./made.txt
check 'changes.diff shows a change to a file of the task' \
    grep -qxF -- '+changed' "$(dirname "$trace")/changes.diff"
check 'changes.diff leaves out target' \
    test -f "$(dirname "$trace")/changes.diff" -a \
    -z "$(grep -F target/build.txt "$(dirname "$trace")/changes.diff" \
    2> /dev/null)"
check 'a second run with the same label exits with 1' \
    test "$(run x)" = 1
check 'a run that rewrites the findings file exits with 1' \
    test "$(run y STUB_REWRITE=1)" = 1
check 'the lines that were in the findings file before are restored' \
    grep -qxF -- '- before 2' "$findings"

# A task whose repo file names a commit the source repository lacks.
broken="$work/broken"
mkdir -p "$broken"
printf 'task\n' > "$broken/task.md"
printf '%s %s\n' "$source" 0000000000000000000000000000000000000000 \
    > "$broken/repo"
broken_exit=$(env HOME="$work/home" PATH="$work/bin:$PATH" \
    ROLES_RESULTS="$work/results" \
    bash "$repo/claude-code/eval-roles.sh" "$broken" --runs 1 \
    > /dev/null 2>&1; echo $?)
check 'a repo file with a missing commit exits with 1' \
    test "$broken_exit" = 1
check 'a repo file with a missing commit leaves no result directory' \
    test ! -e "$work/results/$day-roles-broken"

exit "$status"
