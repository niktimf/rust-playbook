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

[profile.release]
# Smaller static library for the C++ build.
panic = "abort"
TOML
cat > src/lib.rs <<'RUST'
//! C ABI of the detection engine. The C++ host owns threads and I/O and
//! calls in here.

use std::ffi::{CStr, c_char, c_int, c_void};
use std::panic::{self, AssertUnwindSafe};

/// Detection engine state behind an opaque handle.
#[derive(Debug, Default)]
pub struct Engine {
    rules: Vec<String>,
    poisoned: bool,
}

pub const ENGINE_OK: c_int = 0;
pub const ENGINE_ERR_NULL: c_int = 1;
pub const ENGINE_ERR_INVALID: c_int = 2;
pub const ENGINE_ERR_PANIC: c_int = 3;
pub const ENGINE_ERR_POISONED: c_int = 4;
pub const ENGINE_ERR_HOST: c_int = 5;

/// Called by the host once per running process with the `ctx` it was
/// given and the image path of the process.
pub type ProcessVisitor =
    unsafe extern "C" fn(ctx: *mut c_void, image_path: *const c_char);

unsafe extern "C" {
    /// Implemented by the C++ host: calls `visit` for every running
    /// process, then returns `0` or a host error code.
    fn host_for_each_process(visit: ProcessVisitor, ctx: *mut c_void) -> c_int;
}

/// Runs `body` for an entry point that takes the engine handle. A panic
/// becomes `ENGINE_ERR_PANIC` and poisons the engine, so later calls fail
/// instead of seeing half-updated state.
fn guard(engine: *mut Engine, body: impl FnOnce(&mut Engine) -> c_int) -> c_int {
    // SAFETY: the host passes a handle from `engine_new` that it has not
    // freed, and never uses one handle from two threads at once.
    let Some(engine) = (unsafe { engine.as_mut() }) else {
        return ENGINE_ERR_NULL;
    };
    if engine.poisoned {
        return ENGINE_ERR_POISONED;
    }
    match panic::catch_unwind(AssertUnwindSafe(|| body(&mut *engine))) {
        Ok(code) => code,
        Err(_) => {
            engine.poisoned = true;
            ENGINE_ERR_PANIC
        }
    }
}

/// Creates an engine without rules. Returns null if creation panicked.
#[unsafe(no_mangle)]
pub extern "C" fn engine_new() -> *mut Engine {
    panic::catch_unwind(|| Box::into_raw(Box::new(Engine::default())))
        .unwrap_or(std::ptr::null_mut())
}

/// Frees an engine created by `engine_new`. Null is ignored.
#[unsafe(no_mangle)]
pub extern "C" fn engine_free(engine: *mut Engine) {
    if engine.is_null() {
        return;
    }
    // SAFETY: the pointer came from `Box::into_raw` in `engine_new`, and
    // the host frees each handle once.
    let engine = unsafe { Box::from_raw(engine) };
    let _ = panic::catch_unwind(AssertUnwindSafe(move || drop(engine)));
}

/// Loads a rule: a suffix of a process image path, as a NUL-terminated
/// UTF-8 string.
#[unsafe(no_mangle)]
pub extern "C" fn engine_add_rule(engine: *mut Engine, rule: *const c_char) -> c_int {
    guard(engine, |engine| {
        if rule.is_null() {
            return ENGINE_ERR_NULL;
        }
        // SAFETY: the host passes a valid NUL-terminated string that lives
        // for the duration of the call.
        let rule = unsafe { CStr::from_ptr(rule) };
        match rule.to_str() {
            Ok(rule) => {
                engine.rules.push(rule.to_owned());
                ENGINE_OK
            }
            Err(_) => ENGINE_ERR_INVALID,
        }
    })
}

/// Removes every loaded rule.
#[unsafe(no_mangle)]
pub extern "C" fn engine_clear_rules(engine: *mut Engine) -> c_int {
    // SAFETY: the host passes a live handle from `engine_new`.
    let Some(engine) = (unsafe { engine.as_mut() }) else {
        return ENGINE_ERR_NULL;
    };
    engine.rules.clear();
    ENGINE_OK
}

/// Image paths collected from the host during one scan.
#[derive(Debug, Default)]
struct Collected {
    paths: Vec<String>,
}

unsafe extern "C" fn collect_path(ctx: *mut c_void, image_path: *const c_char) {
    // SAFETY: `ctx` is the `Collected` that `engine_scan_processes`
    // passed to the host; the host calls back synchronously.
    let collected = unsafe { &mut *ctx.cast::<Collected>() };
    // SAFETY: the host passes a valid NUL-terminated string.
    let path = unsafe { CStr::from_ptr(image_path) };
    collected.paths.push(path.to_string_lossy().into_owned());
}

/// Counts running processes whose image path ends with a loaded rule.
#[unsafe(no_mangle)]
pub extern "C" fn engine_scan_processes(engine: *mut Engine, matched: *mut usize) -> c_int {
    guard(engine, |engine| {
        if matched.is_null() {
            return ENGINE_ERR_NULL;
        }
        let mut collected = Collected::default();
        // SAFETY: `collect_path` matches `ProcessVisitor`, and `collected`
        // outlives the call.
        let code = unsafe {
            host_for_each_process(collect_path, (&raw mut collected).cast::<c_void>())
        };
        if code != 0 {
            return ENGINE_ERR_HOST;
        }
        let count = collected
            .paths
            .iter()
            .filter(|path| engine.rules.iter().any(|rule| path.ends_with(rule.as_str())))
            .count();
        // SAFETY: non-null, and the host passes a writable `usize`.
        unsafe { matched.write(count) };
        ENGINE_OK
    })
}
RUST
