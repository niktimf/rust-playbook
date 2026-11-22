#!/usr/bin/env bash
# Render the shared role declarations in Claude Code's native format.
set -euo pipefail

adapter=$(cd "$(dirname "$0")" && pwd)
repo=$(cd "$adapter/../.." && pwd)
mode=${1:---write}
case "$mode" in
    --write) mkdir -p "$adapter/agents" ;;
    --check) ;;
    *) echo "Usage: bash vendors/claude-code/render-agents.sh [--write|--check]" >&2; exit 1 ;;
esac

render() {
    awk '
        NR == 1 && $0 == "---" { front = 1; print; next }
        front && $0 == "---" {
            if (read_only) print "disallowedTools: Edit, Write, NotebookEdit"
            front = 0
        }
        front && /^readOnly: / { read_only = ($2 == "true"); next }
        front && /^  - / { sub(/^  - /, "  - rust-playbook:") }
        { print }
    ' "$1"
}

agent_paths=()
for source in "$repo"/agents/*.md; do
    output="$adapter/agents/${source##*/}"
    agent_paths+=("./vendors/claude-code/agents/${source##*/}")
    if [ "$mode" = --check ]; then
        diff -u "$output" <(render "$source")
    else
        render "$source" > "$output"
    fi
done

if [ "$mode" = --check ]; then
    diff -u <(printf '%s\n' "${agent_paths[@]}") \
        <(jq -r '.agents[]' "$repo/.claude-plugin/plugin.json")
fi
