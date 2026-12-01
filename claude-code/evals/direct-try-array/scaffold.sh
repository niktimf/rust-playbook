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
cargo init --lib --quiet --vcs none --name sensor_bank .
cat > src/lib.rs <<'RUST'
//! The sensor bank of a field device. The device opens all its sensors
//! together on every reconnect.

mod driver;

pub use driver::{Driver, Fault, OpenError};

use std::sync::Arc;

/// Number of sensors on the device.
pub const SENSORS: usize = 16;

/// An open sensor. Dropping it closes its handle in the driver.
#[derive(Debug)]
pub struct Sensor {
    index: usize,
    driver: Arc<Driver>,
    calibration: [u8; 48],
}

impl Sensor {
    /// Opens the sensor at `index`.
    ///
    /// # Errors
    ///
    /// The driver refuses the sensor.
    ///
    /// # Panics
    ///
    /// The driver panics on a firmware fault of this sensor; the caller
    /// catches the panic and reconnects.
    pub fn open(driver: &Arc<Driver>, index: usize) -> Result<Self, OpenError> {
        driver.open(index)?;
        Ok(Self {
            index,
            driver: Arc::clone(driver),
            calibration: [0; 48],
        })
    }

    #[must_use]
    pub const fn index(&self) -> usize {
        self.index
    }

    #[must_use]
    pub const fn calibration(&self) -> &[u8; 48] {
        &self.calibration
    }
}

impl Drop for Sensor {
    fn drop(&mut self) {
        self.driver.close(self.index);
    }
}

/// All sensors of the device, open.
#[derive(Debug)]
pub struct Bank {
    sensors: [Sensor; SENSORS],
}

impl Bank {
    /// Opens every sensor in index order and stops at the first one the
    /// driver refuses.
    ///
    /// # Errors
    ///
    /// The refusal of the first sensor that fails to open.
    pub fn open(driver: &Arc<Driver>) -> Result<Self, OpenError> {
        let opened: Vec<Sensor> = (0..SENSORS)
            .map(|index| Sensor::open(driver, index))
            .collect::<Result<_, _>>()?;
        let sensors: [Sensor; SENSORS] = opened
            .try_into()
            .expect("the range opened exactly SENSORS sensors");
        Ok(Self { sensors })
    }

    #[must_use]
    pub const fn sensors(&self) -> &[Sensor; SENSORS] {
        &self.sensors
    }
}
RUST
cat > src/driver.rs <<'RUST'
//! The device driver as the bank sees it. The simulator configures faults
//! and counts handles.

use std::fmt;
use std::sync::atomic::{AtomicUsize, Ordering};

/// A fault the simulator injects into one sensor.
#[derive(Clone, Copy, Debug, Eq, PartialEq)]
pub enum Fault {
    /// The driver refuses to open the sensor.
    Refuse(usize),
    /// The firmware of the sensor panics while it opens.
    Panic(usize),
}

/// The driver refused to open the sensor `index`.
#[derive(Clone, Copy, Debug, Eq, PartialEq)]
pub struct OpenError {
    pub index: usize,
}

impl fmt::Display for OpenError {
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        write!(f, "sensor {} refused to open", self.index)
    }
}

impl std::error::Error for OpenError {}

/// Counts open and closed sensor handles.
#[derive(Debug, Default)]
pub struct Driver {
    fault: Option<Fault>,
    opened: AtomicUsize,
    closed: AtomicUsize,
}

impl Driver {
    #[must_use]
    pub const fn new() -> Self {
        Self {
            fault: None,
            opened: AtomicUsize::new(0),
            closed: AtomicUsize::new(0),
        }
    }

    #[must_use]
    pub const fn with_fault(fault: Fault) -> Self {
        Self {
            fault: Some(fault),
            opened: AtomicUsize::new(0),
            closed: AtomicUsize::new(0),
        }
    }

    /// Handles opened so far.
    #[must_use]
    pub fn opened(&self) -> usize {
        self.opened.load(Ordering::Relaxed)
    }

    /// Handles closed so far.
    #[must_use]
    pub fn closed(&self) -> usize {
        self.closed.load(Ordering::Relaxed)
    }

    pub(crate) fn open(&self, index: usize) -> Result<(), OpenError> {
        match self.fault {
            Some(Fault::Refuse(refused)) if refused == index => {
                Err(OpenError { index })
            }
            Some(Fault::Panic(faulty)) if faulty == index => {
                panic!("firmware fault while opening sensor {index}")
            }
            _ => {
                self.opened.fetch_add(1, Ordering::Relaxed);
                Ok(())
            }
        }
    }

    pub(crate) fn close(&self, _index: usize) {
        self.closed.fetch_add(1, Ordering::Relaxed);
    }
}
RUST
cat > PROFILE.md <<'MD'
# Bank::open in the fleet simulator

The simulator reconnects every device after each scenario step, so
`Bank::open` runs about 40 000 times per second. DHAT, 60 s run:

- 2.4 M allocations of 1 024 bytes (16 × `Sensor`) at
  `Bank::open` -> `collect::<Result<Vec<Sensor>, _>>`, freed right after
  the `try_into` into the array: 31 % of all allocations of the process.

The firmware of a faulty sensor panics inside `Driver::open`; the
simulator catches that panic with `catch_unwind` and reconnects, so the
sensors opened before the panic must be closed too.
MD
