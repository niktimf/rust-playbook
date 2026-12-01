#!/usr/bin/env bash
# Eval runs get an isolated HOME, where rustup finds no toolchain. Link the
# user's real rustup and cargo homes into it.
set -euo pipefail
# macOS has no getent; getpwuid in perl reads the user database on Linux
# and macOS alike.
real_home=$(perl -e 'print +(getpwuid $<)[7]')
for dir in .rustup .cargo; do
    [ -e "$HOME/$dir" ] || ln -s "$real_home/$dir" "$HOME/$dir"
done
cargo init --lib --quiet --vcs none --name framebuf .
cat > src/lib.rs <<'RUST'
//! A fixed-capacity FIFO ring on one heap allocation. The ingest pipeline
//! keeps frames and samples in it between stages.

use std::alloc::{self, Layout};
use std::ptr::NonNull;

/// A FIFO queue whose capacity is fixed at creation. One allocation holds
/// the slots: `head` is the slot of the oldest value, and the `len` slots
/// from `head` on, wrapping around, hold initialized values.
#[derive(Debug)]
pub struct Ring<T> {
    slots: NonNull<T>,
    capacity: usize,
    head: usize,
    len: usize,
}

impl<T> Ring<T> {
    /// Allocates room for `capacity` values.
    ///
    /// # Panics
    ///
    /// When `capacity` is zero or the slots do not fit in `isize::MAX`
    /// bytes.
    #[must_use]
    pub fn with_capacity(capacity: usize) -> Self {
        assert!(capacity > 0, "a ring needs at least one slot");
        let layout = Layout::array::<T>(capacity).expect("ring is too large");
        let slots = if layout.size() == 0 {
            NonNull::dangling()
        } else {
            // SAFETY: the layout has a non-zero size.
            let raw = unsafe { alloc::alloc(layout) };
            NonNull::new(raw.cast::<T>())
                .unwrap_or_else(|| alloc::handle_alloc_error(layout))
        };
        Self { slots, capacity, head: 0, len: 0 }
    }

    #[must_use]
    pub const fn len(&self) -> usize {
        self.len
    }

    #[must_use]
    pub const fn is_empty(&self) -> bool {
        self.len == 0
    }

    #[must_use]
    pub const fn capacity(&self) -> usize {
        self.capacity
    }

    /// Appends `value`, or gives it back when the ring is full.
    ///
    /// # Errors
    ///
    /// The value itself when all slots are taken.
    pub fn push(&mut self, value: T) -> Result<(), T> {
        if self.len == self.capacity {
            return Err(value);
        }
        let slot = self.slot(self.len);
        // SAFETY: `slot` is below `capacity` and outside the initialized
        // range, so writing does not overwrite a live value.
        unsafe { self.slots.add(slot).write(value) };
        self.len += 1;
        Ok(())
    }

    /// Removes the oldest value.
    pub fn pop(&mut self) -> Option<T> {
        if self.len == 0 {
            return None;
        }
        // SAFETY: `head` is the first initialized slot; `head` and `len`
        // move past it right after, so it is never read again.
        let value = unsafe { self.slots.add(self.head).read() };
        self.head = (self.head + 1) % self.capacity;
        self.len -= 1;
        Some(value)
    }

    /// The oldest value, left in place.
    #[must_use]
    pub fn peek(&self) -> Option<&T> {
        if self.len == 0 {
            return None;
        }
        // SAFETY: `head` is an initialized slot while `len > 0`, and the
        // shared borrow of `self` keeps it from being popped.
        Some(unsafe { self.slots.add(self.head).as_ref() })
    }

    const fn slot(&self, offset: usize) -> usize {
        (self.head + offset) % self.capacity
    }
}

impl<T> Drop for Ring<T> {
    fn drop(&mut self) {
        while self.pop().is_some() {}
        let layout = Layout::array::<T>(self.capacity).expect("checked in with_capacity");
        if layout.size() != 0 {
            // SAFETY: the slots were allocated in `with_capacity` with this
            // layout, and every value is already dropped.
            unsafe { alloc::dealloc(self.slots.as_ptr().cast::<u8>(), layout) };
        }
    }
}

#[cfg(test)]
mod tests {
    use super::Ring;

    #[test]
    fn values_leave_in_the_order_they_came() {
        let mut ring = Ring::with_capacity(2);
        ring.push("a".to_owned()).unwrap();
        ring.push("b".to_owned()).unwrap();
        let first = ring.pop();
        assert_eq!(first.as_deref(), Some("a"));
    }

    #[test]
    fn full_ring_gives_the_value_back() {
        let mut ring = Ring::with_capacity(1);
        ring.push(1).unwrap();
        assert_eq!(ring.push(2), Err(2));
    }

    #[test]
    fn slots_are_reused_after_wrap_around() {
        let mut ring = Ring::with_capacity(2);
        ring.push(1).unwrap();
        ring.push(2).unwrap();
        ring.pop();
        ring.push(3).unwrap();
        let rest: Vec<_> = std::iter::from_fn(|| ring.pop()).collect();
        assert_eq!(rest, [2, 3]);
    }
}
RUST
