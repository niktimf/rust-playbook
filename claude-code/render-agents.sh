#!/usr/bin/env bash
# Render the shared role declarations in Claude Code's native format.
set -euo pipefail

adapter=$(cd "$(dirname "$0")" && pwd)
repo=$(cd "$adapter/.." && pwd)
mode=${1:---write}
case "$mode" in
    --write) mkdir -p "$adapter/agents" ;;
    --check) ;;
    *) echo "Usage: bash claude-code/render-agents.sh [--write|--check]" >&2; exit 1 ;;
esac

# render SOURCE: the role in Claude Code's format. A YAML comment under the
# opening line names the source: the frontmatter does not reach the prompt.
render() {
    awk -v source="rust/agents/${1##*/}" '
        NR == 1 && $0 == "---" {
            front = 1
            print
            print "# Generated from " source " by"
            print "# claude-code/render-agents.sh. Edit the source and run the"
            print "# script again."
            next
        }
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
for source in "$repo"/rust/agents/*.md; do
    output="$adapter/agents/${source##*/}"
    agent_paths+=("./claude-code/agents/${source##*/}")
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
