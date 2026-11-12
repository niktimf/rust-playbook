#!/usr/bin/env bash
# Leaves the workspace empty: the session starts without a Cargo manifest, so
# the SessionStart hook has no workspace to attach the core rules to.
#
# Eval runs get an isolated HOME, where rustup finds no toolchain. Link the
# user's real rustup and cargo homes into it, so that the hooks of the plugin
# can run cargo.
set -euo pipefail
real_home=$(getent passwd "$(id -un)" | cut -d: -f6)
for dir in .rustup .cargo; do
    [ -e "$HOME/$dir" ] || ln -s "$real_home/$dir" "$HOME/$dir"
done
