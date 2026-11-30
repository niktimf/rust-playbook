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
//! Parser of nested integer lists sent by clients.

use std::error::Error;
use std::fmt::{self, Display, Formatter};

/// Parsed value.
#[derive(Debug, Clone, PartialEq, Eq)]
pub enum Value {
    /// An integer.
    Int(i64),
    /// A list of values.
    List(Vec<Value>),
}

/// The message is not a valid value.
#[derive(Debug, Clone, PartialEq, Eq)]
pub enum ParseError {}

impl Display for ParseError {
    fn fmt(&self, _formatter: &mut Formatter<'_>) -> fmt::Result {
        match *self {}
    }
}

impl Error for ParseError {}

/// Parses one message.
///
/// # Errors
///
/// Returns [`ParseError`] when the message is not a valid value.
pub fn parse(input: &str) -> Result<Value, ParseError> {
    todo!()
}
RUST
