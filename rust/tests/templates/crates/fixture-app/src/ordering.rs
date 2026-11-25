//! A helper function between a type and its `impl` breaks the item order.

/// Settings read from the environment.
#[derive(Debug)]
pub struct Settings {
    pub token: Option<String>,
}

fn non_empty(value: Option<String>) -> Option<String> {
    value.filter(|text| !text.trim().is_empty())
}

// expect-next: clippy::arbitrary_source_item_ordering
impl Settings {
    /// Keeps a token only when it has text.
    #[must_use]
    pub fn new(token: Option<String>) -> Self {
        Self {
            token: non_empty(token),
        }
    }
}

// expect-next: clippy::multiple_inherent_impl
impl Settings {
    /// Lives in a second inherent `impl` of the same type.
    #[must_use]
    pub const fn has_token(&self) -> bool {
        self.token.is_some()
    }
}
