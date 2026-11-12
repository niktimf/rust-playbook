#!/usr/bin/env bash
# Checks that the text an agent reads is self-contained: skills, rules and
# agent definitions carry no web links and no pointers to private
# repositories. Sources of the practices are kept in notes/skill-sources.md.
# The articles under references/articles are copies of published texts and
# keep their links.
set -uo pipefail

repo=$(cd "$(dirname "$0")/.." && pwd)
cd "$repo" || exit 1

status=0
report() {
    local name=$1 pattern=$2 found
    found=$(grep -rnE "$pattern" skills rules agents --include='*.md' \
        | grep -v '/references/articles/')
    if [ -n "$found" ]; then
        printf '%s:\n%s\n' "$name" "$found" >&2
        status=1
    fi
}

report "web links in the text for agents" 'https?://'
report "pointers to private repositories" 'yp_project_work|chIP'

if [ "$status" -eq 0 ]; then
    echo "skills: OK"
fi
exit "$status"
