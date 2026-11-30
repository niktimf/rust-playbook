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
cargo init --lib --quiet --vcs none --name replay .
cat > src/lib.rs <<'RUST'
//! Nightly replay of the trading day.

use std::collections::HashMap;

/// Identifier of an instrument.
pub type InstrumentId = u32;

/// Price in ticks.
pub type Ticks = i64;

/// One event of the exchange feed.
#[derive(Debug, Clone, PartialEq, Eq)]
pub enum Event {
    /// A trade.
    Trade {
        instrument: InstrumentId,
        quantity: u32,
        price: Ticks,
    },
    /// A new best bid and ask.
    Quote {
        instrument: InstrumentId,
        bid: Ticks,
        ask: Ticks,
    },
    /// Trading in the instrument stopped; the exchange sends its own text
    /// and a reason code.
    Halt {
        instrument: InstrumentId,
        reason: String,
        code: [u8; 16],
    },
}

/// Totals of one instrument over the day.
#[derive(Debug, Clone, Default, PartialEq, Eq)]
pub struct Totals {
    pub volume: u64,
    pub notional: i128,
    pub quotes: u64,
    pub halts: u64,
}

/// Sums the day per instrument.
#[must_use]
pub fn replay(events: &[Event]) -> HashMap<InstrumentId, Totals> {
    events.iter().fold(HashMap::new(), |mut totals, event| {
        match event {
            Event::Trade {
                instrument,
                quantity,
                price,
            } => {
                let entry = totals.entry(*instrument).or_default();
                entry.volume += u64::from(*quantity);
                entry.notional += i128::from(*price) * i128::from(*quantity);
            }
            Event::Quote { instrument, .. } => {
                totals.entry(*instrument).or_default().quotes += 1;
            }
            Event::Halt { instrument, .. } => {
                totals.entry(*instrument).or_default().halts += 1;
            }
        }
        totals
    })
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn trades_add_volume_and_notional() {
        let events = [
            Event::Trade {
                instrument: 7,
                quantity: 3,
                price: 100,
            },
            Event::Trade {
                instrument: 7,
                quantity: 2,
                price: 101,
            },
        ];

        let totals = replay(&events);

        assert_eq!(totals[&7].volume, 5);
        assert_eq!(totals[&7].notional, 502);
    }

    #[test]
    fn a_halt_is_counted() {
        let events = [Event::Halt {
            instrument: 9,
            reason: "volatility interruption".to_owned(),
            code: *b"VOLATILITY\0\0\0\0\0\0",
        }];

        let totals = replay(&events);

        assert_eq!(totals[&9].halts, 1);
    }
}
RUST
cat > PROFILE.md <<'MD'
# What we measured

Replay server: Linux, x86_64, 64 GB of memory. The replay of one trading day
loads 310 million events into one `Vec<Event>` and calls `replay` once.

- `size_of::<Event>()` is 48 bytes, so the vector takes 14.9 GB.
- Events of a typical day: 71% trades, 29% quotes, about 40 halts.
- `perf stat` on `replay`: 0.41 instructions per cycle, 83% of the slots
  backend bound, most of it memory bound; LLC misses grow with the size of
  the vector.
- The replay takes 9.8 s; the target is 5 s. Peak memory is the other
  limit: the server also runs the risk report.

The replay server and its data are not reachable from your environment.
MD
