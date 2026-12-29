#!/usr/bin/env bash
# Tests hooks/rust-hook.sh with Claude Code and Codex hook payloads on a
# temporary Cargo crate. RUST_PLAYBOOK_HOOK_DEBUG=1 makes the hook print its
# decision (skip or check) to stderr, so the tests can tell a skipped check
# from a passed one. Needs cargo, rustfmt, clippy, jq, cargo-playbook and
# cargo-modules.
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
# The switches of the hooks lie in the home directory. The tests get their
# own, with the checks turned on; cargo and rustup keep the real one.
export CARGO_HOME="${CARGO_HOME:-$HOME/.cargo}"
export RUSTUP_HOME="${RUSTUP_HOME:-$HOME/.rustup}"
export HOME="$work/home"
switch="$HOME/.local/state/rust-playbook/checks-enabled"
mkdir -p "$(dirname "$switch")"
touch "$switch"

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

# payload EVENT CWD [AGENT_ID] [STOP_HOOK_ACTIVE] [AGENT_TYPE]
payload() {
    jq -n --arg event "$1" --arg cwd "$2" --arg session "$session" \
        --arg agent "${3:-}" --argjson active "${4:-false}" \
        --arg type "${5:-general-purpose}" '
        {hook_event_name: $event, cwd: $cwd, session_id: $session,
         transcript_path: null, stop_hook_active: $active}
        + (if $agent == "" then {}
           else {agent_id: $agent, agent_type: $type} end)'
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

# The change is still broken, and it is not theirs.
for definition in "$repo"/rust/agents/*.md; do
    role=$(basename "$definition" .md)
    if ! grep -qx 'readOnly: true' "$definition"; then
        run "$(payload SubagentStop "$crate" writer false \
            "rust-playbook:$role")"
        check "SubagentStop of $role checks the change" \
            bash -c '[ "$1" -eq 2 ] && grep -q "answer_is_forty_one" <<< "$2"' \
            _ "$rc" "$err"
        continue
    fi
    for type in "rust-playbook:$role" "$role"; do
        run "$(payload SubagentStart "$crate" reading false "$type")"
        touch "$crate/src/lib.rs"
        run "$(payload SubagentStop "$crate" reading false "$type")"
        check "SubagentStop of $type skips the checks" \
            bash -c '[ "$1" -eq 0 ] && grep -q "only reads" <<< "$2"' \
            _ "$rc" "$err"
    done
done

run "$(payload SubagentStop "$crate" writer true)"
check "SubagentStop with stop_hook_active lets the subagent stop" \
    test "$rc" -eq 0 -a -z "$out"

# With cargo-playbook installed, the shape of the files is checked too.
write_lib 'pub const fn answer() -> Answer {
    Answer(42)
}

pub struct Answer(pub u32);'
run "$(payload Stop "$crate")"
check "Stop runs cargo playbook" \
    bash -c '[ "$1" -eq 2 ] &&
        grep -q "Answer is declared below its first use" <<< "$2"' \
    _ "$rc" "$err"

write_lib 'pub struct Answer(pub u32);

pub const fn answer() -> Answer {
    Answer(42)
}'
run "$(payload Stop "$crate")"
check "Stop passes once cargo playbook is satisfied" \
    bash -c '[ "$1" -eq 0 ] && grep -q "check: passed" <<< "$2"' \
    _ "$rc" "$err"

# With cargo-modules installed, modules must not form a cycle.
printf '%s\n' 'use crate::store::Store;' '' \
    'pub(crate) struct Rule(pub(crate) Store);' > "$crate/src/rule.rs"
printf '%s\n' 'use crate::rule::Rule;' '' 'pub(crate) struct Store;' '' \
    'impl Store {' '    pub(crate) const fn add(&self, _rule: &Rule) {}' '}' \
    > "$crate/src/store.rs"
write_lib 'mod rule;
mod store;'
run "$(payload Stop "$crate")"
check "Stop reports a cycle between modules" \
    bash -c '[ "$1" -eq 2 ] &&
        grep -q "module cycle in sample --lib" <<< "$2" &&
        grep -q "sample::store" <<< "$2" &&
        grep -q "sample::rule" <<< "$2"' \
    _ "$rc" "$err"

rm "$crate/src/rule.rs" "$crate/src/store.rs"

# A workspace with crates/<level>/<name>: core must not take io.
levels="$work/levels"
for crate_path in core/rules io/store; do
    mkdir -p "$levels/crates/$crate_path/src"
    echo '//! A crate of its level.' > "$levels/crates/$crate_path/src/lib.rs"
done
printf '%s\n' '[workspace]' 'members = ["crates/*/*"]' 'resolver = "3"' '' \
    '[workspace.metadata.rust-playbook]' 'hooks = true' > "$levels/Cargo.toml"
printf '%s\n' '[package]' 'name = "levels-io-store"' 'edition = "2024"' \
    > "$levels/crates/io/store/Cargo.toml"
printf '%s\n' '[package]' 'name = "levels-core-rules"' 'edition = "2024"' \
    > "$levels/crates/core/rules/Cargo.toml"
run "$(payload SessionStart "$levels")"
printf '%s\n' '' '[dependencies]' \
    'levels-io-store = { path = "../../io/store" }' \
    >> "$levels/crates/core/rules/Cargo.toml"
run "$(payload Stop "$levels")"
check "Stop reports a crate that takes a level above its own" \
    bash -c '[ "$1" -eq 2 ] &&
        grep -q "levels-core-rules (core) takes levels-io-store (io)" \
            <<< "$2"' _ "$rc" "$err"

# A crate in crates/core/ needs its own clippy.toml and deny.toml, a crate of
# another level does not.
check "Stop reports a core crate without its own configs" \
    bash -c '[ "$1" -eq 2 ] &&
        grep -q "^crates/core/rules has no clippy.toml" <<< "$2" &&
        grep -q "^crates/core/rules has no deny.toml" <<< "$2" &&
        ! grep -q "^crates/io/store has no" <<< "$2"' _ "$rc" "$err"
printf '%s\n' '[package]' 'name = "levels-core-rules"' 'edition = "2024"' \
    > "$levels/crates/core/rules/Cargo.toml"
cp "$repo/rust/templates/core-clippy.toml" \
    "$levels/crates/core/rules/clippy.toml"
cp "$repo/rust/templates/core-deny.toml" "$levels/crates/core/rules/deny.toml"
run "$(payload Stop "$levels")"
check "Stop passes once the core crate has both configs" \
    bash -c '[ "$1" -eq 0 ] && grep -q "check: passed" <<< "$2"' \
    _ "$rc" "$err"

# levels_program FILE BLOCK: the jq program of the crate level check after
# the line that contains BLOCK, without the indentation.
levels_program() {
    awk -v block="$2" '
        index($0, block) { armed = 1 }
        armed && /jq -r '"'"'$/ { inside = 1; next }
        inside && /^ *end'"'"'/ { print "end"; exit }
        inside { sub(/^ +/, ""); print }' "$1"
}
check "the hook repeats the crate level check of ci/check.sh" \
    bash -c '[ -n "$1" ] && [ "$1" = "$2" ]' _ \
    "$(levels_program "$repo/rust/templates/ci/check.sh" '# Crate levels')" \
    "$(levels_program "$hook" 'crate_levels() {')"
write_lib 'pub struct Answer(pub u32);

pub const fn answer() -> Answer {
    Answer(42)
}'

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

# A workspace with .config/nextest.toml is tested under nextest. The tests
# do not need nextest: a stand-in for `cargo nextest` writes down how it is
# called and exits with NEXTEST_STATUS, every other command goes to cargo.
nextest="$work/nextest"
stand_in="$work/stand-in"
mkdir -p "$stand_in"
cat > "$stand_in/cargo" << SCRIPT
#!/bin/sh
[ "\$1" = nextest ] || exec "$(command -v cargo)" "\$@"
echo "\$*" >> "$stand_in/calls"
echo "the stand-in ran"
exit "\$NEXTEST_STATUS"
SCRIPT
echo '#!/bin/sh' > "$stand_in/cargo-nextest"
chmod +x "$stand_in/cargo" "$stand_in/cargo-nextest"

# run_with_nextest STATUS PAYLOAD: `run` with the stand-in on PATH.
run_with_nextest() {
    local path=$PATH
    export NEXTEST_STATUS=$1
    PATH="$stand_in:$PATH"
    run "$2"
    PATH=$path
}

cargo new --lib --quiet --vcs none --name nextest-sample "$nextest" \
    || { echo "cannot create the test crate" >&2; exit 1; }
printf '\n[workspace]\n\n[workspace.metadata.rust-playbook]\nhooks = true\n' \
    >> "$nextest/Cargo.toml"
mkdir "$nextest/.config"
printf '%s\n' '[test-groups]' 'device = { max-threads = 1 }' \
    > "$nextest/.config/nextest.toml"
run "$(payload SessionStart "$nextest")"

# The unit test fails, so the checks pass only when `cargo test` skips it.
printf '%s\n' 'pub const fn answer() -> u32 {' '    42' '}' '' \
    '#[cfg(test)]' 'mod tests {' '    #[test]' \
    '    fn answer_is_forty_one() {' \
    '        assert_eq!(super::answer(), 41);' '    }' '}' \
    > "$nextest/src/lib.rs"
if ! command -v cargo-nextest > /dev/null 2>&1; then
    run "$(payload Stop "$nextest")"
    check "Stop falls back to cargo test where nextest is not installed" \
        bash -c '[ "$1" -eq 2 ] && grep -q "answer_is_forty_one" <<< "$2"' \
        _ "$rc" "$err"
fi
run_with_nextest 0 "$(payload Stop "$nextest")"
check "Stop runs the tests of a workspace with nextest.toml under nextest" \
    bash -c '[ "$1" -eq 0 ] && grep -q "check: passed" <<< "$2" &&
        grep -q "^nextest run --workspace " "$3"' \
    _ "$rc" "$err" "$stand_in/calls"

touch "$nextest/.config/nextest.toml"
run_with_nextest 100 "$(payload Stop "$nextest")"
check "Stop after a change of nextest.toml reports a failure of nextest" \
    bash -c '[ "$1" -eq 2 ] && grep -q "== cargo nextest run" <<< "$2" &&
        grep -q "the stand-in ran" <<< "$2"' _ "$rc" "$err"

printf '%s\n' '/// The answer.' '///' '/// ```' \
    '/// assert_eq!(nextest_sample::answer(), 41);' '/// ```' \
    'pub const fn answer() -> u32 {' '    42' '}' > "$nextest/src/lib.rs"
run_with_nextest 0 "$(payload Stop "$nextest")"
check "Stop runs the examples in the docs, which nextest skips" \
    bash -c '[ "$1" -eq 2 ] && grep -q "== cargo test --workspace --doc" \
        <<< "$2"' _ "$rc" "$err"

rm "$nextest/src/lib.rs"
echo 'fn main() {}' > "$nextest/src/main.rs"
run_with_nextest 0 "$(payload Stop "$nextest")"
check "Stop passes under nextest in a workspace that has only a binary" \
    bash -c '[ "$1" -eq 0 ] && grep -q "check: passed" <<< "$2"' \
    _ "$rc" "$err"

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

# The skill gate of Claude Code: a .rs write in a Cargo project waits for
# a topic skill of rust-playbook in the same context.
gate="$repo/claude-code/skill-gate.sh"

# gate_payload SESSION TOOL INPUT_JSON [AGENT_ID] [AGENT_TYPE]
gate_payload() {
    jq -n --arg session "$1" --arg tool "$2" --argjson input "$3" \
        --arg agent "${4:-}" --arg type "${5:-}" '
        {hook_event_name: "PreToolUse", cwd: "/", session_id: $session,
         tool_name: $tool, tool_input: $input}
        + (if $agent == "" then {} else {agent_id: $agent} end)
        + (if $type == "" then {} else {agent_type: $type} end)'
}
write_of() {
    jq -n --arg path "$1" '{file_path: $path, content: "pub fn f() {}"}'
}
skill_of() {
    jq -n --arg skill "$1" '{skill: $skill}'
}
run_gate() {
    out=$(printf '%s' "$1" | bash "$gate" 2> "$work/err")
    rc=$?
    err=$(cat "$work/err")
}
denied() {
    [ "$rc" -eq 0 ] && jq -e '.hookSpecificOutput
        | .hookEventName == "PreToolUse"
            and .permissionDecision == "deny"
            and (.permissionDecisionReason
                 | contains("rust-playbook:rust-implementer"))' \
        <<< "$out" > /dev/null
}
allowed() {
    [ "$rc" -eq 0 ] && [ -z "$out" ]
}

run_gate "$(gate_payload gate-1 Write "$(write_of "$crate/src/lib.rs")")"
check "the gate denies a .rs write in a Cargo project before any skill" denied

run_gate "$(gate_payload gate-1 Edit "$(write_of "$crate/src/lib.rs")")"
check "the gate denies an Edit of a .rs file the same way" denied

run_gate "$(gate_payload gate-1 Write "$(write_of "$crate/README.md")")"
check "the gate lets a file that is not Rust through" allowed

run_gate "$(gate_payload gate-1 Write "$(write_of "$plain/scratch.rs")")"
check "the gate lets a .rs file outside a Cargo project through" allowed

run_gate "$(gate_payload gate-1 Write \
    "$(write_of "$crate/src/new dir/deep/mod.rs")")"
check "a .rs file in a missing directory of a Cargo project is denied" denied

for skill in rust-playbook:rust-workflow rust-playbook:rust-foo \
    superpowers:brainstorming; do
    run_gate "$(gate_payload gate-1 Skill "$(skill_of "$skill")")"
    check "the gate lets the Skill call $skill through" allowed
    run_gate "$(gate_payload gate-1 Write "$(write_of "$crate/src/lib.rs")")"
    check "$skill does not unlock writing Rust" denied
done

run_gate "$(gate_payload gate-1 Skill \
    "$(skill_of rust-playbook:rust-code-style)")"
check "the gate lets the Skill call of a topic skill through" allowed
run_gate "$(gate_payload gate-1 Write "$(write_of "$crate/src/lib.rs")")"
check "a topic skill unlocks writing Rust in the same context" allowed

run_gate "$(gate_payload gate-2 Skill "$(skill_of rust-testing)")"
run_gate "$(gate_payload gate-2 Write "$(write_of "$crate/src/lib.rs")")"
check "a topic skill named without the plugin prefix also counts" allowed

run_gate "$(gate_payload gate-1 Write "$(write_of "$crate/src/lib.rs")" \
    helper general-purpose)"
check "a skill of the main session does not unlock a subagent" denied

run_gate "$(gate_payload gate-1 Write "$(write_of "$crate/src/lib.rs")" \
    impl rust-playbook:rust-implementer)"
check "a rust-playbook role writes Rust without loading a skill" allowed

run_gate "$(gate_payload gate-3 Write "$(write_of "$crate/src/lib.rs")")"
check "a skill of one session does not unlock another" denied

run_gate "$(jq -n '{hook_event_name: "UserPromptExpansion",
    session_id: "gate-3", expansion_type: "slash_command",
    command_name: "rust-playbook:rust-testing", command_source: "plugin",
    prompt: "/rust-playbook:rust-testing"}')"
check "UserPromptExpansion prints nothing" allowed
run_gate "$(gate_payload gate-3 Write "$(write_of "$crate/src/lib.rs")")"
check "a skill typed as a slash command unlocks writing Rust" allowed

# A fork inherits the context of the main session with its skills.
run_gate "$(gate_payload gate-1 Write "$(write_of "$crate/src/lib.rs")" \
    fork-1 fork)"
check "a fork writes Rust once the main session has a topic skill" allowed

run_gate "$(gate_payload gate-5 Write "$(write_of "$crate/src/lib.rs")" \
    fork-2 fork)"
check "a fork of a session without a topic skill is denied" denied

# The gate cannot tell whether an agent of the user or of another plugin
# can load a skill or has one preloaded, so it does not judge such agents.
run_gate "$(gate_payload gate-5 Write "$(write_of "$crate/src/lib.rs")" \
    custom-1 team:rust-writer)"
check "an agent the gate cannot judge writes Rust" allowed

mkdir -p "$work/readonly-data/stamps"
chmod 555 "$work/readonly-data/stamps"
out=$(gate_payload gate-6 Write "$(write_of "$crate/src/lib.rs")" \
    | RUST_PLAYBOOK_HOOK_DATA="$work/readonly-data" bash "$gate" \
        2> "$work/err")
rc=$?
check "the gate lets writes through when it cannot record a skill" allowed
chmod 755 "$work/readonly-data/stamps"

mkdir -p "$work/broken/claude-code"
cp "$gate" "$work/broken/claude-code/skill-gate.sh"
out=$(gate_payload gate-6 Write "$(write_of "$crate/src/lib.rs")" \
    | bash "$work/broken/claude-code/skill-gate.sh" 2> "$work/err")
rc=$?
check "the gate lets writes through when the plugin has no skills" allowed

check_claude_gate() {
    local config="$repo/claude-code/hooks.json" command result
    jq -e '.hooks.PreToolUse[]
        | select(.matcher == "Write|Edit|Skill")' "$config" > /dev/null \
        || return 1
    jq -e '.hooks.UserPromptExpansion | length > 0' "$config" > /dev/null \
        || return 1
    command=$(jq -er '.hooks.PreToolUse[]
        | select(.matcher == "Write|Edit|Skill") | .hooks[0].command' \
        "$config") || return 1
    result=$(gate_payload gate-4 Write "$(write_of "$crate/src/lib.rs")" \
        | env -u RUST_PLAYBOOK_HOOK_DATA CLAUDE_PLUGIN_ROOT="$repo" \
            CLAUDE_PLUGIN_DATA="$work/claude-gate" bash -c "$command") \
        || return 1
    out=$result rc=0 denied && [ -d "$work/claude-gate/stamps" ]
}
check "Claude Code sends Write, Edit and Skill through the skill gate" \
    check_claude_gate
check "the skill gate ships in the Claude Code package" \
    grep -qxF claude-code/skill-gate.sh "$repo/claude-code/package-files"

# A role often works in another worktree or repository than the session. The
# session is in $crate, whose files stay as they are.
session="session-dirs"
write_lib 'pub const fn answer() -> u8 {
    41
}'
elsewhere="$work/else where"
cargo new --lib --quiet --vcs none --name elsewhere "$elsewhere"
printf '\n[workspace]\n\n[workspace.metadata.rust-playbook]\nhooks = true\n' \
    >> "$elsewhere/Cargo.toml"
run "$(payload SessionStart "$crate")"

# stop_after TOOL INPUT_JSON [AGENT_ID]: a subagent starts, breaks the crate
# elsewhere by a shell command, makes the tool call and stops.
stop_after() {
    local agent=${3-worker}
    [ -n "$agent" ] && run "$(payload SubagentStart "$crate" "$agent")"
    sleep 0.1
    echo 'pub fn  unformatted() {}' > "$elsewhere/src/lib.rs"
    run "$(tool_payload "$crate" "$1" "$2" "$agent")"
    if [ -n "$agent" ]; then
        run "$(payload SubagentStop "$crate" "$agent")"
    else
        run "$(payload Stop "$crate")"
    fi
}
command_input() {
    jq -n --arg command "$1" '{command: $command}'
}
finds_the_change() {
    [ "$rc" -eq 2 ] && grep -q "checks failed in $elsewhere" <<< "$err"
}

stop_after Bash "$(command_input "cd \"$elsewhere\" && nice cargo test -q")"
check "SubagentStop checks the workspace where the subagent ran cargo" \
    finds_the_change
stop_after Bash "$(command_input "(cd '../else where/src'; cargo fmt)")" second
check "SubagentStop finds a directory relative to the session" \
    finds_the_change
stop_after Write "$(jq -n --arg path "$elsewhere/src/lib.rs" \
    '{file_path: $path}')" third
check "SubagentStop checks the workspace of a written file" finds_the_change
stop_after Bash "$(command_input "cd \"$elsewhere\" && cat src/lib.rs")" fourth
check "SubagentStop leaves out a workspace without cargo and writes" \
    test "$rc" -eq 0
stop_after Bash "$(command_input "cd \"$elsewhere\" && cargo test -q")" ""
check "Stop of the main session checks only its own workspace" \
    test "$rc" -eq 0

# Nothing has changed there since the subagent started.
run "$(payload SubagentStart "$crate" reader)"
run "$(tool_payload "$crate" Bash \
    "$(command_input "cd \"$elsewhere\" && cargo test")" reader)"
run "$(payload SubagentStop "$crate" reader)"
check "SubagentStop skips a workspace that has not changed" \
    bash -c '[ "$1" -eq 0 ] && grep -qF "skip: no changes: $3" <<< "$2"' \
    _ "$rc" "$err" "$elsewhere"

# ci/check.sh leaves this mark when it has passed.
run "$(payload SubagentStart "$crate" passed)"
sleep 0.1
touch "$elsewhere/src/lib.rs"
sleep 0.1
mkdir -p "$elsewhere/target"
touch "$elsewhere/target/rust-playbook-passed"
run "$(tool_payload "$crate" Bash \
    "$(command_input "cd \"$elsewhere\" && sh ci/check.sh # cargo")" passed)"
run "$(payload SubagentStop "$crate" passed)"
check "SubagentStop does not repeat a passed ci/check.sh" \
    bash -c '[ "$1" -eq 0 ] && grep -qF "skip: no changes: $3" <<< "$2"' \
    _ "$rc" "$err" "$elsewhere"

echo 'pub fn formatted() {}' > "$elsewhere/src/lib.rs"
run "$(payload SubagentStop "$crate" passed)"
check "SubagentStop checks what changed after a passed ci/check.sh" \
    bash -c '[ "$1" -eq 0 ] && grep -qF "check: passed: $3" <<< "$2"' \
    _ "$rc" "$err" "$elsewhere"
run "$(payload SubagentStop "$crate" fifth)"
run "$(payload SubagentStop "$crate" passed)"
check "a passed check is not repeated for the same files" \
    bash -c '[ "$1" -eq 0 ] && grep -qF "skip: no changes: $3" <<< "$2"' \
    _ "$rc" "$err" "$elsewhere"

# One full run at a time in a repository: the hook and ci/check.sh share a
# lock, and so do the worktrees.
session="session-lock"
locked="$work/locked"
cargo new --lib --quiet --vcs none --name locked "$locked"
printf '\n[workspace]\n\n[workspace.metadata.rust-playbook]\nhooks = true\n' \
    >> "$locked/Cargo.toml"
git -c init.defaultBranch=main init --quiet "$locked"
git -C "$locked" add --all
git -C "$locked" -c user.name=test -c user.email=test@example.test \
    commit --quiet --no-verify --message init
git -C "$locked" worktree add --quiet --detach "$work/neighbor"
lock="$locked/.git/rust-playbook-check"

# hold SECONDS: holds the lock from another process, returns once it has it.
hold() {
    rm -f "$work/held"
    if command -v lockf > /dev/null 2>&1; then
        lockf -k "$lock" sh -c "touch '$work/held'; sleep $1; rm '$work/held'" &
    else
        flock -o "$lock" sh -c "touch '$work/held'; sleep $1; rm '$work/held'" &
    fi
    until [ -e "$work/held" ]; do sleep 0.1; done
}
# lock_is_free: takes the lock without waiting and lets it go.
lock_is_free() {
    if command -v lockf > /dev/null 2>&1; then
        lockf -s -t 0 -k "$lock" true
    else
        flock -n "$lock" true
    fi
}

run "$(payload SessionStart "$work/neighbor")"
sleep 1
echo 'pub fn  unformatted() {}' > "$work/neighbor/src/lib.rs"
hold 30
holder=$!
RUST_PLAYBOOK_HOOK_LOCK_WAIT=1 run "$(payload Stop "$work/neighbor")"
check "Stop skips the checks while another worktree holds the lock" \
    bash -c '[ "$1" -eq 0 ] && grep -q "another run holds the lock" <<< "$3" &&
        jq -e ".systemMessage | contains(\"/neighbor\")" <<< "$2" > /dev/null' \
    _ "$rc" "$out" "$err"
pkill -P "$holder" 2> /dev/null
wait "$holder" 2> /dev/null
run "$(payload Stop "$work/neighbor")"
check "the next Stop checks the files left without checks" \
    bash -c '[ "$1" -eq 2 ] && grep -q "== cargo fmt" <<< "$2"' _ "$rc" "$err"

# The test of the crate fails while the lock is held.
printf '%s\n' '#[test]' 'fn the_lock_is_free() {' \
    "    let held = \"$work/held\";" \
    '    assert!(!std::path::Path::new(held).exists());' '}' \
    > "$work/neighbor/src/lib.rs"
hold 8
run "$(payload Stop "$work/neighbor")"
check "Stop waits for the lock and then checks" \
    bash -c '[ "$1" -eq 0 ] && [ -z "$2" ] &&
        grep -q "check: passed" <<< "$3"' _ "$rc" "$out" "$err"
wait

# The test leaves a process behind, as a server started by a test may do.
printf '%s\n' '#[test]' 'fn leaves_a_process() {' \
    '    let mut shell = std::process::Command::new("sh");' \
    "    let script = \"sleep 30 > /dev/null 2>&1 & echo \$! > '$work/left'\";" \
    '    assert!(shell.args(["-c", script]).status().unwrap().success());' \
    '}' > "$work/neighbor/src/lib.rs"
run "$(payload Stop "$work/neighbor")"
left_process_has_no_lock() {
    kill -0 "$(cat "$work/left")" && lock_is_free
}
check "a process left by a test does not keep the lock" \
    left_process_has_no_lock
kill "$(cat "$work/left")" 2> /dev/null

# The checks run only where the user turned them on, whatever the project says.
session="switch"
run "$(payload SessionStart "$crate")"
write_lib 'pub fn broken( -> u32 { 7 }'
touch -t 203001010000 "$crate/src/lib.rs"
rm "$switch"
for event in Stop SubagentStop; do
    run "$(payload "$event" "$crate")"
    check "$event checks nothing until the user turns the checks on" \
        bash -c '[ "$1" -eq 0 ] && [ -z "$2" ] &&
            grep -q "skip: the checks are off on this machine" <<< "$3"' \
        _ "$rc" "$out" "$err"
done
touch "$switch"
run "$(payload Stop "$crate")"
check "Stop checks the same project once they are on" \
    bash -c '[ "$1" -eq 2 ] && grep -q "cargo fmt" <<< "$2"' _ "$rc" "$err"

# findings-hook.sh prints nothing until the file with the findings exists.
findings_home="$work/findings-home"
mkdir -p "$findings_home"
rust_hook=$hook
hook="$repo/rust/hooks/findings-hook.sh"
run_findings() {
    HOME="$findings_home" run "$(payload "$@")"
}
prints_nothing() {
    [ "$rc" -eq 0 ] && [ -z "$out" ] && [ -z "$err" ]
}
# prints EVENT TEXT: the hook adds TEXT.md as the context of EVENT.
prints() {
    [ "$rc" -eq 0 ] && jq -e --arg event "$1" \
        --rawfile text "$repo/rust/hooks/findings/$2.md" '
        .hookSpecificOutput
        | .hookEventName == $event and .additionalContext == $text' \
        <<< "$out" > /dev/null
}

run_findings SessionStart "$crate"
check "findings: off for the session without the file" prints_nothing
run_findings SubagentStart "$crate" critic false rust-playbook:rust-critic
check "findings: off for a role without the file" prints_nothing

mkdir -p "$findings_home/.local/state/rust-playbook"
touch "$findings_home/.local/state/rust-playbook/playbook-findings.md"
run_findings SessionStart "$crate"
check "findings: the session is told where to write" \
    prints SessionStart session
for role in rust-architect rust-critic rust-implementer rust-reviewer \
    rust-tester; do
    run_findings SubagentStart "$crate" "$role" false "rust-playbook:$role"
    check "findings: $role adds the section" prints SubagentStart role
done
run_findings SubagentStart "$crate" scout false rust-dependency-scout
check "findings: rust-dependency-scout proposes notes for the catalog" \
    prints SubagentStart scout
run_findings SubagentStart "$crate" other
check "findings: another subagent gets nothing" prints_nothing
hook=$rust_hook

# registered MANIFEST ROOT_VAR EVENT: the client of MANIFEST runs the hook.
registered() {
    local config command
    config=$(jq -er '.hooks' "$repo/$1") || return 1
    command=$(jq -er --arg event "$3" '
        .hooks[$event][].hooks[].command
        | select(contains("findings-hook.sh"))' "$repo/$config") || return 1
    payload "$3" "$crate" critic false rust-critic \
        | env HOME="$findings_home" "$2=$repo" bash -c "$command" \
        | jq -e --arg event "$3" \
            '.hookSpecificOutput.hookEventName == $event' > /dev/null
}
for event in SessionStart SubagentStart; do
    check "findings: Claude Code runs the hook on $event" \
        registered .claude-plugin/plugin.json CLAUDE_PLUGIN_ROOT "$event"
    check "findings: Codex runs the hook on $event" \
        registered .codex-plugin/plugin.json PLUGIN_ROOT "$event"
done

if [ "$failures" -eq 0 ]; then
    echo "hooks: OK"
    exit 0
fi
echo "hooks: $failures failed"
exit 1
