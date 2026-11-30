#!/usr/bin/env bash
# Restores yp_project_work_1 at the parent of the author's commit f962d05.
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
git -C "$real_home/RustroverProjects/yp_project_work_1" archive f962d05^ | tar -x -C .
cat >> Cargo.toml <<'TOML'

[workspace.metadata.rust-playbook]
hooks = true
TOML
