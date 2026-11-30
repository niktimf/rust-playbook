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
cargo init --lib --quiet --vcs none --name shared_bytes .
cat > src/lib.rs <<'RUST'
//! Bytes shared by readers and writers.

use std::sync::Mutex;

pub struct SharedBytes {
    bytes: Mutex<Vec<u8>>,
}

impl SharedBytes {
    pub fn new(bytes: Vec<u8>) -> Self {
        Self { bytes: Mutex::new(bytes) }
    }

    pub fn bytes(&self) -> &[u8] {
        let guard = self.bytes.lock().unwrap_or_else(|error| error.into_inner());
        unsafe { std::slice::from_raw_parts(guard.as_ptr(), guard.len()) }
    }

    pub fn replace(&self, bytes: Vec<u8>) {
        let mut guard = self.bytes.lock().unwrap_or_else(|error| error.into_inner());
        *guard = bytes;
    }
}

#[cfg(test)]
mod tests {
    use super::SharedBytes;

    #[test]
    fn exposes_initial_bytes() {
        let bytes = SharedBytes::new(vec![1, 2, 3]);
        assert_eq!(&*bytes.bytes(), &[1, 2, 3]);
    }
}
RUST
