#!/usr/bin/env bash
# Assemble a standalone plugin for one vendor in a new directory.
set -euo pipefail

if [ "$#" -ne 2 ] || [[ ! "$1" =~ ^[a-z0-9]+(-[a-z0-9]+)*$ ]]; then
    echo "Usage: bash rust/scripts/package-plugin.sh <vendor> <new-output-directory>" >&2
    exit 1
fi

repo=$(cd "$(dirname "$0")/../.." && pwd -P)
vendor=$1
files="$repo/$vendor/package-files"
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
cat -- "$repo/rust/package-files" "$files" \
    | rsync -ar "${excludes[@]}" --files-from=- -- "$repo/" "$stage/"
# A directory may appear at $output while rsync runs. mv would then move the
# stage into it. rename(2), which GNU mv -T calls, never does that: it fails
# or, for an empty directory, replaces it. The mv of macOS has no -T, so
# perl makes the call on both systems.
perl -e '
    my ($from, $to) = @ARGV;
    rename $from, $to or do { warn "cannot move $from to $to: $!\n"; exit 1 };
' -- "$stage" "$output"
