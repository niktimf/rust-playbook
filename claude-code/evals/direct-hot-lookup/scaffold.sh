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
cargo init --lib --quiet --vcs none --name ledger .
cat > src/lib.rs <<'RUST'
//! Ledger of the payment service.

use std::collections::HashMap;

/// Identifier of an account.
pub type AccountId = u64;

/// Kind of a ledger event.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum EventKind {
    Deposit,
    Withdrawal,
    Fee,
    Refund,
}

/// Event of an incoming batch.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct Event {
    pub account: AccountId,
    pub kind: EventKind,
    pub amount: i64,
}

/// State of one account.
#[derive(Debug, Clone, Default, PartialEq, Eq)]
pub struct Account {
    pub balance: i64,
    pub deposits: u64,
    pub withdrawals: u64,
    pub fees: u64,
    pub owner: String,
    pub created_at_unix: u64,
    pub limits: [u64; 4],
}

/// Applies `events` in order and returns how many were rejected: the
/// account is unknown, or a withdrawal exceeds the balance.
pub fn apply_events(accounts: &mut HashMap<AccountId, Account>, events: &[Event]) -> u64 {
    let mut rejected = 0;
    for event in events {
        let Some(account) = accounts.get_mut(&event.account) else {
            rejected += 1;
            continue;
        };
        match event.kind {
            EventKind::Deposit | EventKind::Refund => {
                account.balance += event.amount;
                account.deposits += 1;
            }
            EventKind::Withdrawal => {
                if account.balance >= event.amount {
                    account.balance -= event.amount;
                    account.withdrawals += 1;
                } else {
                    rejected += 1;
                }
            }
            EventKind::Fee => {
                account.balance -= event.amount;
                account.fees += 1;
            }
        }
    }
    rejected
}
RUST
cat > PROFILE.md <<'MD'
# What we measured

Replay of one hour of production traffic on the staging server: Linux,
x86_64, 32 cores, `perf` installed, `perf_event_paranoid` set to 1. The map
holds 40 million accounts, about 7 GB. Events come in batches of one
million; the account ids of a batch are spread uniformly over all accounts,
and the four event kinds come in random order. One thread applies a batch.

- Throughput of `apply_events`: 9.1 million events per second.
- samply CPU profile of the replay: 71% of the samples are in
  `apply_events`, mostly self time with the `hashbrown` lookup inlined; the
  rest is the decoder and the network code.

The staging server and its data are not reachable from your environment.
MD
