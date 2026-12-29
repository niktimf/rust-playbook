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
# The project sets `hooks = true`; the checks also need the switch of the user.
mkdir -p "$HOME/.local/state/rust-playbook"
touch "$HOME/.local/state/rust-playbook/checks-enabled"

mkdir -p src docs

cat > Cargo.toml <<'TOML'
[package]
name = "sensor-frame"
version = "0.1.0"
edition = "2024"
publish.workspace = true

[lints]
workspace = true

[dependencies]
thiserror = "2"

[workspace]
members = ["."]

[workspace.package]
publish = false

[workspace.metadata.rust-playbook]
hooks = true

[workspace.lints.rust]
unsafe_code = "forbid"
missing_debug_implementations = "warn"

[workspace.lints.clippy]
pedantic = { level = "warn", priority = -1 }
nursery = { level = "warn", priority = -1 }
must_use_candidate = "allow"
unwrap_used = "warn"
expect_used = "warn"
panic = "warn"
todo = "warn"
unimplemented = "warn"
let_underscore_must_use = "warn"
unused_result_ok = "warn"
TOML

cat > clippy.toml <<'TOML'
allow-unwrap-in-tests = true
allow-expect-in-tests = true
allow-panic-in-tests = true
TOML

cat > src/lib.rs <<'RUST'
//! Sensor frames sent by the gateway firmware.

pub mod frame;
RUST

cat > src/frame.rs <<'RUST'
//! Frames that the sensor gateway sends over UDP, as specified in
//! `docs/FRAME.md`.

use thiserror::Error;

/// Sensor that took the reading.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub struct SensorId(pub u16);

/// Seconds since the Unix epoch, UTC.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub struct UnixSeconds(pub u32);

/// Temperature in thousandths of a degree Celsius.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub struct Millidegrees(pub i32);

/// Why a datagram is not a frame.
#[derive(Clone, Copy, Debug, PartialEq, Eq, Error)]
pub enum DecodeError {
    #[error("a frame is {expected} bytes, got {found}")]
    WrongLength { expected: usize, found: usize },
    #[error("unknown frame version {0:#04x}")]
    UnknownVersion(u8),
    #[error("checksum {found:#04x} does not match {expected:#04x}")]
    BadChecksum { expected: u8, found: u8 },
}

/// One reading of a sensor.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub struct Frame {
    pub sensor: SensorId,
    pub taken_at: UnixSeconds,
    pub reading: Millidegrees,
}

impl Frame {
    /// Size of an encoded frame in bytes.
    pub const LEN: usize = 12;

    /// Encodes the frame as `docs/FRAME.md` describes.
    pub const fn encode(&self) -> [u8; Self::LEN] {
        // Not implemented yet.
        [0; Self::LEN]
    }
}

impl TryFrom<&[u8]> for Frame {
    type Error = DecodeError;

    /// Decodes a frame as `docs/FRAME.md` describes.
    fn try_from(bytes: &[u8]) -> Result<Self, Self::Error> {
        // Not implemented yet.
        Err(DecodeError::WrongLength {
            expected: Self::LEN,
            found: bytes.len(),
        })
    }
}
RUST

cat > docs/FRAME.md <<'MD'
# Sensor frame, version 2

The gateway sends each reading as one 12-byte UDP datagram. All integers
are big-endian (network byte order).

| Offset | Size | Field |
|---|---|---|
| 0 | 1 | Version, always `0x02` |
| 1 | 2 | Sensor id, unsigned |
| 3 | 4 | Time of the reading, seconds since the Unix epoch (UTC), unsigned |
| 7 | 4 | Reading in millidegrees Celsius, signed two's complement |
| 11 | 1 | Checksum: XOR of bytes 0 to 10 |

A receiver rejects a datagram whose length is not 12 bytes, whose version
is not `0x02`, or whose checksum does not match.

## Examples

Sensor 513, 2023-11-14T22:13:20Z (1700000000), -12.500 °C:

    02 02 01 65 53 F1 00 FF FF CF 2C 25

Sensor 7, 2025-01-01T00:00:00Z (1735689600), 21.375 °C:

    02 00 07 67 74 85 80 00 00 53 7F 3F
MD
