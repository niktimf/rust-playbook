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
name = "help-desk"
version = "0.1.0"
edition = "2024"
publish = false

[dependencies]
thiserror = "2"
TOML

cat > src/lib.rs <<'RUST'
//! Support tickets of the help desk.

pub mod desk;
RUST

cat > src/desk.rs <<'RUST'
//! Tickets opened from the worker threads of the help desk.

use std::fmt;
use std::sync::atomic::AtomicU32;
use std::sync::{Mutex, PoisonError};

/// Number of a ticket, printed as `T-` and eight hex digits. The ticket
/// store and the mail gateway use it as a key.
#[derive(Debug, Clone, Copy, PartialEq, Eq, PartialOrd, Ord, Hash)]
pub struct TicketId(u32);

impl TicketId {
    pub const fn get(self) -> u32 {
        self.0
    }
}

impl fmt::Display for TicketId {
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        write!(f, "T-{:08X}", self.0)
    }
}

/// A ticket and the subject the customer wrote.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct Ticket {
    pub id: TicketId,
    pub subject: String,
}

/// Tickets of one help desk. Worker threads share it through `&Desk`.
#[derive(Debug)]
pub struct Desk {
    next_id: AtomicU32,
    tickets: Mutex<Vec<Ticket>>,
}

impl Desk {
    /// An empty desk; its first ticket gets id 1.
    pub fn new() -> Self {
        Self::with_next_id(1)
    }

    /// A desk whose next ticket gets `next`: after an import of old
    /// tickets, numbering goes on after the last imported id.
    pub fn with_next_id(next: u32) -> Self {
        Self {
            next_id: AtomicU32::new(next),
            tickets: Mutex::new(Vec::new()),
        }
    }

    /// Tickets opened so far.
    pub fn tickets(&self) -> Vec<Ticket> {
        self.tickets
            .lock()
            .unwrap_or_else(PoisonError::into_inner)
            .clone()
    }
}

impl Default for Desk {
    fn default() -> Self {
        Self::new()
    }
}
RUST

cat > src/main.rs <<'RUST'
use help_desk::desk::Desk;

fn main() {
    let desk = Desk::new();
    for ticket in desk.tickets() {
        println!("{} {}", ticket.id, ticket.subject);
    }
}
RUST
