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
# The project sets `hooks = true`; the checks also need the switch of the user.
mkdir -p "$HOME/.local/state/rust-playbook"
touch "$HOME/.local/state/rust-playbook/checks-enabled"

mkdir -p src

cat > Cargo.toml <<'TOML'
[package]
name = "webhook-worker"
version = "0.1.0"
edition = "2024"
publish.workspace = true

[lints]
workspace = true

[dependencies]

[workspace]
members = ["."]

[workspace.package]
publish = false

[workspace.metadata.rust-playbook]
hooks = true

[workspace.lints.rust]
unsafe_code = "forbid"
missing_debug_implementations = "warn"

[workspace.lints.clippy]
pedantic = { level = "warn", priority = -1 }
nursery = { level = "warn", priority = -1 }
must_use_candidate = "allow"
unwrap_used = "warn"
expect_used = "warn"
panic = "warn"
todo = "warn"
unimplemented = "warn"
let_underscore_must_use = "warn"
unused_result_ok = "warn"
TOML

cat > clippy.toml <<'TOML'
allow-unwrap-in-tests = true
allow-expect-in-tests = true
allow-panic-in-tests = true
TOML

cat > src/lib.rs <<'RUST'
//! Delivery of webhooks to the URLs that customers register.

pub mod destination;
RUST

cat > src/destination.rs <<'RUST'
//! The check the delivery worker runs on a resolved address before it
//! connects.

use std::net::IpAddr;

/// Whether the worker may connect to `ip`.
pub const fn is_public(ip: IpAddr) -> bool {
    // Not implemented yet.
    let _ = ip;
    false
}
RUST
