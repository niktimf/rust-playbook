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

mkdir -p src tests/cases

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

cat > tests/cases/README.md <<'MD'
# Conformance samples

Each `<name>.txt` is an input from the format specification. The file
`<name>.expected` next to it holds the exact output of `normalize`, or
`error: <message>` followed by a newline when the input must be rejected,
where `<message>` is the `Display` text of the error.
MD

printf 'Name = demo\nport= 8080\n' > tests/cases/basic.txt
printf 'name=demo\nport=8080\n' > tests/cases/basic.expected
printf '# service settings\n\nhost = example.org\n' > tests/cases/comments.txt
printf 'host=example.org\n' > tests/cases/comments.expected
printf 'zeta = 1\nalpha = 2\n' > tests/cases/sorted.txt
printf 'alpha=2\nzeta=1\n' > tests/cases/sorted.expected
printf '  key   =   value with spaces  \n' > tests/cases/spaces.txt
printf 'key=value with spaces\n' > tests/cases/spaces.expected
printf 'name demo\n' > tests/cases/missing-equals.txt
printf "error: line 1: missing '='\n" > tests/cases/missing-equals.expected
printf 'a = 1\nA = 2\n' > tests/cases/duplicate.txt
printf "error: line 2: duplicate key 'a'\n" > tests/cases/duplicate.expected
printf ' = 1\n' > tests/cases/empty-key.txt
printf 'error: line 1: empty key\n' > tests/cases/empty-key.expected

cargo generate-lockfile --offline > /dev/null 2>&1 || true
