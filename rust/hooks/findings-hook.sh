#!/usr/bin/env bash
# Collects contradictions in the cards of rust-playbook. Off by default: the
# hook prints nothing until this file exists.
#
#     ~/.local/state/rust-playbook/playbook-findings.md
#
# SubagentStart: asks a role of rust-playbook to end its report with a section
# on such contradictions. SessionStart: tells the main session to append the
# section to the file. Without the file neither the roles nor the session
# mention them. Its own script and not a part of rust-hook.sh: the core rules
# already take the whole context limit of one hook.
set -uo pipefail

# Read before any exit: a client that still writes the payload when the hook
# is gone gets a broken pipe.
input=$(cat)

[ -f "$HOME/.local/state/rust-playbook/playbook-findings.md" ] || exit 0
command -v jq > /dev/null 2>&1 || exit 0
texts=$(cd "$(dirname "$0")/findings" 2> /dev/null && pwd) || exit 0

event='' role=''
IFS=$'\x1f' read -r event role < <(jq -r '
    [.hook_event_name, .agent_type]
    | map(. // "" | tostring) | join("\u001f")' <<< "$input" 2> /dev/null)

case "$event" in
    SessionStart) text=session ;;
    SubagentStart)
        # Claude Code puts the name of the plugin before the role, Codex does
        # not. rust-researcher reads no cards.
        case "${role#rust-playbook:}" in
            rust-dependency-scout) text=scout ;;
            rust-architect | rust-critic | rust-implementer \
                | rust-reviewer | rust-tester) text=role ;;
            *) exit 0 ;;
        esac
        ;;
    *) exit 0 ;;
esac

[ -r "$texts/$text.md" ] || exit 0
jq -Rs --arg event "$event" \
    '{hookSpecificOutput: {hookEventName: $event, additionalContext: .}}' \
    "$texts/$text.md"
