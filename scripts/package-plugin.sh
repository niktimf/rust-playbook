#!/usr/bin/env bash
# Assemble a standalone plugin for one vendor in a new directory.
set -euo pipefail

if [ "$#" -ne 2 ] || [[ ! "$1" =~ ^[a-z0-9]+(-[a-z0-9]+)*$ ]]; then
    echo "Usage: bash scripts/package-plugin.sh <vendor> <new-output-directory>" >&2
    exit 1
fi

repo=$(cd "$(dirname "$0")/.." && pwd -P)
vendor=$1
files="$repo/vendors/$vendor/package-files"
if [ ! -f "$files" ]; then
    echo "Unknown plugin vendor: $vendor" >&2
    exit 1
fi

parent=$(dirname -- "$2")
mkdir -p -- "$parent"
parent=$(cd "$parent" && pwd -P)
output="$parent/$(basename -- "$2")"
if [ -e "$output" ] || [ -L "$output" ]; then
    echo "Output already exists: $output" >&2
    exit 1
fi

stage=$(mktemp -d "$parent/.rust-playbook.XXXXXX")
trap 'rm -rf -- "$stage"' EXIT
excludes=(--exclude='target/' --exclude='__pycache__/')
if [[ "$stage" == "$repo/"* ]]; then
    excludes+=("--exclude=/${stage#"$repo/"}/")
fi
cat -- "$repo/vendors/common-files" "$files" \
    | rsync -ar "${excludes[@]}" --files-from=- -- "$repo/" "$stage/"
mv -T -- "$stage" "$output"
