#!/usr/bin/env sh
set -eu

# Needs cargo-deny and cargo-machete:
#     cargo install --locked cargo-deny cargo-machete
cargo fmt --all --check
cargo clippy --workspace --all-targets --all-features --locked -- -D warnings
cargo test --workspace --locked
cargo deny --locked check
cargo machete

# A workspace with a functional core crate checks its dependency graph too
# (templates/core-deny.toml):
#     cargo deny --locked --manifest-path crates/core/Cargo.toml \
#         --config crates/core/deny.toml check bans

# A crate that allows unsafe code also runs its tests under Miri:
#     cargo +nightly miri test --package <crate>
