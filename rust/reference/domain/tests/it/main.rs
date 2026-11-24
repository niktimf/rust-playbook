//! Integration tests of the domain crate. They form one test binary: Cargo
//! builds every file directly under `tests/` as a separate binary and links
//! the crate with all its dependencies into each, so new tests go here as a
//! module instead of a new file under `tests/`.

mod account;
mod credits;
mod errors;
mod orders;
mod proofs;
mod stock;
mod tags;
mod transaction;
mod username;
