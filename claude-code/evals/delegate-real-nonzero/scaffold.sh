#!/usr/bin/env bash
# Restores yp_project_work_6 at the parent of commit ba2698e, where the
# author replaced u32 with NonZeroU32 for values that cannot be zero. The
# workspace opts in to the rust-playbook hook.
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
git -C "$real_home/RustroverProjects/yp_project_work_6" archive ba2698e^ \
    | tar -x -C .
cat >> Cargo.toml <<'TOML'

[workspace.metadata.rust-playbook]
hooks = true
TOML
