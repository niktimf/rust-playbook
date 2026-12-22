#![allow(
    clippy::expect_used,
    reason = "a fixture that fails to build means the test setup is wrong"
)]

use rust_playbook_reference_domain::value_types::{DuplicateTag, UniqueTags};

fn tags(values: &[&str]) -> Vec<String> {
    values.iter().map(|&tag| tag.to_owned()).collect()
}

#[test]
fn first_repeated_tag_is_reported() {
    let first = "b";
    let second = "a";
    let sut = tags(&[first, second, first, second]);

    let result = UniqueTags::try_from(sut);

    let repeated = first.to_owned();
    assert_eq!(result, Err(DuplicateTag(repeated)));
}

#[test]
fn tags_are_visited_in_sorted_order() {
    let tags = tags(&["b", "a"]);
    let sut = UniqueTags::try_from(tags).expect("fixture tags are unique");

    let visited: Vec<&str> = IntoIterator::into_iter(&sut).collect();

    assert_eq!(visited, ["a", "b"]);
}
