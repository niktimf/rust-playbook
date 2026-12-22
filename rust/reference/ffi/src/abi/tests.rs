use std::ffi::{c_int, c_void};
use std::ptr;

use super::test_support::{
    LogBook, add_rule, engine_with, fail, fold, free, record_rule,
    remove_handler_then_record, scan, scan_adding_a_rule, scan_matched,
    set_handler,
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

    let (code, written) =
        fold(name.as_ptr(), name.len(), output.as_mut_ptr(), output.len());

    assert_eq!((code, written), (ENGINE_OK, 12));
    assert_eq!(&output[..written], b"c:/tmp/a.exe");
}

#[test]
fn one_buffer_is_folded_in_place() {
    let mut buffer = *b"A.EXE";
    let pointer = buffer.as_mut_ptr();

    let (code, written) = fold(pointer, buffer.len(), pointer, buffer.len());

    assert_eq!((code, written), (ENGINE_OK, 5));
    assert_eq!(&buffer, b"a.exe");
}

#[test]
fn partially_overlapping_buffers_are_refused_untouched() {
    let original = b"ABCDEFGH";
    let mut buffer = *original;
    let pointer = buffer.as_mut_ptr();

    let (code, _) = fold(pointer, 4, pointer.wrapping_add(2), 6);

    assert_eq!(code, ENGINE_ERR_OVERLAP);
    assert_eq!(&buffer, original);
}

#[test]
fn output_shifted_before_the_name_is_refused_untouched() {
    let original = b"ABCDEFGH";
    let mut buffer = *original;
    let pointer = buffer.as_mut_ptr();

    let (code, _) = fold(pointer.wrapping_add(2), 4, pointer, 4);

    assert_eq!(code, ENGINE_ERR_OVERLAP);
    assert_eq!(&buffer, original);
}

#[test]
fn adjacent_halves_of_one_buffer_are_separate() {
    let mut buffer = *b"ABCDEFGH";
    let pointer = buffer.as_mut_ptr();
    let half = 4;

    let (code, written) = fold(pointer, half, pointer.wrapping_add(half), half);

    assert_eq!((code, written), (ENGINE_OK, half));
    assert_eq!(&buffer, b"ABCDabcd");
}

#[test]
fn short_output_is_refused() {
    let name = b"ABC";
    let mut output = [0_u8; 2];

    let (code, _) =
        fold(name.as_ptr(), name.len(), output.as_mut_ptr(), output.len());

    assert_eq!(code, ENGINE_ERR_TOO_SMALL);
}

#[test]
fn scan_counts_the_entries_that_match_a_rule() {
    let engine = engine_with(&[c"/sh", c".exe"]);
    let entries = [c"/bin/sh", c"/usr/bin/top", c"/opt/a.exe"];

    let matched = scan_matched(engine, &entries);

    assert_eq!(matched, 2);
    free(engine);
}

#[test]
fn host_may_add_a_rule_while_it_enumerates() {
    let engine = engine_with(&[c"/sh"]);
    let entries = [c"/bin/sh", c"/opt/a.exe"];

    let outcome = scan_adding_a_rule(engine, &entries);

    assert_eq!(outcome, (ENGINE_OK, 1));
    free(engine);
}

#[test]
fn rule_added_during_a_scan_applies_from_the_next_scan() {
    let engine = engine_with(&[c"/sh"]);
    scan_adding_a_rule(engine, &[]);

    let matched = scan_matched(engine, &[c"/bin/sh", c"/opt/a.exe"]);

    assert_eq!(matched, 2);
    free(engine);
}

#[test]
fn cleared_rules_match_no_entry() {
    let engine = engine_with(&[c"/sh"]);

    // SAFETY: live handle.
    let code = unsafe { engine_clear_rules(engine) };

    let matched = scan_matched(engine, &[c"/bin/sh"]);
    assert_eq!((code, matched), (ENGINE_OK, 0));
    free(engine);
}

#[test]
fn error_code_of_the_host_is_reported() {
    let engine = engine_with(&[]);

    let code = scan(engine, Some(fail));

    assert_eq!(code, ENGINE_ERR_HOST);
    free(engine);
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
    let engine = engine_with(&[]);

    let code = scan(engine, Some(pass_null_name));

    assert_eq!(code, ENGINE_ERR_NULL);
    free(engine);
}

#[test]
fn log_handler_gets_each_added_rule() {
    let engine = engine_with(&[]);
    let book = LogBook::new(engine);
    set_handler(engine, Some(record_rule), &book);

    let code = add_rule(engine, c".exe");

    assert_eq!(code, ENGINE_OK);
    assert_eq!(book.events(), ["logged .exe"]);
    free(engine);
}

#[test]
fn handler_removed_during_its_call_is_destroyed_after_it_returns() {
    let engine = engine_with(&[]);
    let book = LogBook::new(engine);
    set_handler(engine, Some(remove_handler_then_record), &book);

    add_rule(engine, c".exe");

    assert_eq!(book.events(), ["removed with code 0", "destroyed"]);
    free(engine);
}

#[test]
fn replaced_idle_handler_is_destroyed_once() {
    let engine = engine_with(&[]);
    let old = LogBook::new(engine);
    let new = LogBook::new(engine);
    set_handler(engine, Some(record_rule), &old);

    set_handler(engine, Some(record_rule), &new);

    assert_eq!(old.events(), ["destroyed"]);
    free(engine);
}

#[test]
fn engine_free_destroys_the_current_handler() {
    let engine = engine_with(&[]);
    let book = LogBook::new(engine);
    set_handler(engine, Some(record_rule), &book);

    free(engine);

    assert_eq!(book.events(), ["destroyed"]);
}

#[test]
fn refused_registration_keeps_nothing() {
    let engine = ptr::null_mut();
    let book = LogBook::new(engine);

    let code = set_handler(engine, Some(record_rule), &book);

    assert_eq!(code, ENGINE_ERR_NULL);
    assert_eq!(book.events(), Vec::<String>::new());
}

#[test]
fn rule_that_is_not_utf8_is_refused() {
    let engine = engine_with(&[]);

    // SAFETY: live handle, NUL-terminated rule.
    let code = unsafe { engine_add_rule(engine, c"\xff".as_ptr()) };

    assert_eq!(code, ENGINE_ERR_INVALID_RULE);
    free(engine);
}

#[test]
fn null_output_is_refused() {
    let engine = engine_with(&[]);

    // SAFETY: live handle; a null output is allowed.
    let code = unsafe {
        engine_scan(engine, Some(fail), ptr::null_mut(), ptr::null_mut())
    };

    assert_eq!(code, ENGINE_ERR_NULL);
    free(engine);
}
