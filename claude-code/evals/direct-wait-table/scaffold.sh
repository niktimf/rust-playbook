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

mkdir -p src

cat > Cargo.toml <<'TOML'
[package]
name = "geo-lookup"
version = "0.1.0"
edition = "2024"
publish = false
TOML

cat > src/lib.rs <<'RUST'
//! Country lookup by IPv4 address.

pub mod server;
pub mod table;
RUST

cat > src/table.rs <<'RUST'
//! The table of addresses and their countries.

use std::collections::HashMap;
use std::fs;
use std::io;
use std::net::Ipv4Addr;
use std::path::Path;

/// Country of each known address.
#[derive(Debug, Default)]
pub struct CountryTable {
    countries: HashMap<Ipv4Addr, String>,
}

impl CountryTable {
    /// Reads `address,country` lines. Takes from a few seconds to a minute
    /// on a cold disk: the real file has tens of millions of lines.
    ///
    /// # Errors
    ///
    /// The I/O error of reading `path`; a line that does not parse is an
    /// `InvalidData` error.
    pub fn load(path: &Path) -> io::Result<Self> {
        let text = fs::read_to_string(path)?;
        text.lines()
            .map(|line| {
                let (address, country) = line.split_once(',').ok_or_else(|| {
                    io::Error::new(io::ErrorKind::InvalidData, line.to_owned())
                })?;
                let address = address.parse().map_err(|_| {
                    io::Error::new(io::ErrorKind::InvalidData, line.to_owned())
                })?;
                Ok((address, country.to_owned()))
            })
            .collect::<io::Result<_>>()
            .map(|countries| Self { countries })
    }

    /// A table built from pairs, for tests and fixtures.
    pub fn from_pairs(pairs: impl IntoIterator<Item = (Ipv4Addr, String)>) -> Self {
        Self {
            countries: pairs.into_iter().collect(),
        }
    }

    /// The country of `address`, if the table knows it.
    pub fn country(&self, address: Ipv4Addr) -> Option<&str> {
        self.countries.get(&address).map(String::as_str)
    }
}
RUST

cat > src/server.rs <<'RUST'
//! Lookups that worker threads answer while the table is still loading.

use std::net::Ipv4Addr;

use crate::table::CountryTable;

/// Shared by the loader thread and the worker threads through `&Server`.
/// Workers take requests from the moment the process starts; the table
/// arrives later from the loader.
#[derive(Debug)]
pub struct Server {}

impl Server {
    pub fn new() -> Self {
        todo!()
    }

    /// Called once by the loader thread when the table is ready.
    pub fn install(&self, table: CountryTable) {
        todo!()
    }

    /// Called by worker threads. Waits until the table is installed, then
    /// answers from it.
    pub fn country(&self, address: Ipv4Addr) -> Option<String> {
        todo!()
    }
}
RUST

cat > src/main.rs <<'RUST'
use std::io::{self, BufRead};
use std::net::Ipv4Addr;
use std::path::Path;
use std::thread;

use geo_lookup::server::Server;
use geo_lookup::table::CountryTable;

const WORKERS: usize = 4;

fn main() {
    let server = Server::new();
    let addresses: Vec<Ipv4Addr> = io::stdin()
        .lock()
        .lines()
        .map_while(Result::ok)
        .filter_map(|line| line.trim().parse().ok())
        .collect();
    thread::scope(|scope| {
        let server = &server;
        scope.spawn(move || match CountryTable::load(Path::new("countries.csv")) {
            Ok(table) => server.install(table),
            Err(error) => eprintln!("cannot load the table: {error}"),
        });
        for chunk in addresses.chunks(addresses.len().div_ceil(WORKERS).max(1)) {
            scope.spawn(move || {
                for address in chunk {
                    let country = server.country(*address);
                    println!("{address} {}", country.as_deref().unwrap_or("-"));
                }
            });
        }
    });
}
RUST
