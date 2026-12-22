//! Application fixture: every marked line triggers exactly the named lint and
//! unmarked lines trigger nothing.

pub mod after_tests;
pub mod checks;
pub mod imports;
mod internal;
mod layout;
pub mod ordering;
pub mod quality;

use std::io::Write;
use std::sync::Arc;
use std::sync::mpsc::{Receiver, SyncSender, channel, sync_channel};
use std::time::SystemTime;

pub use layout::inner::depth;

/// Uses both items of the private module.
#[must_use]
pub const fn internal_total() -> u8 {
    internal::shared() + internal::exported()
}

/// The application reads the clock; only core may not.
#[must_use]
pub fn now() -> SystemTime {
    SystemTime::now()
}

/// Uses the core crate through a path dependency without a version.
#[must_use]
pub fn core_mode() -> u8 {
    fixture_core::mode(true)
}

/// A public type without `Debug`. Functions precede it, so it also
/// breaks the item order.
// expect-next: clippy::arbitrary_source_item_ordering
pub struct NoDebug; // expect: missing_debug_implementations

/// Two flags of a domain object.
#[derive(Debug)]
// expect-next: clippy::struct_excessive_bools
pub struct Flags {
    pub admin: bool,
    pub active: bool,
}

/// CLI flags are independent facts, so the exception is explained.
#[derive(Debug)]
#[expect(clippy::struct_excessive_bools, reason = "independent CLI flags")]
pub struct CliArgs {
    pub verbose: bool,
    pub dry_run: bool,
}

/// Mixed field visibility.
#[derive(Debug)]
pub struct Account {
    pub id: u64,
    balance: u64, // expect: clippy::partial_pub_fields
}

impl Account {
    /// Creates an account.
    #[must_use]
    pub const fn new(id: u64, balance: u64) -> Self {
        Self { id, balance }
    }

    /// Returns the balance.
    #[must_use]
    pub const fn balance(&self) -> u64 {
        self.balance
    }
}

/// Parses with `unwrap`.
///
/// # Panics
///
/// Panics when `raw` is not a port.
#[must_use]
pub fn port_unwrap(raw: &str) -> u16 {
    raw.parse().unwrap() // expect: clippy::unwrap_used
}

/// Parses with `expect`.
///
/// # Panics
///
/// Panics when `raw` is not a port.
#[must_use]
pub fn port_expect(raw: &str) -> u16 {
    raw.parse().expect("caller passes a port") // expect: clippy::expect_used
}

/// Panics unconditionally.
///
/// # Panics
///
/// Always.
pub fn boom() {
    panic!("boom"); // expect: clippy::panic
}

/// Is not written yet.
#[must_use]
pub fn later() -> u8 {
    todo!() // expect: clippy::todo
}

/// Picks a value.
///
/// # Panics
///
/// Panics when `value` is not zero.
#[must_use]
pub fn pick(value: u8) -> u8 {
    match value {
        0 => 1,
        _ => unreachable!("value is always zero"), // expect: clippy::unreachable
    }
}

/// Asserts inside a fallible function.
///
/// # Errors
///
/// Returns an error above 100.
///
/// # Panics
///
/// Panics when `value` is zero.
// expect-next: clippy::panic_in_result_fn
pub fn checked(value: u8) -> Result<u8, String> {
    const LIMIT: u8 = 100;
    assert!(value > 0, "value must be positive");
    if value > LIMIT {
        return Err(format!("{value} is above {LIMIT}"));
    }
    Ok(value)
}

/// Prints a debug value.
#[must_use]
pub fn traced(value: u8) -> u8 {
    dbg!(value) // expect: clippy::dbg_macro
}

/// Drops the source error.
///
/// # Errors
///
/// Returns a message when `raw` is not a number.
pub fn parse(raw: &str) -> Result<u16, String> {
    raw.parse().map_err(|_| "not a number".to_owned()) // expect: clippy::map_err_ignore
}

/// Ignores a send error.
pub fn notify(sender: &SyncSender<u8>) {
    let _: Result<(), std::sync::mpsc::SendError<u8>> = sender.send(1); // expect: clippy::let_underscore_must_use
}

/// Ignores a parse error.
pub fn ignore(raw: &str) {
    raw.parse::<u16>().ok(); // expect: clippy::unused_result_ok
}

/// Prints to stdout.
pub fn report(total: u8) {
    println!("total: {total}"); // expect: clippy::print_stdout
}

/// Prints to stderr.
pub fn warn_user() {
    eprintln!("warning"); // expect: clippy::print_stderr
}

/// Writes to stdout and returns the error.
///
/// # Errors
///
/// Returns the write error, for example when stdout is closed.
pub fn report_handled(total: u8) -> std::io::Result<()> {
    writeln!(std::io::stdout().lock(), "total: {total}")
}

/// Exits outside `main`.
pub fn quit() {
    std::process::exit(2); // expect: clippy::exit
}

/// Creates an unbounded queue.
#[must_use]
pub fn queue() -> Receiver<u8> {
    let (_sender, receiver) = channel(); // expect: clippy::disallowed_methods
    receiver
}

/// Creates a bounded queue.
#[must_use]
pub fn bounded_queue() -> Receiver<u8> {
    let (_sender, receiver) = sync_channel(16);
    receiver
}

/// Changes the working directory of the whole process.
pub fn enter(dir: &std::path::Path) -> std::io::Result<()> {
    std::env::set_current_dir(dir) // expect: clippy::disallowed_methods
}

/// Runs a child command in `dir` without changing the working directory of
/// this process.
pub fn list(
    dir: &std::path::Path,
) -> std::io::Result<std::process::ExitStatus> {
    std::process::Command::new("ls").current_dir(dir).status()
}

/// Takes one more positional setting than the template allows.
#[must_use]
// expect-next: clippy::too_many_arguments
pub const fn settings(
    retries: u8,
    workers: u8,
    backlog: u8,
    port_offset: u8,
    timeout_secs: u8,
) -> u16 {
    retries as u16
        + workers as u16
        + backlog as u16
        + port_offset as u16
        + timeout_secs as u16
}

/// Takes the settings as one value.
#[must_use]
pub const fn settings_grouped(values: [u8; 5]) -> usize {
    values.len()
}

/// Is longer than the template allows.
#[must_use]
// expect-next: clippy::too_many_lines
pub fn long_list() -> Vec<&'static str> {
    vec![
        "fixture element 01",
        "fixture element 02",
        "fixture element 03",
        "fixture element 04",
        "fixture element 05",
        "fixture element 06",
        "fixture element 07",
        "fixture element 08",
        "fixture element 09",
        "fixture element 10",
        "fixture element 11",
        "fixture element 12",
        "fixture element 13",
        "fixture element 14",
        "fixture element 15",
        "fixture element 16",
        "fixture element 17",
        "fixture element 18",
        "fixture element 19",
        "fixture element 20",
        "fixture element 21",
        "fixture element 22",
        "fixture element 23",
        "fixture element 24",
        "fixture element 25",
        "fixture element 26",
        "fixture element 27",
        "fixture element 28",
        "fixture element 29",
        "fixture element 30",
        "fixture element 31",
        "fixture element 32",
        "fixture element 33",
        "fixture element 34",
        "fixture element 35",
        "fixture element 36",
        "fixture element 37",
        "fixture element 38",
        "fixture element 39",
        "fixture element 40",
        "fixture element 41",
        "fixture element 42",
        "fixture element 43",
        "fixture element 44",
        "fixture element 45",
        "fixture element 46",
        "fixture element 47",
        "fixture element 48",
        "fixture element 49",
        "fixture element 50",
        "fixture element 51",
        "fixture element 52",
    ]
}

/// Nests one block deeper than the template allows.
#[must_use]
pub fn deep(rows: &[Vec<Option<u8>>]) -> u32 {
    let mut total = 0;
    for row in rows {
        for cell in row {
            match cell {
                Some(value) => {
                    // expect-next: clippy::excessive_nesting
                    if *value > 1 {
                        total += u32::from(*value);
                    }
                }
                None => total += 2,
            }
        }
    }
    total
}

/// Clones a reference-counted pointer like a value.
#[must_use]
pub fn share(value: &Arc<u8>) -> Arc<u8> {
    value.clone() // expect: clippy::clone_on_ref_ptr
}

/// Clones a reference-counted pointer explicitly.
#[must_use]
pub fn share_explicit(value: &Arc<u8>) -> Arc<u8> {
    Arc::clone(value)
}

/// Narrows without a reason for the exception.
#[allow(clippy::cast_possible_truncation)] // expect: clippy::allow_attributes_without_reason
#[must_use]
pub const fn narrow(value: u32) -> u8 {
    value as u8
}

/// Narrows with an explained exception.
#[expect(
    clippy::cast_possible_truncation,
    reason = "value is a byte index below 256"
)]
#[must_use]
pub const fn narrow_justified(value: u32) -> u8 {
    value as u8
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn digits_parse_into_a_port() {
        let port: u16 = "80".parse().unwrap();

        assert_eq!(port, 80);
    }

    #[test]
    fn letters_are_rejected() {
        assert!(parse("x").is_err()); // expect: clippy::assertions_on_result_states
    }

    #[test]
    fn test_prefix_is_redundant() {} // expect: clippy::redundant_test_prefix
}
