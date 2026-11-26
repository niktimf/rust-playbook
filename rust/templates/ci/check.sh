#!/usr/bin/env sh
set -eu

# Needs cargo-deny and cargo-machete:
#     cargo install --locked cargo-deny cargo-machete
cargo fmt --all --check
cargo clippy --workspace --all-targets --all-features --locked -- -D warnings
cargo test --workspace --locked
# Broken intra-doc links and other rustdoc lints fire only when the docs are
# built; private items are included because applications document them too.
RUSTDOCFLAGS="-D warnings" cargo doc --workspace --no-deps --document-private-items --locked
cargo deny --locked check
cargo machete
# Copy templates/ci/file-size.sh to ci/: no source file over 250 code lines
# or with more than 5 items visible outside it, tests and comments not counted.
bash ci/file-size.sh 250 5

# A workspace with a functional core crate checks its dependency graph too
# (templates/core-deny.toml):
#     cargo deny --locked --manifest-path domain/Cargo.toml \
#         --config domain/deny.toml check bans

# A crate that allows unsafe code also runs its tests under Miri:
#     cargo +nightly miri test --package <crate>

# A crate that exports a C ABI checks that its committed header matches the
# Rust sources (templates/cbindgen.toml). Not `--verify`: on a mismatch it
# rewrites the header, and the next run passes. Pin the cbindgen version, its
# output format changes between versions:
#     cargo install --locked cbindgen@<version>
#     header=$(mktemp)
#     cbindgen --config crates/<crate>/cbindgen.toml --crate <package> \
#         --output "$header"
#     diff -u crates/<crate>/include/<name>.h "$header"
