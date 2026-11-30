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

mkdir -p src tests/inputs

cat > Cargo.toml <<'TOML'
[package]
name = "kvnorm"
version = "0.1.0"
edition = "2024"
publish = false
TOML

cat > src/lib.rs <<'RUST'
//! Normalizes `key = value` configuration files: keys are lowercased, both
//! sides are trimmed, comments and blank lines are dropped and the entries
//! are sorted by key.

use std::collections::BTreeMap;
use std::fmt;

#[derive(Debug, PartialEq, Eq)]
pub enum ParseError {
    MissingEquals { line: usize },
    EmptyKey { line: usize },
    DuplicateKey { key: String, line: usize },
}

impl fmt::Display for ParseError {
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        match self {
            Self::MissingEquals { line } => write!(f, "line {line}: missing '='"),
            Self::EmptyKey { line } => write!(f, "line {line}: empty key"),
            Self::DuplicateKey { key, line } => {
                write!(f, "line {line}: duplicate key '{key}'")
            }
        }
    }
}

impl std::error::Error for ParseError {}

/// Returns the normalized file: one `key=value` line per entry.
pub fn normalize(input: &str) -> Result<String, ParseError> {
    const COMMENT: char = '#';
    let entries = input
        .lines()
        .enumerate()
        .map(|(index, text)| (index + 1, text.trim()))
        .filter(|(_, text)| !text.is_empty() && !text.starts_with(COMMENT))
        .try_fold(BTreeMap::new(), |mut entries, (line, text)| {
            let (key, value) = text
                .split_once('=')
                .ok_or(ParseError::MissingEquals { line })?;
            let key = key.trim().to_lowercase();
            if key.is_empty() {
                return Err(ParseError::EmptyKey { line });
            }
            if entries.contains_key(&key) {
                return Err(ParseError::DuplicateKey { key, line });
            }
            entries.insert(key, value.trim().to_owned());
            Ok(entries)
        })?;
    Ok(entries
        .iter()
        .map(|(key, value)| format!("{key}={value}\n"))
        .collect())
}
RUST

printf 'Name = billing\nport= 8080\n# owner: payments\n' > tests/inputs/billing.conf
printf 'HOST = ledger.internal\nretries = 3\nTimeout = 5s\n' > tests/inputs/ledger.conf
printf 'zeta = 1\nalpha = 2\n\n' > tests/inputs/sorted.conf
printf 'name gateway\n' > tests/inputs/broken.conf
printf 'a = 1\nA = 2\n' > tests/inputs/duplicate.conf

cargo generate-lockfile --offline > /dev/null 2>&1 || true
