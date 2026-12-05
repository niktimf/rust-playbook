//! The handle that the host owns, and the log handler of the host that it
//! keeps. `guard` locks the handle, and `abi` exports its operations.

use std::ffi::{CStr, c_char, c_void};
use std::mem;
use std::sync::{Arc, Mutex, MutexGuard, PoisonError};

use crate::rules::Rules;
use crate::status::EngineError;

/// Releases the `user_data` of a log handler, or null when it needs no
/// release.
pub type DestroyUserData = Option<unsafe extern "C" fn(user_data: *mut c_void)>;

/// A log handler that `engine_set_log_handler` stored. Each call of the
/// handler holds a clone of its `Arc`, so `destroy` runs only after the last
/// call returns: when the handler is replaced or removed, or in
/// `engine_free`.
#[derive(Debug)]
pub(crate) struct LogSink {
    handler: unsafe extern "C" fn(*mut c_void, *const c_char),
    user_data: *mut c_void,
    destroy: DestroyUserData,
}

// SAFETY: the host promises in `engine_set_log_handler` that `handler`,
// `destroy` and `user_data` work on any thread, also at once.
unsafe impl Send for LogSink {}

// SAFETY: as for `Send`.
unsafe impl Sync for LogSink {}

impl LogSink {
    /// # Safety
    ///
    /// The contract of `engine_set_log_handler`: `handler` and `destroy` run
    /// on any thread, also at once, and do not unwind; `user_data` stays
    /// valid for them until `destroy` gets it.
    pub(crate) const unsafe fn new(
        handler: unsafe extern "C" fn(*mut c_void, *const c_char),
        user_data: *mut c_void,
        destroy: DestroyUserData,
    ) -> Self {
        Self {
            handler,
            user_data,
            destroy,
        }
    }

    fn log(&self, rule: &CStr) {
        // SAFETY: `user_data` is valid until `destroy`, which waits for this
        // call; the rule lives during the call; see `LogSink::new`.
        unsafe { (self.handler)(self.user_data, rule.as_ptr()) };
    }
}

impl Drop for LogSink {
    fn drop(&mut self) {
        if let Some(destroy) = self.destroy {
            // SAFETY: the last use of `user_data`: no call of the handler
            // holds this sink any more; see `LogSink::new`.
            unsafe { destroy(self.user_data) };
        }
    }
}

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
    /// The log handler of the host. A call of the handler clones the `Arc`
    /// under the lock and runs the handler without it, so the handler may
    /// call the engine back; the last clone to drop calls `destroy`.
    log: Mutex<Option<Arc<LogSink>>>,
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

    /// Changes the rules under the lock. A panic in `change` poisons the
    /// mutex, and later calls get `ENGINE_ERR_POISONED`. A scan that holds
    /// the old rules keeps them: `Arc::make_mut` copies them first.
    pub(crate) fn change_rules(
        &self,
        change: impl FnOnce(&mut Rules) -> Result<(), EngineError>,
    ) -> Result<(), EngineError> {
        change(Arc::make_mut(&mut *self.lock()?))
    }

    /// The slot of the log handler. Its poison is ignored: a panic cannot
    /// leave an `Option` half-replaced.
    fn log_slot(&self) -> MutexGuard<'_, Option<Arc<LogSink>>> {
        self.log.lock().unwrap_or_else(PoisonError::into_inner)
    }

    /// Replaces the log handler. The old one is dropped after the lock is
    /// released, so other threads do not wait for its `destroy`.
    pub(crate) fn set_log(&self, sink: Option<LogSink>) {
        let old = mem::replace(&mut *self.log_slot(), sink.map(Arc::new));
        drop(old);
    }

    /// Passes `rule` to the log handler, if one is set, without the lock.
    pub(crate) fn log(&self, rule: &CStr) {
        let sink = self.log_slot().clone();
        if let Some(sink) = sink {
            sink.log(rule);
        }
    }
}
