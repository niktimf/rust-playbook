//! Status codes of the C ABI and the failures behind them.

use std::ffi::c_int;
use std::str::Utf8Error;

pub const ENGINE_OK: c_int = 0;
pub const ENGINE_ERR_NULL: c_int = 1;
pub const ENGINE_ERR_MISALIGNED: c_int = 2;
pub const ENGINE_ERR_INVALID_RULE: c_int = 3;
pub const ENGINE_ERR_HOST: c_int = 4;
pub const ENGINE_ERR_POISONED: c_int = 5;
pub const ENGINE_ERR_PANIC: c_int = 6;
pub const ENGINE_ERR_OVERLAP: c_int = 7;
pub const ENGINE_ERR_TOO_SMALL: c_int = 8;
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
            Self::TooLarge(_) => ENGINE_ERR_TOO_LARGE,
        }
    }
}
