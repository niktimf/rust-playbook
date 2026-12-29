#!/usr/bin/env bash
# Creates a std-only crate in the current directory. The workspace opts in to
# the rust-playbook hook, so the arm with the plugin runs its checks.
#
# Eval runs get an isolated HOME, where rustup finds no toolchain. Link the
# user's real rustup and cargo homes into it.
set -euo pipefail
# macOS has no getent; getpwuid in perl reads the user database on Linux
# and macOS alike.
real_home=$(perl -e 'print +(getpwuid $<)[7]')
for dir in .rustup .cargo; do
    [ -e "$HOME/$dir" ] || ln -s "$real_home/$dir" "$HOME/$dir"
done
# The project sets `hooks = true`; the checks also need the switch of the user.
mkdir -p "$HOME/.local/state/rust-playbook"
touch "$HOME/.local/state/rust-playbook/checks-enabled"
cargo init --lib --quiet --vcs none --name app .
cat >> Cargo.toml <<'TOML'

[workspace]

[workspace.metadata.rust-playbook]
hooks = true

[workspace.lints.clippy]
pedantic = { level = "warn", priority = -1 }
TOML
