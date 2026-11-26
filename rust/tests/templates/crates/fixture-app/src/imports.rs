//! Imports, paths and casts that say more than the code needs.

use std::collections::BTreeMap;
use std::fmt;
use std::vec::Vec; // expect: redundant_imports

/// A wrapper with a hand-written `Display`.
#[derive(Debug)]
pub struct Label(pub String);

impl fmt::Display for Label {
    // expect-next: elided_lifetimes_in_paths
    fn fmt(&self, f: &mut fmt::Formatter) -> fmt::Result {
        f.write_str(&self.0)
    }
}

/// Spells out the path of an imported type.
#[must_use]
pub const fn empty_index() -> BTreeMap<String, Vec<u8>> {
    std::collections::BTreeMap::new() // expect: unused_qualifications
}

/// Casts to the type a coercion would give.
pub const fn shared(value: &mut u32) -> &u32 {
    *value += 1;
    value as &u32 // expect: trivial_casts
}

/// Logs through `log` instead of `tracing`.
pub fn announce() {
    log::info!("started"); // expect: clippy::disallowed_macros
}
