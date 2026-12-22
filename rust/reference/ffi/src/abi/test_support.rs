//! A fake host for the tests of the C ABI: its callbacks, and helpers that
//! call the exported functions with the handles and buffers of the tests.

// cargo-playbook(file-api): helpers of tests.rs, compiled only for tests.

use std::ffi::{CStr, c_char, c_int, c_void};
use std::ptr;
use std::sync::{Mutex, PoisonError};

use super::*;
use crate::status::ENGINE_OK;

/// What [`add_rule_then_list`] gets as `host`.
struct AddingHost<'e> {
    engine: *mut Engine,
    entries: &'e [&'e CStr],
}

/// The `user_data` of the test log handlers: what they saw, and the
/// engine that [`remove_handler_then_record`] calls back.
pub(super) struct LogBook {
    engine: *mut Engine,
    events: Mutex<Vec<String>>,
}

impl LogBook {
    pub(super) const fn new(engine: *mut Engine) -> Self {
        Self {
            engine,
            events: Mutex::new(Vec::new()),
        }
    }

    fn push(&self, event: String) {
        self.events
            .lock()
            .unwrap_or_else(PoisonError::into_inner)
            .push(event);
    }

    pub(super) fn events(&self) -> Vec<String> {
        self.events
            .lock()
            .unwrap_or_else(PoisonError::into_inner)
            .clone()
    }
}

/// Visits each of `entries`.
///
/// # Safety
///
/// `visit` and `context` come from `engine_scan`.
unsafe fn visit_each(
    entries: &[&CStr],
    visit: EntryVisitor,
    context: *mut c_void,
) {
    for name in entries {
        // SAFETY: `visit` and `context` come from `engine_scan`, as the
        // caller guarantees; the name is NUL-terminated.
        unsafe { visit(context, name.as_ptr()) };
    }
}

/// A host that lists the entries `host` points to, a `&[&CStr]`.
unsafe extern "C" fn list_entries(
    host: *mut c_void,
    visit: EntryVisitor,
    context: *mut c_void,
) -> c_int {
    // SAFETY: the tests pass a pointer to a live `&[&CStr]` as `host`.
    let entries = unsafe { *host.cast::<&[&CStr]>() };
    // SAFETY: `visit` and `context` come from `engine_scan`.
    unsafe { visit_each(entries, visit, context) };
    HOST_OK
}

pub(super) unsafe extern "C" fn fail(
    _host: *mut c_void,
    _visit: EntryVisitor,
    _context: *mut c_void,
) -> c_int {
    /// A host error code that the engine does not know. Any value other
    /// than `HOST_OK` gives the same `ENGINE_ERR_HOST`.
    const HOST_FAILURE: c_int = 7;

    HOST_FAILURE
}

/// A host that adds the rule `.exe` to its engine from inside the
/// enumeration and then lists its entries.
unsafe extern "C" fn add_rule_then_list(
    host: *mut c_void,
    visit: EntryVisitor,
    context: *mut c_void,
) -> c_int {
    // SAFETY: the tests pass a pointer to a live `AddingHost` as `host`.
    let host = unsafe { &*host.cast::<AddingHost<'_>>() };
    // SAFETY: `host.engine` is the live engine that the test passed to
    // `engine_scan`; the rule is NUL-terminated.
    let code = unsafe { engine_add_rule(host.engine, c".exe".as_ptr()) };
    if code != ENGINE_OK {
        return code;
    }
    // SAFETY: `visit` and `context` come from `engine_scan`.
    unsafe { visit_each(host.entries, visit, context) };
    HOST_OK
}

/// Scans `entries` with [`add_rule_then_list`], which calls the engine
/// back.
pub(super) fn scan_adding_a_rule(
    engine: *mut Engine,
    entries: &[&CStr],
) -> (c_int, usize) {
    let host = AddingHost { engine, entries };
    let mut matched = 0;
    // SAFETY: live handle; `host` lives until the call returns;
    // writable output; the host keeps the contract of `engine_scan`.
    let code = unsafe {
        engine_scan(
            engine,
            Some(add_rule_then_list),
            (&raw const host).cast_mut().cast(),
            &raw mut matched,
        )
    };
    (code, matched)
}

/// Records the rule it gets.
pub(super) unsafe extern "C" fn record_rule(
    user_data: *mut c_void,
    rule: *const c_char,
) {
    // SAFETY: the tests pass a `LogBook` that outlives the engine.
    let book = unsafe { &*user_data.cast::<LogBook>() };
    // SAFETY: NUL-terminated during the call, as the engine promises.
    let rule = unsafe { CStr::from_ptr(rule) };
    book.push(format!("logged {}", rule.to_string_lossy()));
}

/// Removes the handler from inside its own call, then records that it
/// still runs.
pub(super) unsafe extern "C" fn remove_handler_then_record(
    user_data: *mut c_void,
    _rule: *const c_char,
) {
    // SAFETY: the tests pass a `LogBook` that outlives the engine.
    let book = unsafe { &*user_data.cast::<LogBook>() };
    // SAFETY: the engine of the book is live during the call.
    let code = unsafe {
        engine_set_log_handler(book.engine, None, ptr::null_mut(), None)
    };
    book.push(format!("removed with code {code}"));
}

/// Records that the engine released the book.
unsafe extern "C" fn record_destroy(user_data: *mut c_void) {
    // SAFETY: the tests pass a `LogBook` that outlives the engine.
    let book = unsafe { &*user_data.cast::<LogBook>() };
    book.push("destroyed".to_owned());
}

pub(super) fn set_handler(
    engine: *mut Engine,
    handler: LogHandler,
    book: &LogBook,
) -> c_int {
    // SAFETY: null or live handle; the handlers of the tests take a
    // `LogBook` that outlives the engine, run on any thread and do not
    // unwind.
    unsafe {
        engine_set_log_handler(
            engine,
            handler,
            (&raw const *book).cast_mut().cast(),
            Some(record_destroy),
        )
    }
}

pub(super) fn add_rule(engine: *mut Engine, rule: &CStr) -> c_int {
    // SAFETY: live handle, NUL-terminated rule.
    unsafe { engine_add_rule(engine, rule.as_ptr()) }
}

pub(super) fn engine_with(rules: &[&CStr]) -> *mut Engine {
    let engine = engine_new();
    for rule in rules {
        // SAFETY: live handle, NUL-terminated rule.
        let code = unsafe { engine_add_rule(engine, rule.as_ptr()) };
        assert_eq!(code, ENGINE_OK);
    }
    engine
}

pub(super) fn scan(engine: *mut Engine, for_each_entry: ForEachEntry) -> c_int {
    let mut matched = 0;
    // SAFETY: live handle and writable output; `for_each_entry` keeps
    // the contract of `engine_scan`.
    unsafe {
        engine_scan(engine, for_each_entry, ptr::null_mut(), &raw mut matched)
    }
}

pub(super) fn scan_matched(engine: *mut Engine, entries: &[&CStr]) -> usize {
    let mut matched = 0;
    // SAFETY: as in `scan`; `host` points to `entries`, which live
    // until the call returns.
    let code = unsafe {
        engine_scan(
            engine,
            Some(list_entries),
            (&raw const entries).cast_mut().cast(),
            &raw mut matched,
        )
    };
    assert_eq!(code, ENGINE_OK);
    matched
}

pub(super) fn free(engine: *mut Engine) {
    // SAFETY: from `engine_new`, freed once after its last call.
    assert_eq!(unsafe { engine_free(engine) }, ENGINE_OK);
}

pub(super) fn fold(
    name: *const u8,
    len: usize,
    output: *mut u8,
    capacity: usize,
) -> (c_int, usize) {
    let mut written = usize::MAX;
    // SAFETY: the tests pass buffers valid for their lengths.
    let code = unsafe {
        engine_fold_case(name, len, output, capacity, &raw mut written)
    };
    (code, written)
}
