//! A fake host for the tests of the C ABI: its callbacks, the engine it
//! owns, and helpers that call the exported functions.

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
        let events = Mutex::new(Vec::new());
        Self { engine, events }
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

/// An engine that the test owns. Only [`Self::free`] frees it, and it takes
/// the owner, so the handle is live in every method. A method is safe when
/// its other arguments cannot break the contract of the export either.
///
/// There is no `Drop`: a [`LogBook`] is declared after its engine, so the end
/// of the test drops the book first, and `engine_free` in `Drop` would pass
/// [`record_destroy`] a book that is gone. A test that fails before
/// [`Self::free`] leaks the engine.
pub(super) struct OwnedEngine {
    handle: *mut Engine,
}

impl OwnedEngine {
    pub(super) fn with_rules(rules: &[&CStr]) -> Self {
        let handle = engine_new();
        let engine = Self { handle };
        for rule in rules {
            assert_eq!(engine.add_rule(rule), ENGINE_OK);
        }
        engine
    }

    /// The handle for a test that calls an exported function itself.
    pub(super) const fn handle(&self) -> *mut Engine {
        self.handle
    }

    pub(super) fn add_rule(&self, rule: &CStr) -> c_int {
        // SAFETY: live handle, NUL-terminated rule.
        unsafe { engine_add_rule(self.handle, rule.as_ptr()) }
    }

    /// Sets `handler` with `book` as its `user_data`, released by
    /// [`record_destroy`].
    ///
    /// # Safety
    ///
    /// `handler` is one of the handlers below that take a [`LogBook`]. `book`
    /// holds the handle of this engine. Until the last call on this engine
    /// returns, [`Self::free`] included, `book` is not dropped, moved or
    /// borrowed through `&mut`.
    pub(super) unsafe fn set_handler(
        &self,
        handler: LogHandler,
        book: &LogBook,
    ) -> c_int {
        // SAFETY: live handle; the handlers and `record_destroy` run on any
        // thread and do not unwind; `book` stays in place and only shared
        // until the engine is freed, as the caller guarantees.
        unsafe {
            engine_set_log_handler(
                self.handle,
                handler,
                (&raw const *book).cast_mut().cast(),
                Some(record_destroy),
            )
        }
    }

    /// Scans with a host that needs no data of its own: it gets null.
    ///
    /// # Safety
    ///
    /// `for_each_entry` keeps the contract of `engine_scan` and does not
    /// dereference its `host`.
    pub(super) unsafe fn scan(&self, for_each_entry: ForEachEntry) -> c_int {
        let mut matched = 0;
        // SAFETY: live handle and writable output; `for_each_entry` keeps
        // the contract of `engine_scan`, as the caller guarantees.
        unsafe {
            engine_scan(
                self.handle,
                for_each_entry,
                ptr::null_mut(),
                &raw mut matched,
            )
        }
    }

    pub(super) fn scan_matched(&self, entries: &[&CStr]) -> usize {
        let mut matched = 0;
        // SAFETY: live handle and writable output; `host` points to
        // `entries`, which live until the call returns, and `list_entries`
        // keeps the contract of `engine_scan`.
        let code = unsafe {
            engine_scan(
                self.handle,
                Some(list_entries),
                (&raw const entries).cast_mut().cast(),
                &raw mut matched,
            )
        };
        assert_eq!(code, ENGINE_OK);
        matched
    }

    /// Scans `entries` with [`add_rule_then_list`], which calls the engine
    /// back.
    pub(super) fn scan_adding_a_rule(
        &self,
        entries: &[&CStr],
    ) -> (c_int, usize) {
        let engine = self.handle;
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

    pub(super) fn free(self) {
        // SAFETY: from `engine_new`; freed once, since this takes the owner.
        assert_eq!(unsafe { engine_free(self.handle) }, ENGINE_OK);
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

/// Records the rule it gets.
pub(super) unsafe extern "C" fn record_rule(
    user_data: *mut c_void,
    rule: *const c_char,
) {
    // SAFETY: a live, only shared `LogBook`; see `OwnedEngine::set_handler`.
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
    // SAFETY: a live, only shared `LogBook`; see `OwnedEngine::set_handler`.
    let book = unsafe { &*user_data.cast::<LogBook>() };
    // SAFETY: the engine of the book is live during the call.
    let code = unsafe {
        engine_set_log_handler(book.engine, None, ptr::null_mut(), None)
    };
    book.push(format!("removed with code {code}"));
}

/// Records that the engine released the book.
pub(super) unsafe extern "C" fn record_destroy(user_data: *mut c_void) {
    // SAFETY: a live, only shared `LogBook`; see `OwnedEngine::set_handler`.
    let book = unsafe { &*user_data.cast::<LogBook>() };
    book.push("destroyed".to_owned());
}

/// Calls `engine_fold_case` and returns its code and the written length.
///
/// # Safety
///
/// The contract of `engine_fold_case` for `name` and `output`.
pub(super) unsafe fn fold(
    name: *const u8,
    len: usize,
    output: *mut u8,
    capacity: usize,
) -> (c_int, usize) {
    let mut written = usize::MAX;
    // SAFETY: the caller keeps the contract for the buffers; `written` is a
    // local that overlaps neither, and nothing else accesses it.
    let code = unsafe {
        engine_fold_case(name, len, output, capacity, &raw mut written)
    };
    (code, written)
}
