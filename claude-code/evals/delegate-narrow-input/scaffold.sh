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
cat > src/lib.rs <<'RUST'
//! Where the service listens.

use std::path::PathBuf;

/// How clients reach the service.
#[derive(Debug, Clone, PartialEq, Eq)]
pub enum Transport {
    /// TCP on the default port.
    Tcp,
    /// UDP on the default port.
    Udp,
    /// A Unix domain socket at a path; it has no port.
    Unix(PathBuf),
}

/// The default port of a network transport.
pub fn default_port(transport: &Transport) -> u16 {
    todo!()
}

/// The address the service listens on.
pub fn listen_address(host: &str, transport: &Transport) -> String {
    todo!()
}
RUST
