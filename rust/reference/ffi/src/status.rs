//! Status codes of the C ABI and the failures behind them.

// cargo-playbook(file-api): status codes of the C ABI, one constant per code.

use std::ffi::c_int;
use std::str::Utf8Error;

/// The call succeeded. The crate numbers its codes itself: 0 for success,
/// then each failure from 1 in the order it was added.
pub const ENGINE_OK: c_int = 0;
/// A pointer argument is null.
pub const ENGINE_ERR_NULL: c_int = 1;
/// A pointer argument is not aligned for its type.
pub const ENGINE_ERR_MISALIGNED: c_int = 2;
/// The rule is empty or not UTF-8.
pub const ENGINE_ERR_INVALID_RULE: c_int = 3;
/// The host enumeration returned a code other than `HOST_OK`.
pub const ENGINE_ERR_HOST: c_int = 4;
/// An earlier call panicked while it held the engine. Every later call on
/// this engine returns this code; only `engine_free` still works.
pub const ENGINE_ERR_POISONED: c_int = 5;
/// A callback panicked; the panic did not cross the C ABI.
pub const ENGINE_ERR_PANIC: c_int = 6;
/// The input and output buffers overlap without being the same buffer.
pub const ENGINE_ERR_OVERLAP: c_int = 7;
/// The output buffer is smaller than the result.
pub const ENGINE_ERR_TOO_SMALL: c_int = 8;
/// A buffer is longer than a slice can cover, or more names matched than
/// `size_t` can count.
pub const ENGINE_ERR_TOO_LARGE: c_int = 9;

/// Failure of a call, reported to C as its status code.
#[derive(Debug, thiserror::Error)]
pub enum EngineError {
    #[error("{0} pointer is null")]
    Null(&'static str),
    #[error("{0} pointer is not aligned for its type")]
    Misaligned(&'static str),
    #[error("rule is not UTF-8")]
    RuleNotUtf8(#[source] Utf8Error),
    #[error("rule is empty")]
    EmptyRule,
    #[error("the host enumeration failed with code {0}")]
    Host(c_int),
    #[error("an earlier call panicked while it held the engine")]
    Poisoned,
    #[error("a callback panicked")]
    CallbackPanicked,
    #[error("input and output buffers overlap without being the same")]
    Overlap,
    #[error("output buffer is smaller than the result")]
    TooSmall,
    #[error("{0} buffer is longer than a slice can cover")]
    TooLarge(&'static str),
    #[error("more names matched than a usize can count")]
    TooManyMatches,
}

impl EngineError {
    pub const fn code(&self) -> c_int {
        match self {
            Self::Null(_) => ENGINE_ERR_NULL,
            Self::Misaligned(_) => ENGINE_ERR_MISALIGNED,
            Self::RuleNotUtf8(_) | Self::EmptyRule => ENGINE_ERR_INVALID_RULE,
            Self::Host(_) => ENGINE_ERR_HOST,
            Self::Poisoned => ENGINE_ERR_POISONED,
            Self::CallbackPanicked => ENGINE_ERR_PANIC,
            Self::Overlap => ENGINE_ERR_OVERLAP,
            Self::TooSmall => ENGINE_ERR_TOO_SMALL,
            Self::TooLarge(_) | Self::TooManyMatches => ENGINE_ERR_TOO_LARGE,
        }
    }
}
