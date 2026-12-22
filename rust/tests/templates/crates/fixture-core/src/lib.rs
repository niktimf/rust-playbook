//! Core fixture: core-clippy.toml rejects effects inside core and repeats the
//! root settings, because clippy does not merge nested configuration files.

use std::time::{Duration, SystemTime};

/// Returns the moment `delay` after `start`.
#[must_use]
pub fn deadline(start: SystemTime, delay: Duration) -> Option<SystemTime> {
    start.checked_add(delay)
}

/// Reads the clock inside core.
#[must_use]
pub fn now() -> SystemTime {
    SystemTime::now() // expect: clippy::disallowed_methods
}

/// Reads the environment inside core.
#[must_use]
pub fn home() -> Option<String> {
    std::env::var("HOME").ok() // expect: clippy::disallowed_methods
}

/// Connects to a socket inside core.
///
/// # Errors
///
/// Returns the connection error.
pub fn connect() -> std::io::Result<()> {
    let _stream = std::net::TcpStream::connect("127.0.0.1:1")?; // expect: clippy::disallowed_types
    Ok(())
}

/// Creates an unbounded queue: the root channel rules apply in core too.
#[must_use]
pub fn queue() -> std::sync::mpsc::Receiver<u8> {
    let (_sender, receiver) = std::sync::mpsc::channel(); // expect: clippy::disallowed_methods
    receiver
}

/// Takes a flag: the root bool thresholds apply in core too.
#[must_use]
// expect-next: clippy::fn_params_excessive_bools
pub fn mode(enabled: bool) -> u8 {
    u8::from(enabled)
}
