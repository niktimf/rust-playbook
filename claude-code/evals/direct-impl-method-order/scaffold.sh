#!/usr/bin/env bash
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
name = "throttle"
version = "0.1.0"
edition = "2024"
publish = false
TOML
cat > src/lib.rs <<'RUST'
//! Request throttling for the API gateway.

pub mod limiter;
RUST
cat > src/limiter.rs <<'RUST'
//! Token-bucket rate limiting.
RUST
cargo generate-lockfile --offline > /dev/null 2>&1 || true
