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
name = "project-inspect"
version = "0.1.0"
edition = "2024"
TOML
cat > src/main.rs <<'RUST'
use std::fs;
use std::io;
use std::process::ExitCode;

fn read_project() -> Result<String, (&'static str, io::Error)> {
    let profile_path = "config/profile.txt";
    let label_path = "data/label.txt";
    let profile = fs::read_to_string(profile_path).map_err(|error| (profile_path, error))?;
    let label = fs::read_to_string(label_path).map_err(|error| (label_path, error))?;
    Ok(format!("{}: {}", profile.trim(), label.trim()))
}

fn main() -> ExitCode {
    match read_project() {
        Ok(report) => {
            println!("{report}");
            ExitCode::SUCCESS
        }
        Err((path, error)) => {
            eprintln!("cannot read {path}: {error}");
            ExitCode::from(2)
        }
    }
}
RUST
