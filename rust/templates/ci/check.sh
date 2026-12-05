#!/usr/bin/env sh
set -eu

# Needs cargo-deny, cargo-machete, cargo-playbook, cargo-modules, jq and
# sccmap from Graphviz:
#     cargo install --locked cargo-deny cargo-machete cargo-modules
#     cargo install --locked --git https://github.com/niktimf/cargo-playbook --tag v0.2.0
#     apt-get install graphviz jq    # or: brew install graphviz jq
cargo fmt --all --check
cargo clippy --workspace --all-targets --all-features --locked -- -D warnings
cargo test --workspace --locked
# Broken intra-doc links and other rustdoc lints fire only when the docs are
# built; private items are included because applications document them too.
RUSTDOCFLAGS="-D warnings" cargo doc --workspace --no-deps --document-private-items --locked
cargo deny --locked check
cargo machete
# The shape of the files under src/: no file over 250 code lines or with
# more than 5 items visible outside it, tests and comments not counted; a
# type declared above the first type, impl or function that uses it, a
# free function above the free function that calls it, an impl right
# after its type. A file exempts itself from a rule with a comment
# `// cargo-playbook(<rule>): <reason>`. A project changes
# a limit in [workspace.metadata.playbook] of the root Cargo.toml; the
# plugin hook runs the same command.
cargo playbook

# No cycle between the modules of a crate: cargo-modules builds the graph
# of `use` between the modules of every lib and bin target, and sccmap
# counts its strongly connected components. On a cycle it prints the edges
# that form it. The plugin hook runs the same check where both tools are
# installed.
graph=$(mktemp)
cargo metadata --no-deps --format-version 1 --locked \
    | jq -r '.packages[] | .name as $package | .targets[]
        | if any(.kind[]; . == "bin") then "\($package) --bin \(.name)"
          elif any(.kind[]; test("lib|proc-macro")) then "\($package) --lib"
          else empty end' \
    | while read -r package target name; do
        cargo modules dependencies \
            --package "$package" $target ${name:+"$name"} \
            --no-externs --no-sysroot --no-fns --no-types --no-traits \
            --no-owns > "$graph"
        if ! sccmap -s "$graph" 2>&1 | grep -q ', 0 strong components'; then
            echo "module cycle in $package $target${name:+ $name}:" >&2
            sccmap "$graph" 2> /dev/null | grep -F ' -> ' | cut -f 2 >&2
            exit 1
        fi
    done
rm -f "$graph"

# A workspace with a functional core crate checks its dependency graph too
# (templates/core-deny.toml):
#     cargo deny --locked --manifest-path <core>/Cargo.toml \
#         --config <core>/deny.toml check bans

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
