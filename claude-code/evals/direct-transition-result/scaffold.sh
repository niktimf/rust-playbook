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
name = "billing"
version = "0.1.0"
edition = "2024"
publish = false

[dependencies]
thiserror = "2"
TOML

cat > src/lib.rs <<'RUST'
//! Billing domain of the subscription service.

pub mod subscription;
RUST

cat > src/subscription.rs <<'RUST'
//! Subscription lifecycle: typed states, the events that move between them
//! and the replay of stored events.

use std::num::NonZeroU32;

use thiserror::Error;

/// Event: a paid period of `months` started.
#[derive(Clone, Copy, Debug, Eq, PartialEq)]
pub struct Renewed {
    pub months: NonZeroU32,
}

/// Event: `months` of the paid period were consumed.
#[derive(Clone, Copy, Debug, Eq, PartialEq)]
pub struct Consumed {
    pub months: NonZeroU32,
}

/// A stored event with the data that replay needs.
#[derive(Clone, Copy, Debug, Eq, PartialEq)]
pub enum SubscriptionEvent {
    Renewed(Renewed),
    Consumed(Consumed),
}

/// The transition that the event `E` makes from this state. The write side
/// and replay share it.
pub trait Apply<E> {
    type Next;

    fn apply(self, event: &E) -> Self::Next;
}

/// More months were consumed than remain.
#[derive(Clone, Copy, Debug, Eq, Error, PartialEq)]
#[error("consumed more months than remain")]
pub struct Overdraw;

/// Typestate: a paid subscription with months still left.
#[derive(Clone, Copy, Debug, Eq, PartialEq)]
pub struct Active {
    months_left: NonZeroU32,
}

impl Active {
    #[must_use]
    pub const fn with(months_left: NonZeroU32) -> Self {
        Self { months_left }
    }
}

/// Where consumption leaves an active subscription.
#[derive(Clone, Copy, Debug, Eq, PartialEq)]
pub enum AfterConsume {
    Active(Active),
    Expired,
}

/// Typestate: a trial that has not been paid yet.
#[derive(Clone, Copy, Debug, Eq, PartialEq)]
pub struct Trial;

impl Apply<Renewed> for Trial {
    type Next = Active;

    fn apply(self, event: &Renewed) -> Active {
        Active::with(event.months)
    }
}

/// The state rebuilt from stored events.
#[derive(Clone, Copy, Debug, Eq, PartialEq)]
pub enum SubscriptionState {
    Trial(Trial),
    Active(Active),
    Expired,
}

/// A stored history that the subscription cannot have.
#[derive(Clone, Copy, Debug, Eq, Error, PartialEq)]
pub enum ReplayError {
    #[error("event does not apply to the subscription state")]
    InvalidTransition,
    #[error("consumed more months than remain")]
    Overdraw,
}
RUST
