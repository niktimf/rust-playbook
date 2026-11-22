use std::collections::BTreeSet;
use std::num::{NonZeroU16, NonZeroU64, NonZeroUsize, ParseIntError};
use std::path::{Path, PathBuf};
use std::str::FromStr;

use rust_decimal::Decimal;
use secrecy::{ExposeSecret, SecretString};
use thiserror::Error;

/// Stable domain identifier parsed once at the application boundary.
#[derive(Clone, Copy, Debug, Eq, Hash, Ord, PartialEq, PartialOrd)]
pub struct UserId(NonZeroU64);

impl UserId {
    #[must_use]
    pub const fn get(self) -> u64 {
        self.0.get()
    }
}

#[derive(Debug, Eq, Error, PartialEq)]
pub enum UserIdError {
    #[error("user id must be an integer")]
    NotAnInteger(#[source] ParseIntError),
    #[error("user id must be non-zero")]
    Zero,
}

impl TryFrom<u64> for UserId {
    type Error = UserIdError;

    fn try_from(value: u64) -> Result<Self, Self::Error> {
        NonZeroU64::new(value).map(Self).ok_or(UserIdError::Zero)
    }
}

impl FromStr for UserId {
    type Err = UserIdError;

    fn from_str(value: &str) -> Result<Self, Self::Err> {
        value
            .parse::<u64>()
            .map_err(UserIdError::NotAnInteger)?
            .try_into()
    }
}

#[derive(Clone, Debug, Eq, PartialEq)]
pub struct Username(String);

/// Keeps the text unchanged; text of whitespace only is refused.
impl TryFrom<String> for Username {
    type Error = UsernameError;

    fn try_from(value: String) -> Result<Self, Self::Error> {
        if value.trim().is_empty() {
            return Err(UsernameError::Blank);
        }

        Ok(Self(value))
    }
}

impl FromStr for Username {
    type Err = UsernameError;

    fn from_str(value: &str) -> Result<Self, Self::Err> {
        Self::try_from(value.to_owned())
    }
}

impl Username {
    #[must_use]
    pub fn as_str(&self) -> &str {
        &self.0
    }
}

#[derive(Clone, Copy, Debug, Eq, Error, PartialEq)]
pub enum UsernameError {
    #[error("username must contain a non-whitespace character")]
    Blank,
}

#[derive(Clone, Copy, Debug, Eq, PartialEq)]
pub struct WorkerCount(NonZeroUsize);

impl TryFrom<usize> for WorkerCount {
    type Error = ZeroWorkers;

    fn try_from(value: usize) -> Result<Self, Self::Error> {
        NonZeroUsize::new(value).map(Self).ok_or(ZeroWorkers)
    }
}

#[derive(Clone, Copy, Debug, Eq, Error, PartialEq)]
#[error("at least one worker is required")]
pub struct ZeroWorkers;

#[derive(Clone, Copy, Debug, Eq, PartialEq)]
pub enum ListenPort {
    Auto,
    Fixed(NonZeroU16),
}

#[derive(Clone, Copy, Debug, Eq, PartialEq)]
pub struct Percentage(u8);

/// A percentage in the inclusive range `0..=100`.
impl TryFrom<u8> for Percentage {
    type Error = PercentageError;

    fn try_from(value: u8) -> Result<Self, Self::Error> {
        (value <= Self::MAX)
            .then_some(Self(value))
            .ok_or(PercentageError::OutOfRange(value))
    }
}

impl Percentage {
    const MAX: u8 = 100;

    /// Adds two percentages while preserving the valid range.
    ///
    /// # Errors
    ///
    /// Returns an error when integer addition overflows or the result is above
    /// `100`.
    pub fn checked_add(self, other: Self) -> Result<Self, PercentageError> {
        self.0
            .checked_add(other.0)
            .ok_or(PercentageError::Overflow)
            .and_then(Self::try_from)
    }
}

#[derive(Clone, Copy, Debug, Eq, Error, PartialEq)]
pub enum PercentageError {
    #[error("percentage {0} is above {max}", max = Percentage::MAX)]
    OutOfRange(u8),
    #[error("percentage addition overflowed")]
    Overflow,
}

#[derive(Clone, Debug, Eq, PartialEq)]
pub struct ConfigPath(PathBuf);

impl ConfigPath {
    #[must_use]
    pub fn as_path(&self) -> &Path {
        &self.0
    }
}

impl From<PathBuf> for ConfigPath {
    fn from(value: PathBuf) -> Self {
        Self(value)
    }
}

#[derive(Clone, Debug, Eq, PartialEq)]
pub struct UniqueTags(BTreeSet<String>);

/// An ordered collection without duplicates; the error names the first
/// repeated tag.
impl TryFrom<Vec<String>> for UniqueTags {
    type Error = DuplicateTag;

    fn try_from(tags: Vec<String>) -> Result<Self, Self::Error> {
        tags.into_iter()
            .try_fold(BTreeSet::new(), |mut unique, tag| {
                if unique.contains(&tag) {
                    return Err(DuplicateTag(tag));
                }
                unique.insert(tag);
                Ok(unique)
            })
            .map(Self)
    }
}

impl UniqueTags {
    pub fn iter(&self) -> impl Iterator<Item = &str> {
        self.into_iter()
    }
}

impl<'a> IntoIterator for &'a UniqueTags {
    type Item = &'a str;
    type IntoIter = std::iter::Map<
        std::collections::btree_set::Iter<'a, String>,
        fn(&'a String) -> &'a str,
    >;

    fn into_iter(self) -> Self::IntoIter {
        self.0.iter().map(String::as_str)
    }
}

#[derive(Clone, Debug, Eq, Error, PartialEq)]
#[error("duplicate tag: {0}")]
pub struct DuplicateTag(pub String);

/// Price of one unit: an exact decimal amount above zero.
#[derive(Clone, Copy, Debug, Eq, PartialEq)]
pub struct Price(Decimal);

impl Price {
    #[must_use]
    pub const fn get(self) -> Decimal {
        self.0
    }
}

impl TryFrom<Decimal> for Price {
    type Error = PriceError;

    fn try_from(amount: Decimal) -> Result<Self, Self::Error> {
        if amount > Decimal::ZERO {
            Ok(Self(amount))
        } else {
            Err(PriceError::NotPositive(amount))
        }
    }
}

#[derive(Clone, Copy, Debug, Eq, Error, PartialEq)]
pub enum PriceError {
    #[error("price {0} is not positive")]
    NotPositive(Decimal),
}

/// API token. `SecretString` prints `[REDACTED]` in `Debug`, has no
/// `Display`, and wipes the value from memory on drop, so the newtype only
/// derives `Debug` and adds the domain meaning.
#[derive(Debug)]
pub struct SecretToken(SecretString);

impl SecretToken {
    /// Returns the raw token for the single call that has to send it.
    #[must_use]
    pub fn expose(&self) -> &str {
        self.0.expose_secret()
    }
}

impl From<String> for SecretToken {
    fn from(value: String) -> Self {
        Self(SecretString::from(value))
    }
}
