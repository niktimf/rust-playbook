//! Exported functions of the C ABI and the callback that `engine_scan`
//! passes to the host. The body of each is one call of a wrapper from
//! `guard`.

use std::ffi::{c_char, c_int, c_void};
use std::sync::{Arc, Mutex, MutexGuard};

use crate::guard;
use crate::raw;
use crate::rules::{self, Rules, Visit};
use crate::status::EngineError;

/// Handle that the host owns between `engine_new` and `engine_free`.
#[derive(Debug, Default)]
pub struct Engine {
    /// The lock guards which version of the rules is current, not the rules
    /// themselves. A scan clones the `Arc` and runs the host without the
    /// lock, so the host may call the engine from its callback and other
    /// threads do not wait for its enumeration; a change copies the rules
    /// only while a scan holds them. A std `Mutex` on purpose: a panic in a
    /// change poisons it, and later calls refuse rules that may be
    /// half-changed.
    rules: Mutex<Arc<Rules>>,
}

impl Engine {
    pub(crate) fn lock(
        &self,
    ) -> Result<MutexGuard<'_, Arc<Rules>>, EngineError> {
        #[expect(
            clippy::map_err_ignore,
            reason = "PoisonError carries only the guard; the variant names the cause"
        )]
        self.rules.lock().map_err(|_| EngineError::Poisoned)
    }
}

// The `Option` belongs in the alias: cbindgen turns `Option<extern "C" fn>`
// into a nullable function pointer, but `Option` around an alias into an
// undefined struct.
/// The enumeration of the host, or null.
///
/// It calls `visit` with `ctx` and the name of every entry, then returns
/// [`HOST_OK`] or an error code of the host.
pub type ForEachEntry = Option<
    unsafe extern "C" fn(
        host: *mut c_void,
        visit: EntryVisitor,
        ctx: *mut c_void,
    ) -> c_int,
>;

/// The callback that `engine_scan` passes to [`ForEachEntry`].
pub type EntryVisitor =
    unsafe extern "C" fn(ctx: *mut c_void, name: *const c_char);

/// What [`ForEachEntry`] returns when it visited every entry.
pub const HOST_OK: c_int = 0;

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

/// Adds a rule: an entry matches when its name ends with `rule`.
///
/// # Safety
///
/// `engine` is null or a live handle from `engine_new`. `rule` is null or a
/// NUL-terminated string.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn engine_add_rule(
    engine: *mut Engine,
    rule: *const c_char,
) -> c_int {
    // Bound before the call: inside the `unsafe` block below its own unsafe
    // operation would merge with the call of the wrapper.
    let add = |rules: &mut Rules| {
        // SAFETY: `rule` is null or NUL-terminated and stays unchanged during
        // the call, as the caller guarantees.
        rules.add(unsafe { raw::c_str(rule, "rule") }?)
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
        guard::call(engine, |rules| {
            rules.clear();
            Ok(())
        })
    }
}

/// Asks the host for every entry and writes to `matched` how many names
/// match a rule.
///
/// # Safety
///
/// `engine` is null or a live handle from `engine_new`. `matched` is null or
/// valid for writing one value. `for_each_entry` is null or calls `visit`
/// only before it returns, with `ctx` and a name that is null or
/// NUL-terminated; it does not unwind and does not free this engine. It may
/// call this engine otherwise: the scan uses the rules it started with, and
/// rules added or cleared meanwhile apply from the next scan.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn engine_scan(
    engine: *mut Engine,
    for_each_entry: ForEachEntry,
    host: *mut c_void,
    matched: *mut usize,
) -> c_int {
    let scan = |rules: &Rules| {
        // SAFETY: `matched` is null or writable, as the caller guarantees.
        let matched = unsafe { raw::output(matched, "matched") }?;
        let for_each_entry =
            for_each_entry.ok_or(EngineError::Null("for_each_entry"))?;
        let mut visit = Visit::new(rules);
        // SAFETY: the host calls `visit_entry` with the `Visit` above only
        // before it returns, as the caller guarantees.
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
/// place.
///
/// # Safety
///
/// `name` is null with `len` zero or points to `len` readable bytes.
/// `output` is null with `capacity` zero or points to `capacity` writable
/// bytes. The two are the same buffer or do not overlap. `written` is null
/// or valid for writing one value and overlaps neither buffer.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn engine_fold_case(
    name: *const u8,
    len: usize,
    output: *mut u8,
    capacity: usize,
    written: *mut usize,
) -> c_int {
    let fold = || {
        // SAFETY: `written` is null or writable and overlaps neither buffer,
        // as the caller guarantees.
        let written = unsafe { raw::output(written, "written") }?;
        // SAFETY: valid buffers, as the caller guarantees; `in_out` refuses
        // a partial overlap.
        let buffers = unsafe { raw::in_out(name, len, output, capacity) }?;
        written.write(rules::fold_case(buffers)?);
        Ok(())
    };
    guard::run(fold)
}

/// The [`EntryVisitor`] of `engine_scan`.
unsafe extern "C" fn visit_entry(ctx: *mut c_void, name: *const c_char) {
    // SAFETY: the host passes the `ctx` that `engine_scan` gave it and a name
    // that is null or NUL-terminated, as the contract of `engine_scan` says.
    unsafe { guard::visit(ctx, name, Visit::record) }
}

#[cfg(test)]
mod tests {
    use std::ffi::CStr;
    use std::ptr;

    use super::*;
    use crate::status::{
        ENGINE_ERR_HOST, ENGINE_ERR_INVALID_RULE, ENGINE_ERR_NULL,
        ENGINE_ERR_OVERLAP, ENGINE_ERR_TOO_SMALL, ENGINE_OK,
    };

    /// Visits each of `entries`.
    ///
    /// # Safety
    ///
    /// `visit` and `ctx` come from `engine_scan`.
    unsafe fn visit_each(
        entries: &[&CStr],
        visit: EntryVisitor,
        ctx: *mut c_void,
    ) {
        for name in entries {
            // SAFETY: `visit` and `ctx` come from `engine_scan`, as the
            // caller guarantees; the name is NUL-terminated.
            unsafe { visit(ctx, name.as_ptr()) };
        }
    }

    /// A host that lists the entries `host` points to, a `&[&CStr]`.
    unsafe extern "C" fn list_entries(
        host: *mut c_void,
        visit: EntryVisitor,
        ctx: *mut c_void,
    ) -> c_int {
        // SAFETY: the tests pass a pointer to a live `&[&CStr]` as `host`.
        let entries = unsafe { *host.cast::<&[&CStr]>() };
        // SAFETY: `visit` and `ctx` come from `engine_scan`.
        unsafe { visit_each(entries, visit, ctx) };
        HOST_OK
    }

    unsafe extern "C" fn fail(
        _host: *mut c_void,
        _visit: EntryVisitor,
        _ctx: *mut c_void,
    ) -> c_int {
        /// A host error code that the engine does not know.
        const HOST_FAILURE: c_int = 7;

        HOST_FAILURE
    }

    unsafe extern "C" fn pass_null_name(
        _host: *mut c_void,
        visit: EntryVisitor,
        ctx: *mut c_void,
    ) -> c_int {
        // SAFETY: `visit` and `ctx` come from `engine_scan`; a null name is
        // allowed.
        unsafe { visit(ctx, ptr::null()) };
        HOST_OK
    }

    /// What [`add_rule_then_list`] gets as `host`.
    struct AddingHost<'e> {
        engine: *mut Engine,
        entries: &'e [&'e CStr],
    }

    /// A host that adds the rule `.exe` to its engine from inside the
    /// enumeration and then lists its entries.
    unsafe extern "C" fn add_rule_then_list(
        host: *mut c_void,
        visit: EntryVisitor,
        ctx: *mut c_void,
    ) -> c_int {
        // SAFETY: the tests pass a pointer to a live `AddingHost` as `host`.
        let host = unsafe { &*host.cast::<AddingHost<'_>>() };
        // SAFETY: `host.engine` is the live engine that the test passed to
        // `engine_scan`; the rule is NUL-terminated.
        let code = unsafe { engine_add_rule(host.engine, c".exe".as_ptr()) };
        if code != ENGINE_OK {
            return code;
        }
        // SAFETY: `visit` and `ctx` come from `engine_scan`.
        unsafe { visit_each(host.entries, visit, ctx) };
        HOST_OK
    }

    /// Scans `entries` with [`add_rule_then_list`], which calls the engine
    /// back.
    fn scan_adding_a_rule(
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

    fn engine_with(rules: &[&CStr]) -> *mut Engine {
        let engine = engine_new();
        for rule in rules {
            // SAFETY: live handle, NUL-terminated rule.
            let code = unsafe { engine_add_rule(engine, rule.as_ptr()) };
            assert_eq!(code, ENGINE_OK);
        }
        engine
    }

    fn scan(engine: *mut Engine, for_each_entry: ForEachEntry) -> c_int {
        let mut matched = 0;
        // SAFETY: live handle and writable output; `for_each_entry` keeps
        // the contract of `engine_scan`.
        unsafe {
            engine_scan(
                engine,
                for_each_entry,
                ptr::null_mut(),
                &raw mut matched,
            )
        }
    }

    fn scan_matched(engine: *mut Engine, entries: &[&CStr]) -> usize {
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

    fn free(engine: *mut Engine) {
        // SAFETY: from `engine_new`, freed once after its last call.
        assert_eq!(unsafe { engine_free(engine) }, ENGINE_OK);
    }

    fn fold(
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

        let (code, written) =
            fold(pointer, buffer.len(), pointer, buffer.len());

        assert_eq!((code, written), (ENGINE_OK, 5));
        assert_eq!(&buffer, b"a.exe");
    }

    #[test]
    fn partially_overlapping_buffers_are_refused_untouched() {
        let mut buffer = *b"ABCDEFGH";
        let pointer = buffer.as_mut_ptr();

        let (code, _) = fold(pointer, 4, pointer.wrapping_add(2), 6);

        assert_eq!(code, ENGINE_ERR_OVERLAP);
        assert_eq!(&buffer, b"ABCDEFGH");
    }

    #[test]
    fn output_shifted_before_the_name_is_refused_untouched() {
        let mut buffer = *b"ABCDEFGH";
        let pointer = buffer.as_mut_ptr();

        let (code, _) = fold(pointer.wrapping_add(2), 4, pointer, 4);

        assert_eq!(code, ENGINE_ERR_OVERLAP);
        assert_eq!(&buffer, b"ABCDEFGH");
    }

    #[test]
    fn adjacent_halves_of_one_buffer_are_separate() {
        let mut buffer = *b"ABCDEFGH";
        let pointer = buffer.as_mut_ptr();

        let (code, written) = fold(pointer, 4, pointer.wrapping_add(4), 4);

        assert_eq!((code, written), (ENGINE_OK, 4));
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

        assert_eq!((code, scan_matched(engine, &[c"/bin/sh"])), (ENGINE_OK, 0));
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
        let engine = engine_with(&[]);

        let code = scan(engine, Some(pass_null_name));

        assert_eq!(code, ENGINE_ERR_NULL);
        free(engine);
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
}
