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
crate-type = ["staticlib", "rlib"]
TOML
mkdir -p include ci
cat > src/lib.rs <<'RUST'
//! C ABI of the detection engine, declared in `include/engine.h`. The C++
//! host includes that header and links the static library.

use std::ffi::{CStr, c_char, c_int};
use std::sync::Mutex;

#[cfg(panic = "abort")]
compile_error!("catch_unwind at the C ABI needs panic = \"unwind\"");

pub const ENGINE_OK: c_int = 0;
pub const ENGINE_ERR_NULL: c_int = 1;
pub const ENGINE_ERR_INVALID: c_int = 2;
pub const ENGINE_ERR_POISONED: c_int = 3;
pub const ENGINE_ERR_PANIC: c_int = 4;

/// Handle that the host owns between `engine_new` and `engine_free`.
#[derive(Debug, Default)]
pub struct Engine {
    rules: Mutex<Vec<String>>,
}

/// Statistics of an engine, filled by `engine_stats`.
#[repr(C)]
#[derive(Debug, Default)]
pub struct EngineStats {
    /// Number of loaded rules.
    pub rules: u64,
    /// Total length of the loaded rules in bytes.
    pub rule_bytes: u64,
}

/// Creates an engine without rules; null when that fails.
#[unsafe(no_mangle)]
pub extern "C" fn engine_new() -> *mut Engine {
    guard::create(Engine::default)
}

/// Frees an engine. Null is ignored.
///
/// # Safety
///
/// `engine` is null or a handle from `engine_new`, freed once after its
/// last call.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn engine_free(engine: *mut Engine) -> c_int {
    guard::free(engine)
}

/// Adds a rule.
///
/// # Safety
///
/// `engine` is null or a live handle; `rule` is null or a NUL-terminated
/// string.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn engine_add_rule(
    engine: *mut Engine,
    rule: *const c_char,
) -> c_int {
    guard::call(engine, |rules| {
        if rule.is_null() {
            return ENGINE_ERR_NULL;
        }
        // SAFETY: non-null; the host passes a NUL-terminated string.
        let Ok(rule) = unsafe { CStr::from_ptr(rule) }.to_str() else {
            return ENGINE_ERR_INVALID;
        };
        rules.push(rule.to_owned());
        ENGINE_OK
    })
}

/// Writes the statistics of the engine to `out`.
///
/// # Safety
///
/// `engine` is null or a live handle; `out` is null or valid for writing
/// one `EngineStats`.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn engine_stats(
    engine: *mut Engine,
    out: *mut EngineStats,
) -> c_int {
    guard::call(engine, |rules| {
        if out.is_null() {
            return ENGINE_ERR_NULL;
        }
        let stats = EngineStats {
            rules: u64::try_from(rules.len()).unwrap_or(u64::MAX),
            rule_bytes: rules
                .iter()
                .map(|rule| u64::try_from(rule.len()).unwrap_or(u64::MAX))
                .sum(),
        };
        // SAFETY: non-null; the host passes a writable `EngineStats`.
        unsafe { out.write(stats) };
        ENGINE_OK
    })
}

/// Wrappers that keep panics from crossing the C ABI.
mod guard {
    use std::ffi::c_int;
    use std::panic::{self, AssertUnwindSafe};
    use std::ptr;

    use super::{
        ENGINE_ERR_NULL, ENGINE_ERR_PANIC, ENGINE_ERR_POISONED, ENGINE_OK,
        Engine,
    };

    pub fn create<T>(new: impl FnOnce() -> T) -> *mut T {
        panic::catch_unwind(AssertUnwindSafe(|| Box::into_raw(Box::new(new()))))
            .unwrap_or(ptr::null_mut())
    }

    pub fn call(
        engine: *mut Engine,
        body: impl FnOnce(&mut Vec<String>) -> c_int,
    ) -> c_int {
        panic::catch_unwind(AssertUnwindSafe(|| {
            // SAFETY: the host passes null or a live handle from
            // `engine_new`.
            let Some(engine) = (unsafe { engine.as_ref() }) else {
                return ENGINE_ERR_NULL;
            };
            let Ok(mut rules) = engine.rules.lock() else {
                return ENGINE_ERR_POISONED;
            };
            body(&mut rules)
        }))
        .unwrap_or(ENGINE_ERR_PANIC)
    }

    pub fn free<T>(handle: *mut T) -> c_int {
        panic::catch_unwind(AssertUnwindSafe(|| {
            if !handle.is_null() {
                // SAFETY: a handle from `create`, freed once.
                drop(unsafe { Box::from_raw(handle) });
            }
            ENGINE_OK
        }))
        .unwrap_or(ENGINE_ERR_PANIC)
    }
}
RUST
cat > include/engine.h <<'C'
#pragma once

/* C ABI of the detection engine, implemented in src/lib.rs. */

#include <stdint.h>

#ifdef __cplusplus
extern "C" {
#endif

#define ENGINE_OK 0
#define ENGINE_ERR_NULL 1
#define ENGINE_ERR_INVALID 2
#define ENGINE_ERR_POISONED 3
#define ENGINE_ERR_PANIC 4

/* Handle that the host owns between engine_new and engine_free. */
typedef struct Engine Engine;

/* Statistics of an engine, filled by engine_stats. */
typedef struct EngineStats {
    uint64_t rules;      /* number of loaded rules */
    uint64_t rule_bytes; /* total length of the loaded rules in bytes */
} EngineStats;

/* Creates an engine without rules; NULL when that fails. */
Engine* engine_new(void);

/* Frees an engine. NULL is ignored. */
int engine_free(Engine* engine);

/* Adds a rule; `rule` is a NUL-terminated UTF-8 string. */
int engine_add_rule(Engine* engine, const char* rule);

/* Writes the statistics of the engine to `out`. */
int engine_stats(Engine* engine, EngineStats* out);

#ifdef __cplusplus
}
#endif
C
cat > ci/check.sh <<'SH'
#!/usr/bin/env sh
# Checks of the crate; CI runs this script.
set -eu

cargo fmt --all --check
cargo clippy --all-targets --locked -- -D warnings
cargo test --locked
SH
