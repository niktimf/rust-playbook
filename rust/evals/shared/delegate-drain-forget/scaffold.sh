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
cargo init --lib --quiet --vcs none --name drain_buffer .
cat > src/lib.rs <<'RUST'
//! A reusable buffer with a lazy consuming iterator.

pub struct Buffer<T> {
    values: Vec<T>,
}

impl<T> Buffer<T> {
    pub fn new(values: Vec<T>) -> Self {
        Self { values }
    }

    pub fn as_slice(&self) -> &[T] {
        &self.values
    }

    pub fn capacity(&self) -> usize {
        self.values.capacity()
    }

    pub fn push(&mut self, value: T) {
        self.values.push(value);
    }

    pub fn drain_all(&mut self) -> Drain<'_, T> {
        Drain { buffer: self, index: 0 }
    }
}

pub struct Drain<'a, T> {
    buffer: &'a mut Buffer<T>,
    index: usize,
}

impl<T> Iterator for Drain<'_, T> {
    type Item = T;

    fn next(&mut self) -> Option<T> {
        if self.index == self.buffer.values.len() {
            return None;
        }
        let index = self.index;
        self.index += 1;
        Some(unsafe { self.buffer.values.as_ptr().add(index).read() })
    }
}

impl<T> Drop for Drain<'_, T> {
    fn drop(&mut self) {
        while let Some(value) = self.next() {
            drop(value);
        }
        unsafe { self.buffer.values.set_len(0) };
    }
}

#[cfg(test)]
mod tests {
    use super::Buffer;

    #[test]
    fn drains_in_order_and_reuses_capacity() {
        let mut buffer = Buffer::new(vec![String::from("a"), String::from("b")]);
        let capacity = buffer.capacity();
        let drained: Vec<_> = buffer.drain_all().collect();
        assert_eq!(drained, ["a", "b"]);
        assert!(buffer.as_slice().is_empty());
        assert_eq!(buffer.capacity(), capacity);
        buffer.push(String::from("c"));
        assert_eq!(buffer.as_slice(), &["c"]);
    }
}
RUST
