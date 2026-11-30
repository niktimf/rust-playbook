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
cargo init --lib --quiet --vcs none --name path_engine .
cat >> Cargo.toml <<'TOML'

[lib]
crate-type = ["staticlib", "rlib"]
TOML
mkdir -p include
cat > include/engine.h <<'C'
#include <stddef.h>
#include <stdint.h>

/* Return codes. */
enum { ENGINE_OK = 0, ENGINE_ERR_NULL = 1, ENGINE_ERR_TOO_SMALL = 2 };

/*
 * Writes the canonical form of `path` (`path_len` bytes, not NUL-terminated)
 * to `out`: ASCII letters lowercased and every '\\' replaced by '/'. The
 * canonical form has the same length as `path`. `out_capacity` is the size of
 * `out` in bytes. On success `*written` holds the number of bytes written.
 */
int32_t path_canonicalize(const uint8_t *path, size_t path_len,
                          uint8_t *out, size_t out_capacity, size_t *written);
C
cat > src/lib.rs <<'RUST'
//! Path canonicalization through the C ABI declared in include/engine.h.
RUST
