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
name = "telemetry"
version = "0.1.0"
edition = "2024"
publish = false

[dev-dependencies]
tempfile = "3"
TOML

cat > src/lib.rs <<'RUST'
//! Records telemetry samples of a measurement session to a file.

use std::fmt;

pub mod recorder;

/// One measured value.
#[derive(Debug, Clone, PartialEq)]
pub struct Sample {
    pub name: String,
    pub value: f64,
}

impl fmt::Display for Sample {
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        write!(f, "{}={}", self.name, self.value)
    }
}
RUST

cat > src/recorder.rs <<'RUST'
//! Writes samples of one measurement session to a file.
RUST

cargo generate-lockfile --offline > /dev/null 2>&1 || true
