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
name = "bank"
version = "0.1.0"
edition = "2024"
publish = false

[dependencies]
thiserror = "2"
TOML

cat > src/ledger.rs <<'RUST'
//! Balances of the bank's accounts.

use std::collections::BTreeMap;

/// Number of an account. Every number is a valid account number.
#[derive(Debug, Clone, Copy, PartialEq, Eq, PartialOrd, Ord, Hash)]
pub struct AccountId(u64);

impl From<u64> for AccountId {
    fn from(raw: u64) -> Self {
        Self(raw)
    }
}

impl AccountId {
    pub const fn get(self) -> u64 {
        self.0
    }
}

/// Amount of money in cents.
#[derive(Debug, Clone, Copy, PartialEq, Eq, PartialOrd, Ord, Default)]
pub struct Amount(u64);

impl From<u64> for Amount {
    fn from(cents: u64) -> Self {
        Self(cents)
    }
}

impl Amount {
    pub const fn cents(self) -> u64 {
        self.0
    }
}

/// Balance of every open account.
#[derive(Debug, Default)]
pub struct Ledger {
    balances: BTreeMap<AccountId, Amount>,
}

impl Ledger {
    /// Opens `account` with `deposit` on it, or replaces its balance.
    pub fn open(&mut self, account: AccountId, deposit: Amount) {
        self.balances.insert(account, deposit);
    }

    /// The balance of `account`, if the account is open.
    pub fn balance(&self, account: AccountId) -> Option<Amount> {
        self.balances.get(&account).copied()
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn opened_account_has_its_deposit() {
        let mut ledger = Ledger::default();

        ledger.open(AccountId::from(7), Amount::from(1_500));

        assert_eq!(ledger.balance(AccountId::from(7)), Some(Amount::from(1_500)));
    }
}
RUST

cat > src/main.rs <<'RUST'
//! `bank FROM TO AMOUNT_CENTS`: moves money between two demo accounts and
//! prints their balances.

mod ledger;

use std::io::Write;
use std::process::ExitCode;

use ledger::{AccountId, Amount, Ledger};

fn main() -> ExitCode {
    let numbers: Option<[u64; 3]> = std::env::args()
        .skip(1)
        .map(|arg| arg.parse::<u64>().ok())
        .collect::<Option<Vec<u64>>>()
        .and_then(|numbers| <[u64; 3]>::try_from(numbers).ok());
    let Some([from, to, amount_cents]) = numbers else {
        let _ = writeln!(std::io::stderr(), "usage: bank FROM TO AMOUNT_CENTS");
        return ExitCode::FAILURE;
    };
    let ledger = demo_ledger();
    // The transfer of `amount_cents` from `from` to `to` goes here.
    let _ = amount_cents;
    let balances = [from, to].map(|raw| ledger.balance(AccountId::from(raw)));
    match writeln!(std::io::stdout(), "{balances:?}") {
        Ok(()) => ExitCode::SUCCESS,
        Err(_) => ExitCode::FAILURE,
    }
}

fn demo_ledger() -> Ledger {
    let mut ledger = Ledger::default();
    ledger.open(AccountId::from(1), Amount::from(10_000));
    ledger.open(AccountId::from(2), Amount::from(2_500));
    ledger
}
RUST
