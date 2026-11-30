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

mkdir -p src

cat > Cargo.toml <<'TOML'
[package]
name = "render-intake"
version = "0.1.0"
edition = "2024"
publish = false

[dependencies]
parking_lot = "0.12"
thiserror = "2"

[dev-dependencies]
tempfile = "3"
TOML

cat > src/job.rs <<'RUST'
/// Identifier of a render job, unique per API request.
#[derive(Debug, Clone, Copy, PartialEq, Eq, Hash)]
pub struct JobId(pub u64);

/// A document to render. Documents reach 64 MiB.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct Job {
    pub id: JobId,
    pub document: Vec<u8>,
}
RUST

cat > src/dispatcher.rs <<'RUST'
//! The queue between the API and the render workers.

use std::collections::VecDeque;

use parking_lot::Mutex;

use crate::job::Job;

/// Jobs waiting for a render worker; workers poll it with `take`. It holds
/// at most `capacity` jobs, so a burst of requests cannot fill the memory of
/// the service.
#[derive(Debug)]
pub struct Dispatcher {
    capacity: usize,
    queue: Mutex<VecDeque<Job>>,
}

impl Dispatcher {
    #[must_use]
    pub fn new(capacity: usize) -> Self {
        let queue = Mutex::new(VecDeque::with_capacity(capacity));
        Self { capacity, queue }
    }

    /// The oldest waiting job, if any.
    pub fn take(&self) -> Option<Job> {
        self.queue.lock().pop_front()
    }
}
RUST

cat > src/spool.rs <<'RUST'
//! Jobs that the queue could not take wait on disk; a nightly batch renders
//! them.

use std::fs;
use std::io;
use std::path::PathBuf;

use crate::job::Job;

#[derive(Debug)]
pub struct Spool {
    dir: PathBuf,
}

impl Spool {
    #[must_use]
    pub const fn new(dir: PathBuf) -> Self {
        Self { dir }
    }

    /// Writes the document of the job to `<dir>/<id>.job`.
    ///
    /// # Errors
    ///
    /// When the file cannot be written.
    pub fn store(&self, job: &Job) -> io::Result<()> {
        let path = self.dir.join(format!("{}.job", job.id.0));
        fs::write(path, &job.document)
    }
}
RUST

cat > src/lib.rs <<'RUST'
//! Intake of render jobs: a new job goes to the worker queue, or to the
//! spool when the queue is full.

pub mod dispatcher;
pub mod job;
pub mod spool;

/// Where `accept` put a job.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum Accepted {
    Queued,
    Spooled,
}
RUST
