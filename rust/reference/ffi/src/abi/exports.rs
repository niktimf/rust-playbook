//! Exported functions of the C ABI and the callback that `engine_scan`
//! passes to the host. The body of each is one call of a wrapper from
//! `guard`.

// cargo-playbook(file-api): the C ABI of the library, one exported
// function per operation.

use std::ffi::{c_char, c_int, c_void};

use crate::buffers;
use crate::engine::LogSink;
pub use crate::engine::{DestroyUserData, Engine};
use crate::guard;
use crate::raw;
use crate::rules::{self, Rules, Visit};
use crate::status::EngineError;

/// What [`ForEachEntry`] returns when it visited every entry. Set by this
/// crate, like `ENGINE_OK`; any other value is an error code of the host.
pub const HOST_OK: c_int = 0;

/// The log handler of the host, or null.
///
/// It gets the `user_data` stored with it and the rule that
/// `engine_add_rule` has just added; the rule is valid only during the call.
pub type LogHandler =
    Option<unsafe extern "C" fn(user_data: *mut c_void, rule: *const c_char)>;

/// The callback that `engine_scan` passes to [`ForEachEntry`].
pub type EntryVisitor =
    unsafe extern "C" fn(context: *mut c_void, name: *const c_char);

// The `Option` belongs in the alias: cbindgen turns `Option<extern "C" fn>`
// into a nullable function pointer, but `Option` around an alias into an
// undefined struct.
/// The enumeration of the host, or null.
///
/// It calls `visit` with `context` and the name of every entry, then returns
/// [`HOST_OK`] or an error code of the host.
pub type ForEachEntry = Option<
    unsafe extern "C" fn(
        host: *mut c_void,
        visit: EntryVisitor,
        context: *mut c_void,
    ) -> c_int,
>;

/// Creates an engine without rules; null when that fails.
#[unsafe(no_mangle)]
pub extern "C" fn engine_new() -> *mut Engine {
    guard::create(Engine::default)
}

/// Frees an engine, poisoned or not. Null is ignored.
///
/// # Safety
///
/// `engine` is null or a handle from `engine_new` that is freed once, after
/// every other call on it has returned.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn engine_free(engine: *mut Engine) -> c_int {
    // SAFETY: the contract of `engine_free` is that of `guard::free`.
    unsafe { guard::free(engine) }
}

/// Adds a rule: an entry matches when its name ends with `rule`. Then
/// passes the rule to the log handler, see `engine_set_log_handler`.
///
/// # Safety
///
/// `engine` is null or a live handle from `engine_new`. `rule` is null or a
/// NUL-terminated string that stays unchanged during the call.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn engine_add_rule(
    engine: *mut Engine,
    rule: *const c_char,
) -> c_int {
    // Bound before the call: inside the `unsafe` block below its own unsafe
    // operation would merge with the call of the wrapper.
    let add = |live: &Engine| {
        // SAFETY: `rule` is null or NUL-terminated and stays unchanged during
        // the call, as the caller guarantees.
        let rule = unsafe { raw::c_str(rule, "rule") }?;
        live.change_rules(|rules| rules.add(rule))?;
        live.log(rule);
        Ok(())
    };
    // SAFETY: `engine` is null or live, as the caller guarantees.
    unsafe { guard::call(engine, add) }
}

/// Removes every rule.
///
/// # Safety
///
/// `engine` is null or a live handle from `engine_new`.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn engine_clear_rules(engine: *mut Engine) -> c_int {
    // SAFETY: `engine` is null or live, as the caller guarantees.
    unsafe {
        guard::call(engine, |engine| {
            engine.change_rules(|rules| {
                rules.clear();
                Ok(())
            })
        })
    }
}

/// Sets or replaces the log handler; a null `handler` removes it, and
/// `user_data` and `destroy` are then ignored.
///
/// After each rule it adds, `engine_add_rule` calls `handler(user_data,
/// rule)` on its own thread without a lock: the handler runs on several
/// threads at once when they add rules, and it may call this engine, except
/// `engine_free`.
///
/// A replaced or removed handler may still run on another thread after this
/// call returns. The engine calls `destroy(user_data)` once, after the last
/// call of that handler has returned, or in `engine_free`; from then on it
/// does not use `user_data`. With a null `destroy` the engine gives no such
/// signal, and `user_data` stays valid until `engine_free` returns. On an
/// error code the engine keeps nothing and calls neither function.
///
/// # Safety
///
/// `engine` is null or a live handle from `engine_new`. `handler` and
/// `destroy` are null or run on any thread, also at once, and do not unwind;
/// `destroy` does not call this engine. `user_data` stays valid for them
/// until `destroy` gets it.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn engine_set_log_handler(
    engine: *mut Engine,
    handler: LogHandler,
    user_data: *mut c_void,
    destroy: DestroyUserData,
) -> c_int {
    let set = |live: &Engine| {
        let sink = handler.map(|handler| {
            // SAFETY: the contract of this function is that of
            // `LogSink::new`.
            unsafe { LogSink::new(handler, user_data, destroy) }
        });
        live.set_log(sink);
        Ok(())
    };
    // SAFETY: `engine` is null or live, as the caller guarantees.
    unsafe { guard::call(engine, set) }
}

/// The [`EntryVisitor`] of `engine_scan`.
unsafe extern "C" fn visit_entry(context: *mut c_void, name: *const c_char) {
    // SAFETY: as the contract of `engine_scan` says, the host passes the
    // `context` it got, one call at a time, and a name that is null or
    // NUL-terminated and unchanged during the call.
    unsafe { guard::visit(context, name, Visit::record) }
}

/// Asks the host for every entry and writes to `matched` how many names
/// match a rule. An error code leaves `matched` unchanged.
///
/// # Safety
///
/// `engine` is null or a live handle from `engine_new`. `matched` is null or
/// valid for writing one value, and nothing else accesses it during the call,
/// a nested `engine_scan` included. `for_each_entry` is null or calls `visit`
/// only before it returns, one call at a time, with `context` and a name that
/// is null or NUL-terminated and stays unchanged until `visit` returns; it
/// does not unwind and does not free this engine. It may call this engine
/// otherwise: the scan uses the rules it started with, and rules added or
/// cleared meanwhile apply from the next scan.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn engine_scan(
    engine: *mut Engine,
    for_each_entry: ForEachEntry,
    host: *mut c_void,
    matched: *mut usize,
) -> c_int {
    let scan = |rules: &Rules| {
        // SAFETY: `matched` is null or writable, and nothing else accesses it
        // during the call, as the caller guarantees.
        let matched = unsafe { raw::output(matched, "matched") }?;
        let for_each_entry =
            for_each_entry.ok_or(EngineError::Null("for_each_entry"))?;
        let mut visit = Visit::new(rules);
        // SAFETY: the host calls `visit_entry` with the `Visit` above only
        // before it returns, one call at a time, as the caller guarantees.
        let code = unsafe {
            for_each_entry(host, visit_entry, (&raw mut visit).cast())
        };
        if code != HOST_OK {
            return Err(EngineError::Host(code));
        }
        matched.write(visit.finish()?);
        Ok(())
    };
    // SAFETY: `engine` is null or live, as the caller guarantees.
    unsafe { guard::read(engine, scan) }
}

/// Writes `name` with its ASCII letters lowercased to `output` and its
/// length to `written`. `output` may be `name` itself: the call then works in
/// place. An error code leaves `written` unchanged.
///
/// # Safety
///
/// `name` is null with `len` zero or points to `len` readable bytes.
/// `output` is null with `capacity` zero or points to `capacity` writable
/// bytes. The two may overlap: equal pointers work in place, and on a partial
/// overlap the call returns `ENGINE_ERR_OVERLAP` without reading or writing
/// either buffer. `written` is null or valid for writing one value and
/// overlaps neither buffer. During the call nothing else changes `name` or
/// accesses `output` or `written`.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn engine_fold_case(
    name: *const u8,
    len: usize,
    output: *mut u8,
    capacity: usize,
    written: *mut usize,
) -> c_int {
    let fold = || {
        // SAFETY: `written` is null or writable, overlaps neither buffer, and
        // nothing else accesses it during the call, as the caller guarantees.
        let written = unsafe { raw::output(written, "written") }?;
        // SAFETY: valid buffers, and nothing else changes `name` or accesses
        // `output` during the call, as the caller guarantees.
        let in_out = unsafe { buffers::in_out(name, len, output, capacity) }?;
        written.write(rules::fold_case(in_out)?);
        Ok(())
    };
    guard::run(fold)
}
