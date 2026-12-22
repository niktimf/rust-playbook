#!/usr/bin/env bash
# Skill gate of rust-playbook for Claude Code.
#
# PreToolUse on Write and Edit: a *.rs file inside a Cargo project (a
# Cargo.toml in its directory or above) is written only after a topic skill
# of rust-playbook has been loaded in the same context: the main session or
# one subagent. Otherwise the write is denied with a reason that names the
# skills and the rust-implementer agent. A topic skill is any rust-* skill
# of the plugin except rust-workflow, which routes the work and holds no
# cards for the code itself.
#
# PreToolUse on Skill and UserPromptExpansion (a skill typed as a slash
# command) record that a topic skill was loaded: a stamp per session and
# per subagent, next to the stamps of rust-hook.sh.
#
# The gate judges the main session, forks and the built-in subagents that
# can call Skill (general-purpose, claude). A fork inherits the context of
# the main session, so the stamp of the main session counts for it. Roles
# of the plugin (agent_type rust-playbook:*) get their skills preloaded
# from the frontmatter and write without a stamp. Any other agent, of the
# user or of another plugin, may lack the Skill tool or preload the skills
# itself, which no hook sees; the gate lets it write rather than deny it
# for good.
#
# The gate does not see files written through the shell or MCP tools. It
# runs no cargo and no code of the project, so it needs no opt-in. When it
# cannot record a stamp or finds no skills of the plugin, it lets writes
# through. Codex has no such gate: its PreToolUse input names neither the
# role nor a loaded skill.
set -uo pipefail

# Read before any exit: a client that still writes the payload when the gate
# is gone gets a broken pipe.
input=$(cat)
plugin_root=$(cd "$(dirname "$0")/.." 2> /dev/null && pwd) || exit 0
[ -d "$plugin_root/rust/skills" ] || exit 0
command -v jq > /dev/null 2>&1 || exit 0

event='' session='' agent='' agent_type='' tool='' path='' skill=''
IFS=$'\x1f' read -r event session agent agent_type tool path skill < <(jq -r '
    [.hook_event_name, .session_id, .agent_id, .agent_type, .tool_name,
     .tool_input.file_path,
     (if .hook_event_name == "UserPromptExpansion" then .command_name
      else .tool_input.skill end)]
    | map(. // "" | tostring) | join("\u001f")' <<< "$input" 2> /dev/null)

sanitize() {
    printf '%s' "$1" | tr -c 'A-Za-z0-9_.-' '_'
}
data=${RUST_PLAYBOOK_HOOK_DATA:-${XDG_STATE_HOME:-$HOME/.local/state}/rust-playbook}
stamps="$data/stamps"
mkdir -p "$stamps" 2> /dev/null || exit 0
[ -w "$stamps" ] || exit 0
session=$(sanitize "${session:-none}")
agent=$(sanitize "${agent:-main}")
skill_flag="$stamps/$session.skill.$agent"
main_flag="$stamps/$session.skill.main"

# topic_skill NAME: a rust-* skill of this plugin other than rust-workflow.
topic_skill() {
    local name=${1#rust-playbook:}
    case "$name" in
        rust-workflow) return 1 ;;
        rust-*) ;;
        *) return 1 ;;
    esac
    case "$name" in
        *[!a-z0-9-]*) return 1 ;;
    esac
    [ -f "$plugin_root/rust/skills/$name/SKILL.md" ]
}

# in_cargo_project PATH: a Cargo.toml in the directory of PATH or above.
# The directories need not exist yet: a new file may create them.
in_cargo_project() {
    local dir
    dir=$(dirname "$1")
    while :; do
        [ -f "$dir/Cargo.toml" ] && return 0
        [ "$dir" = / ] || [ "$dir" = . ] && return 1
        dir=$(dirname "$dir")
    done
}

case "$event:$tool" in
    UserPromptExpansion:* | PreToolUse:Skill)
        if topic_skill "$skill"; then
            touch "$skill_flag"
        fi
        exit 0
        ;;
    PreToolUse:Write | PreToolUse:Edit) ;;
    *) exit 0 ;;
esac

case "$path" in
    *.rs) ;;
    *) exit 0 ;;
esac
case "$agent_type" in
    '' | general-purpose | claude) ;;
    fork) [ -e "$main_flag" ] && exit 0 ;;
    *) exit 0 ;;
esac
[ -e "$skill_flag" ] && exit 0
in_cargo_project "$path" || exit 0

reason='rust-playbook: no topic skill of rust-playbook is loaded in this'
reason+=' context, so the cards for this Rust code are missing. Load the'
reason+=' skill for the task before writing: rust-domain-modeling for types'
reason+=' and states, rust-code-style for function bodies, constants and'
reason+=' comments, rust-testing for tests, rust-application-architecture'
reason+=' for crate boundaries, I/O, async and errors, rust-unsafe for'
reason+=' unsafe and FFI. Or hand the change to the'
reason+=' rust-playbook:rust-implementer agent. Then write the file again.'
jq -n --arg reason "$reason" '{hookSpecificOutput: {
    hookEventName: "PreToolUse",
    permissionDecision: "deny",
    permissionDecisionReason: $reason}}'
