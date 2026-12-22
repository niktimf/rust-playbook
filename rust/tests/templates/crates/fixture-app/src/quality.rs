//! More mistakes the compiler accepts and the template lints reject.

use std::fs;
use std::io::{self, Read};
use std::path::Path;
use std::rc::Rc;
use std::sync::Mutex;

const LIMIT: f64 = 0.3;
const LOSSY: f32 = 16_777_217.0; // expect: clippy::lossy_float_literal

/// Compares a computed float with a constant.
#[must_use]
pub fn at_limit(value: f64) -> bool {
    value == LIMIT // expect: clippy::float_cmp_const
}

/// Returns a constant the type cannot hold.
#[must_use]
pub const fn lossy() -> f32 {
    LOSSY
}

/// Skips the destructor of a value.
pub const fn leak(value: String) {
    std::mem::forget(value); // expect: clippy::mem_forget
}

/// Shares a mutex through a single-threaded pointer.
#[must_use]
// expect-next: clippy::rc_mutex
pub fn shared() -> Rc<Mutex<String>> {
    Rc::new(Mutex::new(String::new()))
}

/// Fails when the parent directory is missing.
pub fn make(dir: &Path) -> io::Result<()> {
    fs::create_dir(dir) // expect: clippy::create_dir
}

/// Is false for a symlink or a device as well as for a directory.
pub fn is_regular(path: &Path) -> io::Result<bool> {
    Ok(fs::metadata(path)?.file_type().is_file()) // expect: clippy::filetype_is_file
}

/// Spells out `bool::then` for names longer than one letter.
#[must_use]
pub fn non_empty(name: &str) -> Option<String> {
    // expect-next: clippy::if_then_some_else_none
    if name.len() > 1 {
        Some(name.to_owned())
    } else {
        None
    }
}

/// Ends with `and_then` instead of `?`.
#[must_use]
pub fn first_digit(text: &str) -> Option<u32> {
    /// The digits of the text are decimal.
    const RADIX: u32 = 10;
    // expect-next: clippy::return_and_then
    text.chars()
        .next()
        .and_then(|character| character.to_digit(RADIX))
}

/// Returns an error through `?` on an `Err` value.
pub fn reject(value: u8) -> Result<u8, String> {
    if value == 0 {
        Err("zero".to_owned())?; // expect: clippy::try_err
    }
    Ok(value)
}

/// Joins strings with `+`.
#[must_use]
pub fn greet(name: &str) -> String {
    String::from("hello ") + name // expect: clippy::string_add
}

/// Reads a file by hand.
pub fn read_all(path: &Path) -> io::Result<Vec<u8>> {
    let mut file = fs::File::open(path)?;
    let mut bytes = Vec::new();
    file.read_to_end(&mut bytes)?; // expect: clippy::verbose_file_reads
    Ok(bytes)
}
