#!/usr/bin/env sh
set -eu

script_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
plugin_root=$(dirname -- "$script_dir")
source_file="$plugin_root/rules/rust.md"
rules_dir="${CLAUDE_CONFIG_DIR:-$HOME/.claude}/rules"
target_file="$rules_dir/rust-playbook.md"

mkdir -p "$rules_dir"

if [ -L "$target_file" ]; then
    current_target=$(readlink "$target_file")
    if [ "$current_target" = "$source_file" ]; then
        echo "Rust playbook rules are already installed."
        exit 0
    fi

    echo "Refusing to replace existing symlink: $target_file" >&2
    exit 1
fi

if [ -e "$target_file" ]; then
    echo "Refusing to replace existing file: $target_file" >&2
    exit 1
fi

ln -s "$source_file" "$target_file"
echo "Installed Rust playbook rules at $target_file"
