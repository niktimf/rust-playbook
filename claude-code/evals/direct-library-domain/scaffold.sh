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
name = "library"
version = "0.1.0"
edition = "2024"
publish = false

[workspace]
members = ["."]
TOML

cat > src/main.rs <<'RUST'
fn main() {}
RUST

cat > README.md <<'MD'
# Library

A lending service for a small town library. The first milestone is the
domain model; storage, the HTTP API and notifications come later.
MD

cargo generate-lockfile --offline > /dev/null 2>&1 || true
