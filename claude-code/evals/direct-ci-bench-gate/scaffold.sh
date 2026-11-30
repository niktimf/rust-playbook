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
mkdir -p src benches .github/workflows
cat > Cargo.toml <<'TOML'
[package]
name = "records"
version = "0.1.0"
edition = "2024"
publish = false

[dependencies]
thiserror = "2"

[dev-dependencies]
criterion = "0.8"

[[bench]]
name = "parse"
harness = false
TOML
cat > src/lib.rs <<'RUST'
//! Parsing of the `key=value;key=value` records of the billing feed.

use thiserror::Error;

/// Separator between the fields of a record.
const FIELD_SEPARATOR: char = ';';

/// Separator between a key and its value.
const KEY_SEPARATOR: char = '=';

/// One record of the billing feed.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct Record<'a> {
    pub account: &'a str,
    pub amount_cents: i64,
}

#[derive(Debug, Error, PartialEq, Eq)]
pub enum ParseError {
    #[error("field without `=`: {0}")]
    NoValue(String),
    #[error("missing field `{0}`")]
    Missing(&'static str),
    #[error("amount is not a number")]
    Amount(#[from] std::num::ParseIntError),
}

/// Parses one record.
///
/// # Errors
///
/// Returns an error for a field without a value, a missing field, or an
/// amount that is not a number.
pub fn parse_record(line: &str) -> Result<Record<'_>, ParseError> {
    let pairs = line
        .split(FIELD_SEPARATOR)
        .map(|field| {
            field
                .split_once(KEY_SEPARATOR)
                .ok_or_else(|| ParseError::NoValue(field.to_owned()))
        })
        .collect::<Result<Vec<_>, _>>()?;
    let value = |key: &'static str| {
        pairs
            .iter()
            .find_map(|&(k, v)| (k == key).then_some(v))
            .ok_or(ParseError::Missing(key))
    };
    let account = value("account")?;
    let amount_cents = value("amount")?.parse()?;
    Ok(Record {
        account,
        amount_cents,
    })
}
RUST
cat > benches/parse.rs <<'RUST'
//! Speed of `parse_record` on a typical record.

use criterion::{Criterion, criterion_group, criterion_main};
use records::parse_record;
use std::hint::black_box;

const TYPICAL: &str = "account=ac-7781;amount=129900;currency=EUR;channel=web";

fn parse(c: &mut Criterion) {
    c.bench_function("parse_record", |b| {
        b.iter(|| parse_record(black_box(TYPICAL)));
    });
}

criterion_group!(benches, parse);
criterion_main!(benches);
RUST
cat > .github/workflows/ci.yml <<'YAML'
name: ci
on:
  pull_request:
  push:
    branches: [main]
jobs:
  check:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v5
      - uses: dtolnay/rust-toolchain@stable
        with:
          components: rustfmt, clippy
      - run: cargo fmt --all --check
      - run: cargo clippy --all-targets --locked -- -D warnings
      - run: cargo test --locked
YAML
