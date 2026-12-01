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

mkdir -p src

cat > Cargo.toml <<'TOML'
[package]
name = "accounts"
version = "0.1.0"
edition = "2024"
publish = false

[dependencies]
argon2 = "0.6.0"
secrecy = "0.10.3"
thiserror = "2"
TOML

cat > src/lib.rs <<'RUST'
//! User accounts with password login.

use std::collections::HashMap;

/// Accounts by email.
#[derive(Debug, Default)]
pub struct Accounts {
    /// PHC string of the password hash by email.
    by_email: HashMap<String, String>,
}
RUST

cargo generate-lockfile --offline > /dev/null 2>&1 || true
