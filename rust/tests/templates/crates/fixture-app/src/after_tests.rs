//! An item declared after the test module.

#[cfg(test)]
// expect-next: clippy::items_after_test_module
mod tests {
    #[test]
    fn sees_the_constant() {
        assert_eq!(super::AFTER_TESTS, 1);
    }
}

/// Declared below the tests, where a reader does not look for it.
pub const AFTER_TESTS: u8 = 1;
