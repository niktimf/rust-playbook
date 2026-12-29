#!/usr/bin/env bash
# Shared lifecycle hook for rust-playbook.
#
# SessionStart, SubagentStart: record when the session or the subagent
# started, so that Stop and SubagentStop check only Rust files changed after
# that moment or after the last passed check. With --inject-rules, also
# print rules/rust.md as additional context when the session works in a
# Cargo workspace, including when the agent reads code through the shell.
#
# The workspace is the one the working directory belongs to. A session may
# also start above it, in a repository that keeps its crate in a
# subdirectory: then the manifests up to three levels below are resolved to
# their workspace roots, and every root is handled on its own.
#
# PostToolUse: remembers the directories where a subagent runs cargo or
# writes a *.rs file or Cargo.toml. Its task often lies in another worktree
# or repository than the session, and SubagentStop checks these workspaces
# as well. The main session looks into directories of others, so its Stop
# checks only the workspace it works in.
#
# PostToolUse (with --inject-rules): a session that started
# without a workspace, for example in an empty directory, has no core rules.
# They are added once, after the first tool call that touches Rust: a write
# of Cargo.toml or of a *.rs file, or a cargo command.
#
# Stop, SubagentStop: when *.rs or Cargo files changed, run rustfmt, clippy
# with -D warnings, the tests and the check of crate levels; files that have
# not changed since the last passed check, of the hook or of ci/check.sh
# (target/rust-playbook-passed), are not checked again; where they are
# installed, also cargo playbook and the check for cycles between modules
# (cargo-modules). The tests run under nextest when it is installed and the
# workspace has .config/nextest.toml, otherwise with `cargo test`. On
# failure exit 2 with a report on stderr; the client sends it back to the
# agent. A turn that was already continued by this hook (stop_hook_active)
# is let through to avoid a loop. A role that only reads is let
# through too: what fails is the unfinished work of another agent.
#
# The checks execute code of the project (build scripts, procedural macros,
# tests) with the user's rights and outside any agent sandbox. So they are
# off until the user turns them on for the machine by creating the file
#
#     ~/.local/state/rust-playbook/checks-enabled
#
# and then run only in a workspace whose Cargo.toml contains
#
#     [workspace.metadata.rust-playbook]
#     hooks = true
#
# The key alone is not enough: it comes with the repository, and a cloned one
# would turn on the run of its own code.
#
# The checks hold a lock shared by all worktrees of the repository, the one
# templates/ci/check.sh takes: two full runs at a time slow each other down
# until tests with deadlines fail. When the lock is still taken after five
# minutes, the checks are left to the next Stop and the user gets a message.
#
# The hook never blocks outside such a workspace or when its own tools are
# missing. RUST_PLAYBOOK_HOOK_DEBUG=1 prints the decision to stderr.
set -uo pipefail

# Read before any exit: a client that still writes the payload when the hook
# is gone gets a broken pipe.
input=$(cat)

# Resolved before the hook changes into the working directory of the session:
# the path of the script may be relative.
plugin_root=$(cd "$(dirname "$0")/.." 2> /dev/null && pwd) || exit 0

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

field() {
    jq -r --arg key "$1" '.[$key] // empty | tostring' <<< "$input"
}

# One jq call for the fields every event needs: PostToolUse runs after each
# shell command and file write, so its path through the script stays short.
event='' cwd='' session='' agent=''
IFS=$'\x1f' read -r event cwd session agent < <(jq -r '
    [.hook_event_name, .cwd, .session_id, .agent_id]
    | map(. // "" | tostring) | join("\u001f")' <<< "$input" 2> /dev/null)

sanitize() {
    printf '%s' "$1" | tr -c 'A-Za-z0-9_.-' '_'
}
session=$(sanitize "$session")
agent=$(sanitize "$agent")

data=${RUST_PLAYBOOK_HOOK_DATA:-${XDG_STATE_HOME:-$HOME/.local/state}/rust-playbook}
stamps="$data/stamps"
mkdir -p "$stamps" 2> /dev/null || exit 0
# Exists once the session or the subagent has received the core rules.
core_flag="$stamps/${session:-none}.core.${agent:-main}"
# When the subagent started and where it ran cargo or wrote Rust.
agent_start="$stamps/${session:-none}.start.${agent:-main}"
agent_dirs="$stamps/${session:-none}.dirs.${agent:-main}"
if [ "$event" = "SubagentStart" ]; then
    touch "$agent_start"
fi

# remember_dirs: adds the directories of this tool call to $agent_dirs.
remember_dirs() {
    local dir
    [ -e "$agent_start" ] || touch "$agent_start"
    while IFS= read -r dir; do
        dir=$(cd "${cwd:-.}" 2> /dev/null && cd "$dir" 2> /dev/null && pwd -P) \
            || continue
        grep -qxF -- "$dir" "$agent_dirs" 2> /dev/null \
            || printf '%s\n' "$dir" >> "$agent_dirs"
    done < <(jq -r '.tool_input as $tool
        | if ($tool.file_path // "" | test("(^|/)Cargo\\.toml$|\\.rs$")) then
              $tool.file_path | sub("/[^/]*$"; "")
          elif ($tool.command // "" | test("\\bcargo\\b")) then
              [$tool.command
                  | scan("(?:^|[\\s;&|(])cd\\s+(\"[^\"]+\"|\u0027[^\u0027]+\u0027|[^\\s;&|)]+)")
                  | .[0] | gsub("[\"\u0027]"; "")]
              | if . == [] then "." else .[] end
          else empty end' <<< "$input" 2> /dev/null)
}

if [ "$event" = "PostToolUse" ]; then
    [ -n "$agent" ] && remember_dirs
    $inject_rules || exit 0
    [ -e "$core_flag" ] && exit 0
    touches_rust=$(jq -r '
        ((.tool_input.file_path // "") | test("(^|/)Cargo\\.toml$|\\.rs$"))
        or ((.tool_input.command // "") | test("\\bcargo\\b"))' \
        <<< "$input" 2> /dev/null)
    [ "$touches_rust" = "true" ] || exit 0
fi

[ -n "$cwd" ] || cwd=$PWD
cd "$cwd" 2> /dev/null || exit 0

# workspace_root DIR: prints the root of the workspace that DIR belongs to.
workspace_root() {
    local manifest
    manifest=$(cd "$1" 2> /dev/null && cargo locate-project --workspace \
        --message-format plain 2> /dev/null) || return 1
    dirname "$manifest"
}

roots=()
if root=$(workspace_root .); then
    roots=("$root")
else
    # Shorter paths come first, so a workspace root is seen before its member
    # crates, and the members are skipped without asking cargo. Hidden
    # directories, build output and node_modules are not searched.
    while IFS= read -r manifest; do
        # pwd -P: cargo reports roots with symlinks resolved, so a member
        # crate lies under its root only by its physical path.
        dir=$(cd "$(dirname "$manifest")" 2> /dev/null && pwd -P) || continue
        known=false
        # bash before 4.4, /bin/bash of macOS among them, stops on an empty
        # array under set -u, hence ${roots[@]+...}.
        for root in ${roots[@]+"${roots[@]}"}; do
            case "$dir/" in
                "$root"/*) known=true ;;
            esac
        done
        $known && continue
        root=$(workspace_root "$dir") || continue
        roots+=("$root")
    done < <(find . -maxdepth 3 \
        \( -name target -o -name node_modules -o -name '.?*' \) -prune \
        -o -name Cargo.toml -print 2> /dev/null \
        | awk '{ print length($0), $0 }' | sort -n | cut -d ' ' -f 2- \
        | head -n 40)
fi
# session_stamp_of ROOT, agent_stamp_of ROOT: stamp files of one workspace.
session_stamp_of() {
    printf '%s/%s.%s' "$stamps" "${session:-none}" \
        "$(printf '%s' "$1" | cksum | cut -d ' ' -f 1)"
}
agent_stamp_of() {
    printf '%s.%s' "$(session_stamp_of "$1")" "${agent:-none}"
}

if [ "$event" = "SubagentStop" ] && [ -r "$agent_dirs" ]; then
    while IFS= read -r dir; do
        root=$(workspace_root "$dir") || continue
        known=false
        for other in ${roots[@]+"${roots[@]}"}; do
            [ "$other" = "$root" ] && known=true
        done
        $known && continue
        roots+=("$root")
        stamp=$(agent_stamp_of "$root")
        [ -e "$stamp" ] || touch -r "$agent_start" "$stamp"
    done < "$agent_dirs"
fi
[ "${#roots[@]}" -gt 0 ] || exit 0

print_rules() {
    local rules="$plugin_root/rules/rust.md"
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
        for root in "${roots[@]}"; do
            session_stamp=$(session_stamp_of "$root")
            [ -e "$session_stamp" ] || touch "$session_stamp"
        done
        find "$stamps" -type f -mtime +30 -delete 2> /dev/null
        if $inject_rules; then
            print_rules SessionStart
            touch "$core_flag"
        fi
        exit 0
        ;;
    SubagentStart)
        for root in "${roots[@]}"; do
            session_stamp=$(session_stamp_of "$root")
            [ -e "$session_stamp" ] || touch "$session_stamp"
            touch "$(agent_stamp_of "$root")"
        done
        if $inject_rules; then
            print_rules SubagentStart
            touch "$core_flag"
        fi
        exit 0
        ;;
    PostToolUse)
        # The stamp makes the next Stop check what is written from now on.
        for root in "${roots[@]}"; do
            session_stamp=$(session_stamp_of "$root")
            [ -e "$session_stamp" ] || touch "$session_stamp"
        done
        print_rules PostToolUse
        touch "$core_flag"
        exit 0
        ;;
    Stop | SubagentStop) ;;
    *) exit 0 ;;
esac

finish() {
    if [ "$event" = "SubagentStop" ]; then
        for root in "${roots[@]}"; do
            rm -f "$(agent_stamp_of "$root")"
        done
    fi
    exit "$1"
}

# read_only_role: the subagent is a role of the plugin that changes no code,
# the ones with readOnly in rust/agents/. Claude Code puts the name of the
# plugin before the role, Codex does not.
read_only_role() {
    local role
    role=$(field agent_type)
    case "${role#rust-playbook:}" in
        rust-critic | rust-dependency-scout | rust-researcher \
            | rust-reviewer) return 0 ;;
    esac
    return 1
}

if [ ! -f "$HOME/.local/state/rust-playbook/checks-enabled" ]; then
    debug "skip: the checks are off on this machine"
    finish 0
fi

if [ "$event" = "SubagentStop" ] && read_only_role; then
    debug "skip: a role that only reads"
    finish 0
fi

if [ "$(field stop_hook_active)" = "true" ]; then
    debug "skip: already continued once"
    finish 0
fi

report=$(mktemp)
started=
trap 'rm -f "$report" "$started"' EXIT

root_failed=false
run_check() {
    local output status lines
    # Descriptor 9 holds the lock: a process that outlives the check must
    # not keep it.
    output=$("$@" 2>&1 9>&-)
    status=$?
    [ "$status" -eq 0 ] && return 0
    root_failed=true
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

# project_tests: runs the tests of the workspace in the current directory.
# `cargo test` does not read .config/nextest.toml: tests that a group in it
# keeps apart would run at the same time and fail. So a workspace with this
# file is tested under nextest, where it is installed.
project_tests() {
    if [ ! -f .config/nextest.toml ] \
        || ! command -v cargo-nextest > /dev/null 2>&1; then
        run_check cargo test --workspace --quiet
        return
    fi
    # The agent is sent back only once, so the report names every failure. A
    # workspace without tests passes, as with `cargo test`.
    run_check cargo nextest run --workspace --cargo-quiet \
        --status-level fail --no-fail-fast --no-tests pass
    # nextest does not run the examples in the docs, and `cargo test --doc`
    # fails in a workspace that has only binaries.
    if cargo metadata --no-deps --format-version 1 --offline 2> /dev/null \
        | jq -e 'any(.packages[].targets[]; .doctest)' > /dev/null; then
        run_check cargo test --workspace --doc --quiet
    fi
}

# module_cycles: fails when the modules of a lib or bin target of the
# workspace in the current directory form a cycle, and names the modules of
# the cycle. cargo-modules builds the graph of `use` between modules, tsort
# finds a cycle in it; the same check as in templates/ci/check.sh.
module_cycles() {
    local targets package target name graph cycle status=0
    targets=$(cargo metadata --no-deps --format-version 1 --offline \
        | jq -r '.packages[] | .name as $package | .targets[]
            | if any(.kind[]; . == "bin") then "\($package) --bin \(.name)"
              elif any(.kind[]; test("lib|proc-macro")) then
                  "\($package) --lib"
              else empty end') || return 1
    graph=$(mktemp) || return 0
    while read -r package target name; do
        [ -n "$package" ] || continue
        if ! cargo modules dependencies \
            --package "$package" $target ${name:+"$name"} \
            --no-externs --no-sysroot --no-fns --no-types --no-traits \
            --no-owns > "$graph" < /dev/null; then
            status=1
            continue
        fi
        # On a cycle GNU tsort fails, BSD tsort only writes to stderr.
        cycle=$(awk '$2 == "->" { gsub(/"/, ""); print $1, $3 }' "$graph" \
            | tsort 2>&1 > /dev/null)
        if [ -n "$cycle" ]; then
            printf 'module cycle in %s %s%s:\n%s\n' "$package" "$target" \
                "${name:+ $name}" "$cycle"
            status=1
        fi
    done <<< "$targets"
    rm -f "$graph"
    return "$status"
}

# crate_levels: when the crates of the workspace in the current directory
# lie in crates/<level>/<name>, fails on a crate that takes a level above
# its own or lies outside a known level, and names both crates. The jq
# program repeats the crate level block of templates/ci/check.sh;
# scripts/check-hooks.sh checks that both stay the same.
crate_levels() {
    local levels
    levels=$(cargo metadata --no-deps --format-version 1 --offline \
        | jq -r '
    def level($root):
        if startswith($root + "/crates/")
        then ltrimstr($root + "/crates/") | split("/")[0]
        else "" end;
    .workspace_root as $root
    | {core: ["core"], io: ["core", "io"], app: ["core", "io", "app"],
       bin: ["core", "io", "app", "bin"],
       dev: ["core", "io", "app", "bin", "dev"]}
        as $allowed
    | select(any(.packages[]; $allowed[.manifest_path | level($root)]))
    | .packages[] | .name as $package
    | (.manifest_path | level($root)) as $from
    | if $allowed[$from] == null
      then "\($package) is not in crates/<level>/"
      else .dependencies[]
        | select(.kind != "dev"
            and (.path // "" | startswith($root + "/crates/")))
        | (.path | level($root)) as $to
        | select($allowed[$from] | index($to) | not)
        | "\($package) (\($from)) takes \(.name) (\($to))"
      end') || return 1
    [ -z "$levels" ] && return 0
    printf 'crate levels:\n%s\n' "$levels"
    return 1
}

# core_configs: fails when a crate in crates/core/ of the workspace in the
# current directory has no clippy.toml or deny.toml of its own, and names the
# crate and the template to copy; the same check as in templates/ci/check.sh.
core_configs() {
    local crates crate config status=0
    crates=$(cargo metadata --no-deps --format-version 1 --offline \
        | jq -r '(.workspace_root + "/crates/core/") as $core
            | .packages[].manifest_path | rtrimstr("/Cargo.toml")
            | select(startswith($core))') || return 1
    while IFS= read -r crate; do
        [ -n "$crate" ] || continue
        for config in clippy deny; do
            [ -f "$crate/$config.toml" ] && continue
            printf '%s has no %s.toml: copy templates/core-%s.toml\n' \
                "${crate#"$PWD"/}" "$config" "$config"
            status=1
        done
    done <<< "$crates"
    return "$status"
}

# The hook has ten minutes for everything, half of them may pass in the queue.
lock_wait=${RUST_PLAYBOOK_HOOK_LOCK_WAIT:-300}
lock_held=
# take_lock: takes the lock of the repository of the current directory on
# descriptor 9 and keeps it until the hook ends. Fails only when another run
# has not let it go in time; without git, lockf (macOS) or flock (Linux) the
# checks run without a lock.
take_lock() {
    local lock left status=0
    lock=$(git rev-parse --path-format=absolute --git-common-dir \
        2> /dev/null)/rust-playbook-check || return 0
    [ "$lock" = "$lock_held" ] && return 0
    { exec 9> "$lock"; } 2> /dev/null || return 0
    lock_held=$lock
    left=$((lock_wait > SECONDS ? lock_wait - SECONDS : 0))
    if command -v lockf > /dev/null 2>&1; then
        lockf -s -t "$left" 9 2> /dev/null || status=$?
    elif command -v flock > /dev/null 2>&1; then
        flock -E 75 -w "$left" 9 2> /dev/null || status=$?
    fi
    # Any other status is a tool that cannot lock a descriptor.
    [ "$status" -ne 75 ] && return 0
    lock_held=
    return 1
}

failed_roots=()
busy_roots=()
# check_root ROOT: runs the checks in one workspace when it opted in and its
# Rust files changed after the stamp.
check_root() {
    local root=$1 session_stamp agent_stamp stamp passed changed
    session_stamp=$(session_stamp_of "$root")
    agent_stamp=$(agent_stamp_of "$root")
    stamp=$session_stamp
    if [ "$event" = "SubagentStop" ] && [ -e "$agent_stamp" ]; then
        stamp=$agent_stamp
    fi
    cd "$root" || return 0
    # The checks execute build scripts, procedural macros and tests of the
    # project, so they run only in a workspace that opts in explicitly.
    if ! cargo metadata --no-deps --format-version 1 --offline 2> /dev/null \
        | jq -e '.metadata["rust-playbook"].hooks == true' > /dev/null; then
        debug "skip: workspace has not opted in: $root"
        return 0
    fi
    if [ ! -e "$stamp" ]; then
        touch "$session_stamp"
        debug "skip: no start time recorded: $root"
        return 0
    fi

    passed="$root/target/rust-playbook-passed"
    [ -e "$passed" ] || passed=$stamp
    changed=$(find "$root" \( -path "$root/target" -o -name .git \) -prune -o \
        -type f \( -name '*.rs' -o -name Cargo.toml -o -name Cargo.lock \
        -o -name clippy.toml -o -name rustfmt.toml \
        -o -name nextest.toml \) \
        -newer "$stamp" -newer "$passed" -print -quit 2> /dev/null)
    if [ -z "$changed" ]; then
        debug "skip: no changes: $root"
        return 0
    fi

    if ! take_lock; then
        busy_roots+=("$root")
        debug "skip: another run holds the lock: $root"
        return 0
    fi

    started=$(mktemp "$stamps/.started.XXXXXX") || return 0
    root_failed=false
    if [ "${#roots[@]}" -gt 1 ]; then
        printf '\n-- workspace %s\n' "$root" >> "$report"
    fi
    run_check cargo fmt --all --check -- --color never
    run_check cargo clippy --workspace --all-targets --all-features --quiet \
        -- -D warnings
    project_tests
    run_check crate_levels
    run_check core_configs
    # cargo-playbook reads the sources only and takes its limits from
    # [workspace.metadata.playbook]; the check runs where it is installed.
    if command -v cargo-playbook > /dev/null 2>&1; then
        run_check cargo playbook
    fi
    if command -v cargo-modules > /dev/null 2>&1; then
        run_check module_cycles
    fi

    if $root_failed; then
        rm -f "$started"
        failed_roots+=("$root")
        debug "check: failed: $root"
    else
        mkdir -p target && touch -r "$started" target/rust-playbook-passed
        mv -f "$started" "$session_stamp"
        debug "check: passed: $root"
    fi
    started=
}

for root in "${roots[@]}"; do
    check_root "$root"
done

if [ "${#failed_roots[@]}" -eq 0 ]; then
    if [ "${#busy_roots[@]}" -gt 0 ]; then
        jq -n --arg roots "${busy_roots[*]}" '{systemMessage:
            ("rust-playbook: no checks in \($roots), another run in this"
             + " repository was still going. The next stop checks it.")}'
    fi
    finish 0
fi

{
    printf 'rust-playbook: Rust checks failed in %s.\n' "${failed_roots[*]}"
    printf 'Fix the problems below before you finish. Run `cargo fmt --all`'
    printf ' for formatting; clippy warnings count as errors. If a failure is'
    printf ' not caused by your change, for example a test that needs a'
    printf ' running database, say so explicitly and stop.\n'
    head -c 6000 "$report"
    if [ "$(wc -c < "$report")" -gt 6000 ]; then
        printf '\n... report truncated ...\n'
    fi
} >&2
finish 2
