#!/usr/bin/env bash
# Checks the Codex side of the plugin. Codex 0.160.0 removed its plugin
# validator (openai/codex#48604), so this script checks what Codex reads:
# - .codex-plugin/plugin.json parses and its skills and hooks paths exist;
# - the configured hook JSON parses and only names scripts that exist;
# - every skill passes Codex's own skill-creator quick_validate.py.
# Needs jq and python3 with PyYAML (quick_validate.py imports yaml).
set -uo pipefail

repo=$(cd "${1:-$(dirname "$0")/..}" && pwd) || exit 1
manifest="$repo/.codex-plugin/plugin.json"
validator="${CODEX_HOME:-$HOME/.codex}/skills/.system/skill-creator/scripts/quick_validate.py"
status=0

fail() {
    echo "FAIL $1" >&2
    status=1
}

jq -e '.name and .version' "$manifest" > /dev/null \
    || fail ".codex-plugin/plugin.json: invalid JSON or no name/version"
[ -e "$repo/plugin.json" ] \
    && fail "root plugin.json exists: Codex would load no plugin hooks"
for key in skills hooks; do
    path=$(jq -r --arg key "$key" '.[$key] // empty' "$manifest")
    [ -n "$path" ] && [ -e "$repo/$path" ] \
        || fail ".codex-plugin/plugin.json: $key path '$path' does not exist"
done

hooks="$repo/$(jq -r '.hooks' "$manifest")"
jq -e '.hooks | type == "object"' "$hooks" > /dev/null \
    || fail "$hooks: invalid hook configuration"
while IFS= read -r script; do
    [ -f "$repo/$script" ] || fail "$hooks: missing script $script"
done < <(jq -r '.hooks[][].hooks[].command' "$hooks" \
    | sed -nE 's/.*[$][{]PLUGIN_ROOT[}]\/([^"]+)".*/\1/p' | sort -u)

if [ -f "$validator" ]; then
    skills="$repo/$(jq -r '.skills' "$manifest")"
    for skill in "$skills"/*/; do
        python3 "$validator" "$skill" > /dev/null \
            || fail "$skill: $(python3 "$validator" "$skill" 2>&1 | tail -n 1)"
    done
else
    echo "skip: $validator not found" >&2
fi

[ "$status" -eq 0 ] && echo "codex: OK"
exit "$status"
