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
thiserror = "2"
TOML
cat > src/lib.rs <<'RUST'
//! Measurement anchors.

use std::net::Ipv4Addr;

/// An entry of the API response as received.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct RawAnchor {
    /// Host name.
    pub fqdn: String,
    /// IPv4 address as text, may be empty or invalid.
    pub ip_v4: String,
}

/// A usable anchor.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct Anchor {
    /// Host name.
    pub fqdn: String,
    /// IPv4 address.
    pub ip: Ipv4Addr,
}

/// Why a raw entry is not a usable anchor.
#[derive(Debug, Clone, PartialEq, Eq, thiserror::Error)]
#[error("anchor {fqdn} has an invalid address {ip_v4:?}")]
pub struct InvalidAnchor {
    /// Host name.
    pub fqdn: String,
    /// The address text.
    pub ip_v4: String,
}

impl TryFrom<RawAnchor> for Anchor {
    type Error = InvalidAnchor;

    fn try_from(raw: RawAnchor) -> Result<Self, Self::Error> {
        match raw.ip_v4.parse() {
            Ok(ip) => Ok(Self { fqdn: raw.fqdn, ip }),
            Err(_) => Err(InvalidAnchor { fqdn: raw.fqdn, ip_v4: raw.ip_v4 }),
        }
    }
}

/// Converts the raw entries into anchors.
pub fn parse_anchors(raw: Vec<RawAnchor>) -> Vec<Anchor> {
    todo!()
}
RUST
