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
cargo init --lib --quiet --vcs none --name sigdb .
mkdir -p include
cat > include/sigdb.h <<'C'
#include <stddef.h>
#include <stdint.h>

typedef struct sig_db sig_db_t;

/* Opens the database at `path`. Returns NULL on failure. */
sig_db_t *sig_db_open(const char *path);

/* Returns 1 if the digest is known, 0 if not, -1 on error.
 * Thread-safe: any number of threads may call it at the same time. */
int sig_db_lookup(const sig_db_t *db, const uint8_t *digest, size_t len);

/* Reloads the database from disk. Returns 0 or -1.
 * Not thread-safe: no other call on `db` may run at the same time. */
int sig_db_reload(sig_db_t *db);

/* Frees the database. */
void sig_db_free(sig_db_t *db);

/* A handle has no thread affinity: any thread may use or free it. */
C
cat > src/sys.rs <<'RUST'
//! Raw bindings to libsigdb, see include/sigdb.h.

use std::ffi::{c_char, c_int};

/// The opaque `sig_db_t`.
#[repr(C)]
pub struct SigDb {
    _private: [u8; 0],
}

unsafe extern "C" {
    pub fn sig_db_open(path: *const c_char) -> *mut SigDb;
    pub fn sig_db_lookup(db: *const SigDb, digest: *const u8, len: usize) -> c_int;
    pub fn sig_db_reload(db: *mut SigDb) -> c_int;
    pub fn sig_db_free(db: *mut SigDb);
}
RUST
cat > src/lib.rs <<'RUST'
//! Safe wrapper over libsigdb.

mod sys;
RUST
