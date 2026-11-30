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
name = "card-lobby"
version = "0.1.0"
edition = "2024"
publish = false

[dependencies]
thiserror = "2"
TOML

cat > src/lib.rs <<'RUST'
//! Lobby of the card server: registered players and the tables they sit at.

pub mod lobby;
RUST

cat > src/lobby.rs <<'RUST'
//! Players and card tables of one lobby. The server shares the lobby between
//! its request threads through `Arc<Lobby>`; every request handler calls one
//! of its methods.
//!
//! A seated player is always registered: `table_players` never names a
//! player that `is_registered` does not know.

use std::collections::{BTreeMap, BTreeSet};
use std::sync::{Mutex, PoisonError};

use thiserror::Error;

#[derive(Debug, Clone, PartialEq, Eq, PartialOrd, Ord, Hash)]
pub struct PlayerName(pub String);

#[derive(Debug, Clone, Copy, PartialEq, Eq, PartialOrd, Ord, Hash)]
pub struct TableId(pub u32);

#[derive(Debug, Clone, PartialEq, Eq)]
pub struct Player {
    pub rating: u32,
}

#[derive(Debug)]
struct Table {
    seats: usize,
    seated: BTreeSet<PlayerName>,
}

#[derive(Debug, Error, PartialEq, Eq)]
pub enum LobbyError {
    #[error("player {0:?} is not registered")]
    UnknownPlayer(PlayerName),
    #[error("table {0:?} does not exist")]
    UnknownTable(TableId),
    #[error("table {0:?} is full")]
    TableFull(TableId),
}

#[derive(Debug, Default)]
pub struct Lobby {
    players: Mutex<BTreeMap<PlayerName, Player>>,
    tables: Mutex<BTreeMap<TableId, Table>>,
}

impl Lobby {
    #[must_use]
    pub fn new() -> Self {
        Self::default()
    }

    pub fn open_table(&self, id: TableId, seats: usize) {
        // A panic under the lock cannot leave a map half-changed: every
        // change below is a single insert or remove.
        let mut tables = self.tables.lock().unwrap_or_else(PoisonError::into_inner);
        tables.insert(id, Table { seats, seated: BTreeSet::new() });
    }

    pub fn register(&self, name: PlayerName, player: Player) {
        let mut players = self.players.lock().unwrap_or_else(PoisonError::into_inner);
        players.insert(name, player);
    }

    #[must_use]
    pub fn is_registered(&self, name: &PlayerName) -> bool {
        let players = self.players.lock().unwrap_or_else(PoisonError::into_inner);
        players.contains_key(name)
    }

    /// Seats a registered player at a table.
    ///
    /// # Errors
    ///
    /// `UnknownPlayer`, `UnknownTable` or `TableFull`.
    pub fn seat(&self, name: &PlayerName, table: TableId) -> Result<(), LobbyError> {
        let players = self.players.lock().unwrap_or_else(PoisonError::into_inner);
        if !players.contains_key(name) {
            return Err(LobbyError::UnknownPlayer(name.clone()));
        }
        let mut tables = self.tables.lock().unwrap_or_else(PoisonError::into_inner);
        let seats = tables.get_mut(&table).ok_or(LobbyError::UnknownTable(table))?;
        if seats.seated.len() == seats.seats {
            return Err(LobbyError::TableFull(table));
        }
        seats.seated.insert(name.clone());
        Ok(())
    }

    #[must_use]
    pub fn table_players(&self, table: TableId) -> Vec<PlayerName> {
        let tables = self.tables.lock().unwrap_or_else(PoisonError::into_inner);
        tables
            .get(&table)
            .map(|seats| seats.seated.iter().cloned().collect())
            .unwrap_or_default()
    }
}
RUST
