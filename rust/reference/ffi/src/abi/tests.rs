use std::ffi::{c_int, c_void};
use std::ptr;

use super::test_support::{
    LogBook, OwnedEngine, fail, fold, record_destroy, record_rule,
    remove_handler_then_record,
};
use super::*;
use crate::status::{
    ENGINE_ERR_HOST, ENGINE_ERR_INVALID_RULE, ENGINE_ERR_NULL,
    ENGINE_ERR_OVERLAP, ENGINE_ERR_TOO_SMALL, ENGINE_OK,
};

#[test]
fn separate_buffers_get_the_folded_name() {
    let name = b"C:/Tmp/A.EXE";
    let mut output = [0_u8; 16];

    // SAFETY: each pointer comes with the length of its own array.
    let (code, written) = unsafe {
        fold(name.as_ptr(), name.len(), output.as_mut_ptr(), output.len())
    };

    assert_eq!((code, written), (ENGINE_OK, 12));
    assert_eq!(&output[..written], b"c:/tmp/a.exe");
}

#[test]
fn one_buffer_is_folded_in_place() {
    let mut buffer = *b"A.EXE";
    let pointer = buffer.as_mut_ptr();

    // SAFETY: `pointer` is valid for the whole buffer, reads and writes.
    let (code, written) =
        unsafe { fold(pointer, buffer.len(), pointer, buffer.len()) };

    assert_eq!((code, written), (ENGINE_OK, 5));
    assert_eq!(&buffer, b"a.exe");
}

#[test]
fn partially_overlapping_buffers_are_refused_untouched() {
    let original = b"ABCDEFGH";
    let mut buffer = *original;
    let pointer = buffer.as_mut_ptr();

    // SAFETY: both ranges lie in the buffer.
    let (code, _) = unsafe { fold(pointer, 4, pointer.wrapping_add(2), 6) };

    assert_eq!(code, ENGINE_ERR_OVERLAP);
    assert_eq!(&buffer, original);
}

#[test]
fn output_shifted_before_the_name_is_refused_untouched() {
    let original = b"ABCDEFGH";
    let mut buffer = *original;
    let pointer = buffer.as_mut_ptr();

    // SAFETY: both ranges lie in the buffer.
    let (code, _) = unsafe { fold(pointer.wrapping_add(2), 4, pointer, 4) };

    assert_eq!(code, ENGINE_ERR_OVERLAP);
    assert_eq!(&buffer, original);
}

#[test]
fn adjacent_halves_of_one_buffer_are_separate() {
    let mut buffer = *b"ABCDEFGH";
    let pointer = buffer.as_mut_ptr();
    let half = 4;

    // SAFETY: the two halves of the buffer.
    let (code, written) =
        unsafe { fold(pointer, half, pointer.wrapping_add(half), half) };

    assert_eq!((code, written), (ENGINE_OK, half));
    assert_eq!(&buffer, b"ABCDabcd");
}

#[test]
fn short_output_is_refused() {
    let name = b"ABC";
    let mut output = [0_u8; 2];

    // SAFETY: each pointer comes with the length of its own array.
    let (code, _) = unsafe {
        fold(name.as_ptr(), name.len(), output.as_mut_ptr(), output.len())
    };

    assert_eq!(code, ENGINE_ERR_TOO_SMALL);
}

#[test]
fn scan_counts_the_entries_that_match_a_rule() {
    let engine = OwnedEngine::with_rules(&[c"/sh", c".exe"]);
    let entries = [c"/bin/sh", c"/usr/bin/top", c"/opt/a.exe"];

    let matched = engine.scan_matched(&entries);

    assert_eq!(matched, 2);
    engine.free();
}

#[test]
fn host_may_add_a_rule_while_it_enumerates() {
    let engine = OwnedEngine::with_rules(&[c"/sh"]);
    let entries = [c"/bin/sh", c"/opt/a.exe"];

    let outcome = engine.scan_adding_a_rule(&entries);

    assert_eq!(outcome, (ENGINE_OK, 1));
    engine.free();
}

#[test]
fn rule_added_during_a_scan_applies_from_the_next_scan() {
    let engine = OwnedEngine::with_rules(&[c"/sh"]);
    engine.scan_adding_a_rule(&[]);

    let matched = engine.scan_matched(&[c"/bin/sh", c"/opt/a.exe"]);

    assert_eq!(matched, 2);
    engine.free();
}

#[test]
fn cleared_rules_match_no_entry() {
    let engine = OwnedEngine::with_rules(&[c"/sh"]);

    // SAFETY: live handle.
    let code = unsafe { engine_clear_rules(engine.handle()) };

    let matched = engine.scan_matched(&[c"/bin/sh"]);
    assert_eq!((code, matched), (ENGINE_OK, 0));
    engine.free();
}

#[test]
fn error_code_of_the_host_is_reported() {
    let engine = OwnedEngine::with_rules(&[]);

    // SAFETY: `fail` only returns a code.
    let code = unsafe { engine.scan(Some(fail)) };

    assert_eq!(code, ENGINE_ERR_HOST);
    engine.free();
}

#[test]
fn null_name_from_the_host_is_reported() {
    unsafe extern "C" fn pass_null_name(
        _host: *mut c_void,
        visit: EntryVisitor,
        context: *mut c_void,
    ) -> c_int {
        // SAFETY: `visit` and `context` come from `engine_scan`; a null name is
        // allowed.
        unsafe { visit(context, ptr::null()) };
        HOST_OK
    }
    let engine = OwnedEngine::with_rules(&[]);

    // SAFETY: `pass_null_name` visits with the `context` it gets and does not
    // use its `host`.
    let code = unsafe { engine.scan(Some(pass_null_name)) };

    assert_eq!(code, ENGINE_ERR_NULL);
    engine.free();
}

#[test]
fn log_handler_gets_each_added_rule() {
    let engine = OwnedEngine::with_rules(&[]);
    let book = LogBook::new(engine.handle());
    // SAFETY: a `LogBook` handler; `book` is of this engine, stays in place
    // and is only shared until `engine.free()` returns.
    unsafe { engine.set_handler(Some(record_rule), &book) };

    let code = engine.add_rule(c".exe");

    assert_eq!(code, ENGINE_OK);
    assert_eq!(book.events(), ["logged .exe"]);
    engine.free();
}

#[test]
fn handler_removed_during_its_call_is_destroyed_after_it_returns() {
    let engine = OwnedEngine::with_rules(&[]);
    let book = LogBook::new(engine.handle());
    // SAFETY: a `LogBook` handler; `book` is of this engine, stays in place
    // and is only shared until `engine.free()` returns.
    unsafe { engine.set_handler(Some(remove_handler_then_record), &book) };

    engine.add_rule(c".exe");

    assert_eq!(book.events(), ["removed with code 0", "destroyed"]);
    engine.free();
}

#[test]
fn replaced_idle_handler_is_destroyed_once() {
    let engine = OwnedEngine::with_rules(&[]);
    let old = LogBook::new(engine.handle());
    let new = LogBook::new(engine.handle());
    // SAFETY: a `LogBook` handler; `old` is of this engine, stays in place
    // and is only shared until `engine.free()` returns.
    unsafe { engine.set_handler(Some(record_rule), &old) };

    // SAFETY: a `LogBook` handler; `new` is of this engine, stays in place
    // and is only shared until `engine.free()` returns.
    unsafe { engine.set_handler(Some(record_rule), &new) };

    assert_eq!(old.events(), ["destroyed"]);
    engine.free();
}

#[test]
fn engine_free_destroys_the_current_handler() {
    let engine = OwnedEngine::with_rules(&[]);
    let book = LogBook::new(engine.handle());
    // SAFETY: a `LogBook` handler; `book` is of this engine, stays in place
    // and is only shared until `engine.free()` returns.
    unsafe { engine.set_handler(Some(record_rule), &book) };

    engine.free();

    assert_eq!(book.events(), ["destroyed"]);
}

#[test]
fn refused_registration_keeps_nothing() {
    let engine = ptr::null_mut();
    let book = LogBook::new(engine);

    // SAFETY: a null handle is allowed; `book` is valid for both functions
    // and outlives the refused call, which keeps nothing.
    let code = unsafe {
        engine_set_log_handler(
            engine,
            Some(record_rule),
            (&raw const book).cast_mut().cast(),
            Some(record_destroy),
        )
    };

    assert_eq!(code, ENGINE_ERR_NULL);
    assert_eq!(book.events(), Vec::<String>::new());
}

#[test]
fn rule_that_is_not_utf8_is_refused() {
    let engine = OwnedEngine::with_rules(&[]);

    let code = engine.add_rule(c"\xff");

    assert_eq!(code, ENGINE_ERR_INVALID_RULE);
    engine.free();
}

#[test]
fn null_output_is_refused() {
    let engine = OwnedEngine::with_rules(&[]);

    // SAFETY: live handle; a null output is allowed.
    let code = unsafe {
        engine_scan(
            engine.handle(),
            Some(fail),
            ptr::null_mut(),
            ptr::null_mut(),
        )
    };

    assert_eq!(code, ENGINE_ERR_NULL);
    engine.free();
}
