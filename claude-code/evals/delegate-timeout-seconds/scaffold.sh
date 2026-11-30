#!/usr/bin/env bash
# Eval runs get an isolated HOME, where rustup finds no toolchain. Link the
# user's real rustup and cargo homes into it.
set -euo pipefail
# macOS has no getent; getpwuid in perl reads the user database on Linux
# and macOS alike.
real_home=$(perl -e 'print +(getpwuid $<)[7]')
for dir in .rustup .cargo; do
    [ -e "$HOME/$dir" ] || ln -s "$real_home/$dir" "$HOME/$dir"
done
cargo init --lib --quiet --vcs none --name app .
cat >> Cargo.toml <<'TOML'
TOML
cat > src/lib.rs <<'RUST'
//! Command line of the ssh client.

use std::time::Duration;

/// Builds the `-o` options for ssh.
#[must_use]
pub fn ssh_options(connect_timeout: Duration) -> Vec<String> {
    todo!()
}
RUST
