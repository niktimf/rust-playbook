#!/usr/bin/env bash
# Lifecycle hook of rust-playbook for Claude Code and Codex.
#
# SessionStart, SubagentStart: record when the session or the subagent
# started, so that Stop and SubagentStop check only Rust files changed after
# that moment or after the last passed check. With --inject-rules, also
# print rules/rust.md as additional context when the working directory
# belongs to a Cargo workspace. Codex has no path-scoped rules, and Claude
# Code loads them only when the agent opens a matching file with Read, which
# subagents that read code through the shell never trigger.
#
# Stop, SubagentStop: when *.rs or Cargo files changed, run rustfmt, clippy
# with -D warnings and the tests. On failure exit 2 with a report on stderr;
# both clients send it back to the agent. A turn that was already continued
# by this hook (stop_hook_active) is let through to avoid a loop. The checks
# execute code of the project (build scripts, procedural macros, tests) with
# the user's rights and outside any agent sandbox, so they run only in a
# workspace whose Cargo.toml contains
#
#     [workspace.metadata.rust-playbook]
#     hooks = true
#
# The hook never blocks outside such a workspace or when its own tools are
# missing. RUST_PLAYBOOK_HOOK_DEBUG=1 prints the decision to stderr.
set -uo pipefail

inject_rules=false
if [ "${1:-}" = "--inject-rules" ]; then
    inject_rules=true
fi

debug() {
    if [ "${RUST_PLAYBOOK_HOOK_DEBUG:-0}" = "1" ]; then
        printf 'rust-playbook hook: %s\n' "$1" >&2
    fi
}

command -v jq > /dev/null 2>&1 || exit 0
command -v cargo > /dev/null 2>&1 || exit 0

input=$(cat)
field() {
    jq -r --arg key "$1" '.[$key] // empty | tostring' <<< "$input"
}

event=$(field hook_event_name)
cwd=$(field cwd)
[ -n "$cwd" ] || cwd=$PWD
cd "$cwd" 2> /dev/null || exit 0

manifest=$(cargo locate-project --workspace --message-format plain \
    2> /dev/null) || exit 0
root=$(dirname "$manifest")

sanitize() {
    printf '%s' "$1" | tr -c 'A-Za-z0-9_.-' '_'
}
session=$(sanitize "$(field session_id)")
agent=$(sanitize "$(field agent_id)")
workspace=$(printf '%s' "$root" | cksum | cut -d ' ' -f 1)

data=${CLAUDE_PLUGIN_DATA:-${XDG_STATE_HOME:-$HOME/.local/state}/rust-playbook}
stamps="$data/stamps"
mkdir -p "$stamps" 2> /dev/null || exit 0
session_stamp="$stamps/${session:-none}.$workspace"
agent_stamp="$session_stamp.${agent:-none}"

print_rules() {
    local rules
    rules="$(cd "$(dirname "$0")/.." && pwd)/rules/rust.md"
    [ -r "$rules" ] || return 0
    awk 'NR == 1 && $0 == "---" { front = 1; next }
         front && $0 == "---" { front = 0; next }
         !front' "$rules" \
        | jq -Rs --arg event "$1" \
            '{hookSpecificOutput: {hookEventName: $event,
                                   additionalContext: .}}'
}

case "$event" in
    SessionStart)
        [ -e "$session_stamp" ] || touch "$session_stamp"
        find "$stamps" -type f -mtime +30 -delete 2> /dev/null
        if $inject_rules; then
            print_rules SessionStart
        fi
        exit 0
        ;;
    SubagentStart)
        [ -e "$session_stamp" ] || touch "$session_stamp"
        touch "$agent_stamp"
        if $inject_rules; then
            print_rules SubagentStart
        fi
        exit 0
        ;;
    Stop | SubagentStop) ;;
    *) exit 0 ;;
esac

stamp=$session_stamp
if [ "$event" = "SubagentStop" ] && [ -e "$agent_stamp" ]; then
    stamp=$agent_stamp
fi
finish() {
    if [ "$event" = "SubagentStop" ]; then
        rm -f "$agent_stamp"
    fi
    exit "$1"
}

if [ "$(field stop_hook_active)" = "true" ]; then
    debug "skip: already continued once"
    finish 0
fi
# The checks execute build scripts, procedural macros and tests of the
# project, so they run only in a workspace that opts in explicitly.
if ! cargo metadata --no-deps --format-version 1 --offline 2> /dev/null \
    | jq -e '.metadata["rust-playbook"].hooks == true' > /dev/null; then
    debug "skip: workspace has not opted in"
    finish 0
fi
if [ ! -e "$stamp" ]; then
    touch "$session_stamp"
    debug "skip: no start time recorded"
    finish 0
fi

changed=$(find "$root" \( -path "$root/target" -o -name .git \) -prune -o \
    -type f \( -name '*.rs' -o -name Cargo.toml -o -name Cargo.lock \
    -o -name clippy.toml -o -name rustfmt.toml \) \
    -newer "$stamp" -print -quit 2> /dev/null)
if [ -z "$changed" ]; then
    debug "skip: no changes"
    finish 0
fi

started=$(mktemp "$stamps/.started.XXXXXX") || finish 0
report=$(mktemp)
trap 'rm -f "$report" "$started"' EXIT
cd "$root" || finish 0

failed=false
run_check() {
    local output status lines
    output=$("$@" 2>&1)
    status=$?
    [ "$status" -eq 0 ] && return 0
    failed=true
    local noise='^ +(Compiling|Checking|Finished|Running|Blocking|Locking'
    noise+='|Updating|Downloading|Downloaded) '
    output=$(grep -vE "$noise" <<< "$output")
    lines=$(wc -l <<< "$output")
    {
        printf '\n== %s (exit %s)\n' "$*" "$status"
        if [ "$lines" -gt 80 ]; then
            head -n 50 <<< "$output"
            printf '... %s lines omitted ...\n' "$((lines - 80))"
            tail -n 30 <<< "$output"
        else
            printf '%s\n' "$output"
        fi
    } >> "$report"
}

run_check cargo fmt --all --check -- --color never
run_check cargo clippy --workspace --all-targets --all-features --quiet \
    -- -D warnings
run_check cargo test --workspace --quiet

if ! $failed; then
    mv -f "$started" "$session_stamp"
    debug "check: passed"
    finish 0
fi

{
    printf 'rust-playbook: Rust checks failed in %s.\n' "$root"
    printf 'Fix the problems below before you finish. Run `cargo fmt --all`'
    printf ' for formatting; clippy warnings count as errors. If a failure is'
    printf ' not caused by your change, for example a test that needs a'
    printf ' running database, say so explicitly and stop.\n'
    head -c 6000 "$report"
    if [ "$(wc -c < "$report")" -gt 6000 ]; then
        printf '\n... report truncated ...\n'
    fi
} >&2
debug "check: failed"
finish 2
