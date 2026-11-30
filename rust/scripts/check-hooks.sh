#!/usr/bin/env bash
# Tests hooks/rust-hook.sh with Claude Code and Codex hook payloads on a
# temporary Cargo crate. RUST_PLAYBOOK_HOOK_DEBUG=1 makes the hook print its
# decision (skip or check) to stderr, so the tests can tell a skipped check
# from a passed one. Needs cargo, rustfmt, clippy and jq.
set -uo pipefail

repo=$(cd "$(dirname "$0")/../.." && pwd)
hook="$repo/rust/hooks/rust-hook.sh"
work=$(mktemp -d) || exit 1
trap 'rm -rf "$work"' EXIT
# The hook prints workspace roots as cargo reports them, with symlinks
# resolved; on macOS mktemp returns a path under the symlink /var.
work=$(cd "$work" && pwd -P) || exit 1

export RUST_PLAYBOOK_HOOK_DATA="$work/data"
export CARGO_TARGET_DIR="$work/target"
export RUST_PLAYBOOK_HOOK_DEBUG=1

crate="$work/crate"
foreign="$work/foreign"
plain="$work/plain"
mkdir -p "$plain"
cargo new --lib --quiet --vcs none --name sample "$crate" \
    || { echo "cannot create the test crate" >&2; exit 1; }
cargo new --lib --quiet --vcs none --name foreign "$foreign" \
    || { echo "cannot create the test crate" >&2; exit 1; }
# Only a workspace that opts in gets its build scripts and tests executed.
printf '\n[workspace]\n\n[workspace.metadata.rust-playbook]\nhooks = true\n' \
    >> "$crate/Cargo.toml"
session="session-1"
failures=0

# payload EVENT CWD [AGENT_ID] [STOP_HOOK_ACTIVE]
payload() {
    jq -n --arg event "$1" --arg cwd "$2" --arg session "$session" \
        --arg agent "${3:-}" --argjson active "${4:-false}" '
        {hook_event_name: $event, cwd: $cwd, session_id: $session,
         transcript_path: null, stop_hook_active: $active}
        + (if $agent == "" then {}
           else {agent_id: $agent, agent_type: "general-purpose"} end)'
}

# run PAYLOAD [HOOK_ARGS...]: sets rc, out, err
run() {
    local input=$1
    shift
    out=$(printf '%s' "$input" | bash "$hook" "$@" 2> "$work/err")
    rc=$?
    err=$(cat "$work/err")
}

check() {
    local name=$1
    shift
    if "$@"; then
        printf 'ok   %s\n' "$name"
    else
        printf 'FAIL %s\n  rc=%s\n  stdout: %s\n  stderr: %s\n' \
            "$name" "$rc" "$out" "$err" | head -n 40
        failures=$((failures + 1))
    fi
}

write_lib() {
    printf '%s\n' "$1" > "$crate/src/lib.rs"
}

run "$(payload Stop "$plain")"
check "outside a Cargo workspace the hook does nothing" \
    test "$rc" -eq 0 -a -z "$out"

run "$(payload SessionStart "$crate")"
check "SessionStart prints nothing without --inject-rules" \
    test "$rc" -eq 0 -a -z "$out"

run "$(payload SessionStart "$crate")" --inject-rules
check "SessionStart --inject-rules adds the core rules without frontmatter" \
    bash -c '[ "$1" -eq 0 ] &&
        jq -e ".hookSpecificOutput.hookEventName == \"SessionStart\"
            and (.hookSpecificOutput.additionalContext
                 | contains(\"Rust playbook core\"))
            and (.hookSpecificOutput.additionalContext
                 | contains(\"paths:\") | not)" <<< "$2" > /dev/null' \
    _ "$rc" "$out"

# Claude Code caps additionalContext at 10,000 characters. Codex compares
# additionalContextLimit with an approximate token count: bytes / 4, rounded
# up. Either client saves a longer text to a file and shows the model only a
# preview with the path.
codex_hooks=$(jq -r '.hooks' "$repo/.codex-plugin/plugin.json")
codex_limit=$(jq '[.. | .additionalContextLimit? | numbers] | min' "$repo/$codex_hooks")
check "the core rules fit the context limits of Claude Code and Codex" \
    bash -c 'jq -e --argjson limit "$2" ".hookSpecificOutput.additionalContext
        | length <= 10000
            and ((utf8bytelength + 3) / 4 | floor) <= \$limit" \
        <<< "$1" > /dev/null' _ "$out" "$codex_limit"

check_vendor_hook() {
    local manifest=$1 root_var=$2 data_var=$3 data="$work/$2" command result
    local config
    config=$(jq -er '.hooks' "$repo/$manifest") || return 1
    command=$(jq -er '.hooks.SessionStart[0].hooks[0].command' "$repo/$config") || return 1
    result=$(payload SessionStart "$crate" | env -u RUST_PLAYBOOK_HOOK_DATA \
        "$root_var=$repo" "$data_var=$data" bash -c "$command") || return 1
    jq -e '.hookSpecificOutput.additionalContext | contains("Rust playbook core")' \
        <<< "$result" > /dev/null && [ -d "$data/stamps" ]
}

check "Claude Code passes its plugin data directory to the shared hook" \
    check_vendor_hook .claude-plugin/plugin.json CLAUDE_PLUGIN_ROOT CLAUDE_PLUGIN_DATA
check "Codex passes its plugin data directory to the shared hook" \
    check_vendor_hook .codex-plugin/plugin.json PLUGIN_ROOT PLUGIN_DATA

run "$(payload SessionStart "$plain")" --inject-rules
check "--inject-rules prints nothing outside a Cargo workspace" \
    test "$rc" -eq 0 -a -z "$out"

run "$(payload Stop "$crate")"
check "Stop without changes skips the checks" \
    bash -c '[ "$1" -eq 0 ] && grep -q "skip: no changes" <<< "$2"' \
    _ "$rc" "$err"

write_lib 'pub fn answer()->u32{ return 42; }'
run "$(payload Stop "$crate" | jq '. + {turn_id: "t1", model: "gpt"}')"
check "Stop reports rustfmt and clippy failures with exit 2" \
    bash -c '[ "$1" -eq 2 ] && grep -q "cargo fmt --all --check" <<< "$2" &&
        grep -q "needless_return" <<< "$2"' _ "$rc" "$err"

run "$(payload Stop "$crate" "" true)"
check "Stop with stop_hook_active lets the agent stop" \
    test "$rc" -eq 0 -a -z "$out"

write_lib 'pub const fn answer() -> u32 {
    42
}'
run "$(payload Stop "$crate")"
check "Stop runs the checks after the fix and they pass" \
    bash -c '[ "$1" -eq 0 ] && grep -q "check: passed" <<< "$2"' _ "$rc" "$err"

run "$(payload Stop "$crate")"
check "Stop after a passed check skips the checks" \
    bash -c '[ "$1" -eq 0 ] && grep -q "skip: no changes" <<< "$2"' \
    _ "$rc" "$err"

run "$(payload SubagentStart "$crate" reader)"
run "$(payload SubagentStop "$crate" reader)"
check "SubagentStop of a subagent without changes skips the checks" \
    bash -c '[ "$1" -eq 0 ] && grep -q "skip: no changes" <<< "$2"' \
    _ "$rc" "$err"

run "$(payload SubagentStart "$crate" writer)" --inject-rules
check "SubagentStart --inject-rules adds the core rules" \
    bash -c '[ "$1" -eq 0 ] &&
        jq -e ".hookSpecificOutput.hookEventName == \"SubagentStart\"" \
            <<< "$2" > /dev/null' _ "$rc" "$out"

write_lib 'pub const fn answer() -> u32 {
    42
}

#[cfg(test)]
mod tests {
    #[test]
    fn answer_is_forty_one() {
        assert_eq!(super::answer(), 41);
    }
}'
run "$(payload SubagentStop "$crate" writer)"
check "SubagentStop reports a failing test of the subagent change" \
    bash -c '[ "$1" -eq 2 ] && grep -q "answer_is_forty_one" <<< "$2"' \
    _ "$rc" "$err"

run "$(payload SubagentStop "$crate" writer true)"
check "SubagentStop with stop_hook_active lets the subagent stop" \
    test "$rc" -eq 0 -a -z "$out"

# A workspace with the scripts of templates/ci gets them checked too.
mkdir -p "$crate/ci"
cp "$repo/rust/templates/ci/item-order.sh" "$crate/ci/"
write_lib 'pub const fn answer() -> Answer {
    Answer(42)
}

pub struct Answer(pub u32);'
run "$(payload Stop "$crate")"
check "Stop runs ci/item-order.sh of the workspace" \
    bash -c '[ "$1" -eq 2 ] &&
        grep -q "Answer is declared below its first use" <<< "$2"' \
    _ "$rc" "$err"

write_lib 'pub struct Answer(pub u32);

pub const fn answer() -> Answer {
    Answer(42)
}'
run "$(payload Stop "$crate")"
check "Stop passes once ci/item-order.sh is satisfied" \
    bash -c '[ "$1" -eq 0 ] && grep -q "check: passed" <<< "$2"' \
    _ "$rc" "$err"
rm -r "$crate/ci"

run "$(payload SessionStart "$foreign")" --inject-rules
check "a workspace without the opt-in still gets the core rules" \
    bash -c '[ "$1" -eq 0 ] &&
        jq -e ".hookSpecificOutput.additionalContext" <<< "$2" > /dev/null' \
    _ "$rc" "$out"

printf '%s\n' 'pub fn answer()->u32{ return 42; }' > "$foreign/src/lib.rs"
run "$(payload Stop "$foreign")"
check "a workspace without the opt-in is never checked" \
    bash -c '[ "$1" -eq 0 ] && grep -q "skip: workspace has not opted in" \
        <<< "$2"' _ "$rc" "$err"

# A repository that keeps its crates in subdirectories: the session starts
# above both workspaces.
mono="$work/mono"
mkdir -p "$mono/docs"
for name in backend tools; do
    cargo new --lib --quiet --vcs none --name "$name" "$mono/$name" \
        || { echo "cannot create the test crate" >&2; exit 1; }
    printf '\n[workspace]\n\n[workspace.metadata.rust-playbook]\n%s\n' \
        'hooks = true' >> "$mono/$name/Cargo.toml"
done

run "$(payload SessionStart "$mono")" --inject-rules
check "a session above the workspaces still gets the core rules" \
    bash -c '[ "$1" -eq 0 ] &&
        jq -e ".hookSpecificOutput.additionalContext
            | contains(\"Rust playbook core\")" <<< "$2" > /dev/null' \
    _ "$rc" "$out"

run "$(payload Stop "$mono")"
check "Stop above the workspaces skips both when nothing changed" \
    bash -c '[ "$1" -eq 0 ] &&
        [ "$(grep -c "skip: no changes" <<< "$2")" -eq 2 ]' _ "$rc" "$err"

printf '%s\n' 'pub fn answer()->u32{ return 42; }' > "$mono/backend/src/lib.rs"
run "$(payload Stop "$mono")"
check "Stop above the workspaces reports the failing one by its path" \
    bash -c '[ "$1" -eq 2 ] && grep -q "needless_return" <<< "$2" &&
        grep -q "Rust checks failed in $3/backend\." <<< "$2" &&
        grep -q "skip: no changes: $3/tools" <<< "$2"' _ "$rc" "$err" "$mono"

printf '%s\n' 'pub const fn answer() -> u32 {' '    42' '}' \
    > "$mono/backend/src/lib.rs"
run "$(payload Stop "$mono")"
check "Stop above the workspaces passes after the fix" \
    bash -c '[ "$1" -eq 0 ] && grep -q "check: passed: $3/backend" <<< "$2"' \
    _ "$rc" "$err" "$mono"

# A session above a workspace with a member crate, started through a
# symlink: cargo reports the root with the symlink resolved, and the member
# has to fall under that root instead of adding it a second time.
cargo new --lib --quiet --vcs none --name app "$work/linked/app" \
    || { echo "cannot create the test crate" >&2; exit 1; }
cargo new --lib --quiet --vcs none --name member "$work/linked/app/member" \
    || { echo "cannot create the test crate" >&2; exit 1; }
printf '\n[workspace]\nmembers = ["member"]\n\n%s\nhooks = true\n' \
    '[workspace.metadata.rust-playbook]' >> "$work/linked/app/Cargo.toml"
ln -s "$work/linked" "$work/link"
run "$(payload SessionStart "$work/link")"
run "$(payload Stop "$work/link")"
check "Stop through a symlink checks a workspace with a member once" \
    bash -c '[ "$1" -eq 0 ] &&
        [ "$(grep -c "skip: no changes" <<< "$2")" -eq 1 ]' _ "$rc" "$err"

# A session that starts in an empty directory gets the core rules after the
# first tool call that touches Rust. A separate session: the one above has
# already received them.
session="session-2"
fresh="$work/fresh"
mkdir -p "$fresh"

# tool_payload CWD TOOL INPUT_JSON [AGENT_ID]
tool_payload() {
    jq -n --arg cwd "$1" --arg session "$session" --arg tool "$2" \
        --argjson input "$3" --arg agent "${4:-}" '
        {hook_event_name: "PostToolUse", cwd: $cwd, session_id: $session,
         tool_name: $tool, tool_input: $input}
        + (if $agent == "" then {} else {agent_id: $agent} end)'
}

run "$(payload SessionStart "$fresh")" --inject-rules
check "SessionStart in an empty directory prints nothing" \
    test "$rc" -eq 0 -a -z "$out"

run "$(tool_payload "$fresh" Write '{"file_path": "'"$fresh"'/README.md"}')" \
    --inject-rules
check "PostToolUse of a file that is not Rust prints nothing" \
    test "$rc" -eq 0 -a -z "$out"

cargo init --lib --quiet --vcs none --name fresh "$fresh" \
    || { echo "cannot create the test crate" >&2; exit 1; }
printf '\n[workspace]\n\n[workspace.metadata.rust-playbook]\nhooks = true\n' \
    >> "$fresh/Cargo.toml"

run "$(tool_payload "$fresh" Bash '{"command": "ls -la"}')" --inject-rules
check "PostToolUse of a command without cargo prints nothing" \
    test "$rc" -eq 0 -a -z "$out"

run "$(tool_payload "$fresh" Bash '{"command": "cargo init --lib"}')"
check "PostToolUse prints nothing without --inject-rules" \
    test "$rc" -eq 0 -a -z "$out"

run "$(tool_payload "$fresh" Bash '{"command": "cargo init --lib"}')" \
    --inject-rules
check "PostToolUse after the first cargo command adds the core rules" \
    bash -c '[ "$1" -eq 0 ] &&
        jq -e ".hookSpecificOutput.hookEventName == \"PostToolUse\"
            and (.hookSpecificOutput.additionalContext
                 | contains(\"Rust playbook core\"))" <<< "$2" > /dev/null' \
    _ "$rc" "$out"

run "$(tool_payload "$fresh" Write '{"file_path": "'"$fresh"'/src/lib.rs"}')" \
    --inject-rules
check "PostToolUse adds the core rules to a session only once" \
    test "$rc" -eq 0 -a -z "$out"

run "$(tool_payload "$fresh" Edit '{"file_path": "'"$fresh"'/src/lib.rs"}' \
    writer-2)" --inject-rules
check "PostToolUse adds the core rules to a subagent that has none" \
    bash -c '[ "$1" -eq 0 ] &&
        jq -e ".hookSpecificOutput.additionalContext" <<< "$2" > /dev/null' \
    _ "$rc" "$out"

printf '%s\n' 'pub fn answer()->u32{ return 42; }' > "$fresh/src/lib.rs"
run "$(payload Stop "$fresh")"
check "Stop checks the workspace that appeared during the session" \
    bash -c '[ "$1" -eq 2 ] && grep -q "needless_return" <<< "$2"' \
    _ "$rc" "$err"

if [ "$failures" -eq 0 ]; then
    echo "hooks: OK"
    exit 0
fi
echo "hooks: $failures failed"
exit 1
