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
cargo init --lib --quiet --vcs none --name samples .
cat > src/lib.rs <<'RUST'
//! Statistics over raw sensor samples.

/// Number of samples in `data` greater than `threshold`.
#[must_use]
pub fn count_above(data: &[u8], threshold: u8) -> u64 {
    let mut count = 0;
    for &sample in data {
        if sample > threshold {
            count += 1;
        }
    }
    count
}
RUST
