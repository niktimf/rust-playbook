#!/usr/bin/env bash
# Run the vendor and shared cases against a temporary copy of the plugin.
set -euo pipefail

vendor=$(cd "$(dirname "$0")" && pwd)
repo=$(cd "$vendor/.." && pwd)
stage=$(mktemp -d)
trap 'rm -rf -- "$stage"' EXIT

plugin="$stage/plugin"
bash "$repo/rust/scripts/package-plugin.sh" claude-code "$plugin"
mkdir "$plugin/evals"
rsync -ar --exclude='target/' "$vendor/evals/" "$plugin/evals/vendor/"
rsync -ar --exclude='target/' "$repo/rust/evals/shared/" "$plugin/evals/shared/"

output_options=(--output-dir "$repo/rust/evals/results/claude-code-$(date -u +%Y%m%dT%H%M%SZ)-$$")
for option in "$@"; do
    case "$option" in
        --output-dir|--output-dir=*) output_options=(); break ;;
    esac
done
# bash before 4.4, /bin/bash of macOS among them, stops on an empty array
# under set -u, hence ${output_options[@]+...}.
claude plugin eval "$plugin" ${output_options[@]+"${output_options[@]}"} "$@"
