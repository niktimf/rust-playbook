//! A private module: its items are visible to the crate at most.

/// Visible to the crate, and says so.
#[must_use]
pub(crate) const fn shared() -> u8 {
    1
}

/// Says `pub`, but no other crate reaches it through the private module.
#[must_use]
// expect-next: unreachable_pub
pub const fn exported() -> u8 {
    2
}
