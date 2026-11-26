//! Mistakes the compiler accepts and the template lints reject.

use std::collections::HashMap;
use std::sync::Mutex;

/// The state of a job.
#[derive(Debug, Clone, Copy)]
pub enum Job {
    Queued,
    Running,
    Done,
}

/// A trait whose method shares a name with an inherent one.
pub trait Named {
    fn name(&self) -> String;
}

/// A type with an inherent and a trait method of one name.
#[derive(Debug)]
pub struct Worker {
    id: u8,
}

impl Worker {
    /// The inherent name.
    #[must_use]
    // expect-next: clippy::same_name_method
    pub fn name(&self) -> String {
        format!("worker-{}", self.id)
    }
}

impl Named for Worker {
    fn name(&self) -> String {
        format!("named-{}", self.id)
    }
}

/// Sends every new state into the catch-all arm.
#[must_use]
pub const fn label(job: Job) -> &'static str {
    match job {
        Job::Running => "running",
        _ => "idle", // expect: clippy::wildcard_enum_match_arm
    }
}

/// Reuses a name for an unrelated value.
#[must_use]
pub const fn shadowed() -> usize {
    let count = 3_usize;
    let doubled = count * 2;
    let count = "three".len(); // expect: clippy::shadow_unrelated
    doubled + count
}

/// Sums in an order that differs between runs.
pub fn sum_values() -> u32 {
    let map = HashMap::from([("a", 1), ("b", 2)]);
    let mut total = 0;
    // expect-next: clippy::iter_over_hash_type
    for value in map.values() {
        total += value;
    }
    total
}

/// Never returns although it promises a value.
pub fn serve() -> u8 {
    // expect-next: clippy::infinite_loop
    loop {
        std::thread::yield_now();
    }
}

/// Guards plain values with mutexes.
#[must_use]
pub fn guarded() -> (Mutex<bool>, Mutex<u64>) {
    let busy = Mutex::new(std::thread::panicking()); // expect: clippy::mutex_atomic
    let pid = Mutex::new(u64::from(std::process::id())); // expect: clippy::mutex_integer
    (busy, pid)
}

/// Drops a value without naming its type.
pub fn discard() {
    let _ = sum_values(); // expect: clippy::let_underscore_untyped
}

/// Takes a small `Copy` value by reference in a public function.
#[must_use]
// expect-next: clippy::trivially_copy_pass_by_ref
pub const fn copied(value: &u32) -> u32 {
    *value
}

/// Returns an unnamed tuple three levels deep (162 points).
#[must_use]
// expect-next: clippy::type_complexity
pub const fn endpoint() -> Option<(&'static str, u64, Option<&'static str>)> {
    None
}

/// Uses four one-letter names in one scope.
#[must_use]
// expect-next: clippy::many_single_char_names
pub const fn area(w: u32, h: u32) -> u32 {
    let (x, y) = (w + 1, h + 1);
    x * y
}
