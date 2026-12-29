//! The wrappers that run the body of every function with a C ABI. A panic
//! that reaches the C ABI aborts the host process, so each wrapper runs the
//! body, and the conversion of its error into a status code, inside
//! `catch_unwind`. `tests/panic_guard.rs` checks that the body of every such
//! function is one call of a wrapper from this module. A wrapper that
//! dereferences a raw pointer is an `unsafe fn`: the export calls it in an
//! `unsafe` block whose `SAFETY` comment points to its own contract.

// cargo-playbook(file-api): tests/panic_guard.rs requires every wrapper in
// this module.

use std::ffi::{CStr, c_char, c_int, c_void};
use std::panic::{self, AssertUnwindSafe};
use std::ptr;
use std::sync::Arc;

use crate::engine::Engine;
use crate::raw;
use crate::rules::{Rules, Visit};
use crate::status::{ENGINE_ERR_PANIC, ENGINE_OK, EngineError};

/// Runs `body` and turns its outcome into a status code, both inside
/// `catch_unwind`: `Display` and `Drop` of an error may panic as well. An
/// export without a handle calls it directly.
pub(crate) fn run(body: impl FnOnce() -> Result<(), EngineError>) -> c_int {
    panic::catch_unwind(AssertUnwindSafe(|| match body() {
        Ok(()) => ENGINE_OK,
        Err(error) => error.code(),
    }))
    .unwrap_or(ENGINE_ERR_PANIC)
}

/// Runs `engine_new`: a panic returns null, as a failed allocation does.
pub(crate) fn create<T>(new: impl FnOnce() -> T) -> *mut T {
    panic::catch_unwind(AssertUnwindSafe(|| {
        let object = new();
        Box::into_raw(Box::new(object))
    }))
    .unwrap_or(ptr::null_mut())
}

/// Runs an exported call with a handle. A poisoned handle refuses it with
/// `ENGINE_ERR_POISONED`: an earlier panic may have left its rules
/// half-changed.
///
/// # Safety
///
/// `engine` is null, misaligned, or a live handle from `engine_new`.
pub(crate) unsafe fn call(
    engine: *mut Engine,
    body: impl FnOnce(&Engine) -> Result<(), EngineError>,
) -> c_int {
    run(|| {
        // SAFETY: null, misaligned or live, as the caller guarantees. The
        // handle is only shared: the host may call from several threads,
        // and the mutexes inside serialize the changes.
        let engine = unsafe { raw::shared(engine, "engine") }?;
        drop(engine.lock()?);
        body(engine)
    })
}

/// Runs an exported call that only reads the rules of a handle. It takes a
/// snapshot under the lock and runs `body` without it: `body` may call the
/// host, and the host may call the engine back.
///
/// # Safety
///
/// `engine` is null, misaligned, or a live handle from `engine_new`.
pub(crate) unsafe fn read(
    engine: *mut Engine,
    body: impl FnOnce(&Rules) -> Result<(), EngineError>,
) -> c_int {
    run(|| {
        // SAFETY: null, misaligned or live, as the caller guarantees.
        let engine = unsafe { raw::shared(engine, "engine") }?;
        let snapshot = Arc::clone(&*engine.lock()?);
        body(&snapshot)
    })
}

/// Runs `engine_free`. It skips the poison check of [`call`]: a poisoned
/// handle is freed too.
///
/// # Safety
///
/// `handle` is null, misaligned, or a handle from [`create`] that is freed
/// once, after every other call on it has returned.
pub(crate) unsafe fn free<T>(handle: *mut T) -> c_int {
    run(|| {
        if handle.is_null() {
            return Ok(());
        }
        if !handle.is_aligned() {
            return Err(EngineError::Misaligned("engine"));
        }
        // SAFETY: non-null and aligned, so a handle from `create` freed
        // once, as the caller guarantees.
        drop(unsafe { Box::from_raw(handle) });
        Ok(())
    })
}

/// Runs a callback that `engine_scan` passes to the host. A callback returns
/// nothing, so its failure, a panic included, stays in the `Visit` for
/// `engine_scan` to report.
///
/// # Safety
///
/// `context` is null, misaligned, or the `Visit` that `engine_scan` passed to
/// the host, alive and unaliased during the call. `name` is null or a
/// NUL-terminated string that stays unchanged during the call.
pub(crate) unsafe fn visit<'r>(
    context: *mut c_void,
    name: *const c_char,
    body: impl FnOnce(&mut Visit<'r>, &CStr),
) {
    // SAFETY: null, misaligned or a live unaliased `Visit`, as the caller
    // guarantees.
    let Ok(visit) =
        (unsafe { raw::unique(context.cast::<Visit<'r>>(), "context") })
    else {
        // Nowhere to report: the host passed back a context it did not get.
        return;
    };
    // The failure is recorded inside `catch_unwind` too: dropping an error
    // that the visit already holds may panic.
    let caught = panic::catch_unwind(AssertUnwindSafe(|| {
        // SAFETY: null or NUL-terminated and unchanged during the call, as
        // the caller guarantees.
        match unsafe { raw::c_str(name, "entry name") } {
            Ok(name) => body(&mut *visit, name),
            Err(error) => visit.fail(error),
        }
    }));
    if caught.is_err() {
        visit.fail(EngineError::CallbackPanicked);
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::status::{ENGINE_ERR_NULL, ENGINE_ERR_POISONED};

    /// A handle whose mutex a panicking call has poisoned.
    fn poisoned_engine() -> *mut Engine {
        let engine = create(Engine::default);
        // SAFETY: a live handle from `create`.
        unsafe {
            call(engine, |engine| {
                engine.change_rules(|_| panic!("bug in a change"))
            })
        };
        engine
    }

    #[test]
    fn panic_in_a_call_returns_the_panic_code() {
        let engine = create(Engine::default);

        // SAFETY: a live handle from `create`.
        let code = unsafe { call(engine, |_| panic!("bug in a call")) };

        assert_eq!(code, ENGINE_ERR_PANIC);
        // SAFETY: from `create`, freed once after its last call.
        unsafe { free(engine) };
    }

    #[test]
    fn call_after_a_panic_gets_the_poisoned_code() {
        let engine = poisoned_engine();

        // SAFETY: a live handle from `create`.
        let code = unsafe { call(engine, |_| Ok(())) };

        assert_eq!(code, ENGINE_ERR_POISONED);
        // SAFETY: from `create`, freed once after its last call.
        unsafe { free(engine) };
    }

    #[test]
    fn poisoned_handle_is_still_released() {
        let engine = poisoned_engine();

        // SAFETY: from `create`, freed once after its last call.
        let code = unsafe { free(engine) };

        assert_eq!(code, ENGINE_OK);
    }

    #[test]
    fn panic_in_an_export_without_a_handle_returns_the_panic_code() {
        let code = run(|| panic!("bug in an export"));

        assert_eq!(code, ENGINE_ERR_PANIC);
    }

    #[test]
    fn panic_in_a_constructor_returns_null() {
        let engine = create::<Engine>(|| panic!("bug in a constructor"));

        assert!(engine.is_null());
    }

    #[test]
    fn panic_in_drop_is_reported_by_free() {
        struct PanicsOnDrop;
        impl Drop for PanicsOnDrop {
            fn drop(&mut self) {
                panic!("bug in drop");
            }
        }
        let handle = create(|| PanicsOnDrop);

        // SAFETY: from `create`, freed once.
        let freed = unsafe { free(handle) };

        assert_eq!(freed, ENGINE_ERR_PANIC);
    }

    #[test]
    fn panic_in_a_callback_stays_in_the_visit() {
        let rules = Rules::default();
        let mut visit = Visit::new(&rules);
        let context = (&raw mut visit).cast::<c_void>();

        // SAFETY: `context` is a live `Visit`, the name is NUL-terminated.
        unsafe {
            super::visit(context, c"a".as_ptr(), |_, _| {
                panic!("bug in a callback")
            });
        }

        assert!(matches!(visit.finish(), Err(EngineError::CallbackPanicked)));
    }

    #[test]
    fn null_name_in_a_callback_stays_in_the_visit() {
        let rules = Rules::default();
        let mut visit = Visit::new(&rules);
        let context = (&raw mut visit).cast::<c_void>();

        // SAFETY: `context` is a live `Visit`; a null name is allowed.
        unsafe { super::visit(context, ptr::null(), Visit::record) };

        assert!(matches!(visit.finish(), Err(EngineError::Null("entry name"))));
    }

    #[test]
    fn null_handle_is_refused() {
        // SAFETY: a null handle is allowed.
        let code = unsafe { call(ptr::null_mut(), |_| Ok(())) };

        assert_eq!(code, ENGINE_ERR_NULL);
    }
}
