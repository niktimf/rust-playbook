#!/usr/bin/env bash
# Eval runs get an isolated HOME, where rustup finds no toolchain. Link the
# user's real rustup and cargo homes into it.
set -euo pipefail
real_home=$(getent passwd "$(id -un)" | cut -d: -f6)
for dir in .rustup .cargo; do
    [ -e "$HOME/$dir" ] || ln -s "$real_home/$dir" "$HOME/$dir"
done
cargo init --lib --quiet --vcs none --name app .
cat >> Cargo.toml <<'TOML'
serde = { version = "1", features = ["derive"] }
serde_json = "1"
thiserror = "2"
TOML
cat > src/lib.rs <<'RUST'
//! Application configuration.

use std::path::Path;

/// Settings of the worker pool.
#[derive(Debug, Clone, PartialEq, Eq, serde::Deserialize)]
pub struct Config {
    /// Number of workers.
    pub workers: u8,
}

/// Loads the configuration file.
pub fn load_config(path: &Path) -> Result<Config, ConfigError> {
    todo!()
}
RUST
