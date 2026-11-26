use std::collections::BTreeSet;

use thiserror::Error;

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
