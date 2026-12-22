//! Rules that match entry names by suffix. Safe code: the C ABI hands it
//! references only.

use std::ffi::CStr;

use crate::buffers::InOut;
use crate::status::EngineError;

/// The rules of an engine.
#[derive(Clone, Debug, Default)]
pub(crate) struct Rules {
    suffixes: Vec<Vec<u8>>,
}

impl Rules {
    /// Adds a rule: a name matches when it ends with `rule`.
    pub(crate) fn add(&mut self, rule: &CStr) -> Result<(), EngineError> {
        let rule = rule.to_str().map_err(EngineError::RuleNotUtf8)?;
        if rule.is_empty() {
            return Err(EngineError::EmptyRule);
        }
        self.suffixes.push(rule.as_bytes().to_vec());
        Ok(())
    }

    pub(crate) fn clear(&mut self) {
        self.suffixes.clear();
    }

    fn matches(&self, name: &[u8]) -> bool {
        self.suffixes.iter().any(|suffix| name.ends_with(suffix))
    }
}

/// What `engine_scan` collects from the callbacks of the host.
#[derive(Debug)]
pub(crate) struct Visit<'r> {
    rules: &'r Rules,
    matched: usize,
    failure: Option<EngineError>,
}

impl<'r> Visit<'r> {
    pub(crate) const fn new(rules: &'r Rules) -> Self {
        let matched = 0;
        let failure = None;
        Self {
            rules,
            matched,
            failure,
        }
    }

    pub(crate) fn record(&mut self, name: &CStr) {
        if self.rules.matches(name.to_bytes()) {
            match self.matched.checked_add(1) {
                Some(matched) => self.matched = matched,
                None => self.fail(EngineError::TooManyMatches),
            }
        }
    }

    /// Keeps the first failure of a callback: a callback returns nothing,
    /// so `engine_scan` reports it after the host returns.
    pub(crate) const fn fail(&mut self, error: EngineError) {
        if self.failure.is_none() {
            self.failure = Some(error);
        }
    }

    /// The number of matched names, unless a callback failed.
    pub(crate) fn finish(self) -> Result<usize, EngineError> {
        self.failure.map_or(Ok(self.matched), Err)
    }
}

/// Lowercases the ASCII letters of a name into the output buffer, or in
/// place; returns the length of the result.
pub(crate) fn fold_case(buffers: InOut<'_>) -> Result<usize, EngineError> {
    match buffers {
        InOut::InPlace(name) => {
            name.make_ascii_lowercase();
            let written = name.len();
            Ok(written)
        }
        InOut::Separate { input, output } => {
            let length = input.len();
            let output =
                output.get_mut(..length).ok_or(EngineError::TooSmall)?;
            for (slot, byte) in output.iter_mut().zip(input) {
                slot.write(byte.to_ascii_lowercase());
            }
            Ok(length)
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    fn rules(suffixes: &[&CStr]) -> Rules {
        suffixes
            .iter()
            .try_fold(Rules::default(), |mut rules, suffix| {
                rules.add(suffix).map(|()| rules)
            })
            .unwrap()
    }

    #[test]
    fn match_count_overflow_fails_the_scan_with_its_own_error() {
        let rules = rules(&[c".exe"]);
        let mut sut = Visit::new(&rules);
        sut.matched = usize::MAX;

        sut.record(c"/opt/a.exe");

        assert!(matches!(sut.finish(), Err(EngineError::TooManyMatches)));
    }

    #[test]
    fn names_that_end_with_a_rule_are_counted() {
        let rules = rules(&[c".exe", c"/sh"]);
        let mut visit = Visit::new(&rules);

        for name in [c"a.exe", c"/bin/sh", c"/bin/bash", c"exe"] {
            visit.record(name);
        }

        assert_eq!(visit.finish().unwrap(), 2);
    }

    #[test]
    fn first_failure_of_a_callback_is_kept() {
        const NAME: &str = "entry name";
        let rules = Rules::default();
        let mut visit = Visit::new(&rules);

        visit.fail(EngineError::Null(NAME));
        visit.fail(EngineError::CallbackPanicked);

        assert!(matches!(visit.finish(), Err(EngineError::Null(NAME))));
    }

    #[test]
    fn empty_rule_is_refused() {
        let result = Rules::default().add(c"");

        assert!(matches!(result, Err(EngineError::EmptyRule)));
    }

    #[test]
    fn rule_that_is_not_utf8_is_refused() {
        let result = Rules::default().add(c"\xff");

        assert!(matches!(result, Err(EngineError::RuleNotUtf8(_))));
    }
}
