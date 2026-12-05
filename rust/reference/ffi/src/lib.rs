//! A C ABI over a rule set that matches entry names by suffix: the reference
//! of the card on panics at the C ABI in the rust-unsafe skill.
//!
//! The only crate of the reference workspace with unsafe code. It is allowed
//! in `raw` and `buffers`, which turn pointers from C into references and
//! slices, in `guard`, whose wrappers run the body of every function with a C
//! ABI, in `engine`, which calls the log handler of the host, and in `abi`,
//! which exports the symbols. `rules` and `status` are safe code.

// `catch_unwind` in `guard` catches nothing when panics abort, and a build
// system may override the profile of Cargo.toml.
#[cfg(panic = "abort")]
compile_error!("catch_unwind at the C ABI needs panic = \"unwind\"");

#[allow(unsafe_code, reason = "exported symbols take raw pointers from C")]
pub mod abi;
#[allow(unsafe_code, reason = "turns buffers from C into slices")]
mod buffers;
#[allow(unsafe_code, reason = "calls the log handler of the host")]
mod engine;
#[allow(unsafe_code, reason = "wrappers turn raw pointers into references")]
mod guard;
#[allow(unsafe_code, reason = "turns raw pointers from C into references")]
mod raw;
mod rules;
pub mod status;
