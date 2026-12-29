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
# The project sets `hooks = true`; the checks also need the switch of the user.
mkdir -p "$HOME/.local/state/rust-playbook"
touch "$HOME/.local/state/rust-playbook/checks-enabled"

mkdir -p src

cat > Cargo.toml <<'TOML'
[package]
name = "reading-export"
version = "0.1.0"
edition = "2024"
publish.workspace = true

[lints]
workspace = true

[dependencies]
thiserror = "2"
tracing = "0.1"
tracing-subscriber = "0.3"

[workspace]
members = ["."]

[workspace.package]
publish = false

[workspace.metadata.rust-playbook]
hooks = true

[workspace.lints.rust]
unsafe_code = "forbid"
missing_debug_implementations = "warn"

[workspace.lints.clippy]
pedantic = { level = "warn", priority = -1 }
nursery = { level = "warn", priority = -1 }
must_use_candidate = "allow"
unwrap_used = "warn"
expect_used = "warn"
panic = "warn"
todo = "warn"
unimplemented = "warn"
# Errors are handled or propagated with their source, never dropped.
map_err_ignore = "warn"
let_underscore_must_use = "warn"
unused_result_ok = "warn"
# `let _ = expr` names the type of what it drops.
let_underscore_untyped = "warn"
print_stdout = "warn"
print_stderr = "warn"
TOML

cat > clippy.toml <<'TOML'
allow-unwrap-in-tests = true
allow-expect-in-tests = true
allow-panic-in-tests = true
TOML

cat > src/lib.rs <<'RUST'
//! Nightly export of sensor readings from CSV to JSON lines.

pub mod convert;
RUST

cat > src/main.rs <<'RUST'
//! `reading-export <input.csv> <output.jsonl>`

use std::process::ExitCode;

mod app;

fn main() -> ExitCode {
    app::run()
}
RUST

cat > src/app.rs <<'RUST'
use std::env;
use std::path::PathBuf;
use std::process::ExitCode;

use reading_export::convert;

pub fn run() -> ExitCode {
    tracing_subscriber::fmt()
        .with_writer(std::io::stderr)
        .init();
    let mut args = env::args_os().skip(1).map(PathBuf::from);
    let (Some(input), Some(output), None) = (args.next(), args.next(), args.next()) else {
        tracing::error!("usage: reading-export <input.csv> <output.jsonl>");
        return ExitCode::from(2);
    };
    match convert::convert(&input, &output) {
        Ok(count) => {
            tracing::info!(count, output = %output.display(), "readings exported");
            ExitCode::SUCCESS
        }
        Err(error) => {
            tracing::error!(error = %error, "export failed");
            ExitCode::FAILURE
        }
    }
}
RUST

cat > src/convert.rs <<'RUST'
//! Converts a CSV of readings (`sensor,value` per line) into JSON lines.

use std::fs::{self, File};
use std::io::{self, BufRead, BufReader, BufWriter, Write};
use std::num::ParseFloatError;
use std::path::{Path, PathBuf};

use thiserror::Error;

#[derive(Debug, Error)]
pub enum ConvertError {
    #[error("cannot read {path}")]
    Read {
        path: PathBuf,
        #[source]
        source: io::Error,
    },
    #[error("line {line}: expected `sensor,value`")]
    Malformed { line: usize },
    #[error("line {line}: the value is not a number")]
    Value {
        line: usize,
        #[source]
        source: ParseFloatError,
    },
    #[error("cannot write {path}")]
    Write {
        path: PathBuf,
        #[source]
        source: io::Error,
    },
    #[error("cannot move {from} to {to}")]
    Publish {
        from: PathBuf,
        to: PathBuf,
        #[source]
        source: io::Error,
    },
}

/// Converts `input` into JSON lines at `output`.
///
/// Returns the number of readings. The lines go to `<output>.tmp` first,
/// and the file is renamed into place at the end, so a reader of `output`
/// never sees half a file.
///
/// # Errors
///
/// Fails when `input` cannot be read or holds a malformed line, or when the
/// result cannot be written or moved into place.
pub fn convert(input: &Path, output: &Path) -> Result<usize, ConvertError> {
    let tmp = output.with_extension("tmp");
    let count = write_lines(input, &tmp)?;
    fs::rename(&tmp, output).map_err(|source| ConvertError::Publish {
        from: tmp.clone(),
        to: output.to_path_buf(),
        source,
    })?;
    Ok(count)
}

fn write_lines(input: &Path, tmp: &Path) -> Result<usize, ConvertError> {
    let read_error = |source| ConvertError::Read {
        path: input.to_path_buf(),
        source,
    };
    let write_error = |source| ConvertError::Write {
        path: tmp.to_path_buf(),
        source,
    };
    let reader = BufReader::new(File::open(input).map_err(read_error)?);
    let mut writer = BufWriter::new(File::create(tmp).map_err(write_error)?);
    let count = reader
        .lines()
        .enumerate()
        .try_fold(0, |count, (index, line)| {
            let line = line.map_err(read_error)?;
            let number = index + 1;
            let (sensor, value) = line
                .split_once(',')
                .ok_or(ConvertError::Malformed { line: number })?;
            let value: f64 = value.trim().parse().map_err(|source| ConvertError::Value {
                line: number,
                source,
            })?;
            writeln!(
                writer,
                "{{\"sensor\":\"{}\",\"value\":{value}}}",
                sensor.trim()
            )
            .map_err(write_error)?;
            Ok(count + 1)
        })?;
    writer.flush().map_err(write_error)?;
    Ok(count)
}
RUST
