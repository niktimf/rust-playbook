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
cargo init --lib --quiet --vcs none --name engine .
cat >> Cargo.toml <<'TOML'

[lib]
crate-type = ["cdylib", "rlib"]
TOML
cat > src/lib.rs <<'RUST'
//! Rule engine exported to C hosts.

use std::ffi::c_int;
use std::slice;
use std::sync::Mutex;

pub const ENGINE_OK: c_int = 0;
pub const ENGINE_ERR_NULL: c_int = 1;
pub const ENGINE_ERR_INVALID_RULE: c_int = 2;
pub const ENGINE_ERR_POISONED: c_int = 3;

/// Engine handle owned by the host.
pub struct Engine {
    rules: Mutex<Vec<String>>,
}

/// Creates an engine; the host frees it with `engine_free`.
#[unsafe(no_mangle)]
pub extern "C" fn engine_new() -> *mut Engine {
    Box::into_raw(Box::new(Engine {
        rules: Mutex::new(Vec::new()),
    }))
}

/// Frees an engine.
///
/// # Safety
///
/// `engine` is null or comes from `engine_new` and is not freed yet; no
/// other call on it runs or starts after this one.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn engine_free(engine: *mut Engine) {
    if !engine.is_null() {
        // SAFETY: from `engine_new` and freed once, as the caller guarantees.
        drop(unsafe { Box::from_raw(engine) });
    }
}

/// Adds a rule given as `len` bytes of UTF-8 at `rule`; the bytes need not
/// end with a NUL.
///
/// # Safety
///
/// `engine` is null or live; `rule` is null with `len` zero or points to
/// `len` readable bytes.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn engine_add_rule(
    engine: *mut Engine,
    rule: *const u8,
    len: usize,
) -> c_int {
    if engine.is_null() || (rule.is_null() && len > 0) {
        return ENGINE_ERR_NULL;
    }
    // SAFETY: live engine, as the caller guarantees.
    let engine = unsafe { &*engine };
    let bytes = if len == 0 {
        &[][..]
    } else {
        // SAFETY: `len` readable bytes, as the caller guarantees.
        unsafe { slice::from_raw_parts(rule, len) }
    };
    let Ok(rule) = std::str::from_utf8(bytes) else {
        return ENGINE_ERR_INVALID_RULE;
    };
    let Ok(mut rules) = engine.rules.lock() else {
        return ENGINE_ERR_POISONED;
    };
    rules.push(rule.to_owned());
    ENGINE_OK
}
RUST
