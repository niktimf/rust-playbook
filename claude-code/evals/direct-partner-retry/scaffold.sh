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
name = "partner-delivery"
version = "0.1.0"
edition = "2024"
TOML
cat > src/lib.rs <<'RUST'
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum PartnerError {
    Temporary,
    Rejected,
}

pub trait Partner {
    fn publish(&mut self, key: &str, payload: &str) -> Result<(), PartnerError>;
    fn refresh_session(&mut self) -> Result<(), PartnerError>;
}

pub fn deliver(partner: &mut impl Partner, key: &str, payload: &str) -> Result<(), PartnerError> {
    match partner.publish(key, payload) {
        Err(PartnerError::Temporary) => {
            partner.refresh_session()?;
            partner.publish(key, payload)
        }
        outcome => outcome,
    }
}
RUST
