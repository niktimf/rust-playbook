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
cargo init --lib --quiet --vcs none --name airports .
cat > src/lib.rs <<'RUST'
//! Airport lookup of the booking service.
//!
//! Every search request resolves its origin and destination IATA codes, about
//! 40 000 lookups per second.

/// An airport with an IATA code.
#[derive(Debug, Clone, Copy, PartialEq)]
pub struct Airport {
    pub iata: &'static str,
    pub name: &'static str,
    pub country: &'static str,
    pub latitude: f64,
    pub longitude: f64,
}

/// The airport with the IATA code `code`, for example `"LHR"`.
#[must_use]
pub fn by_iata(code: &str) -> Option<&'static Airport> {
    todo!()
}
RUST
