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
    let sut = tags(&["b", "a", "b", "a"]);

    let result = UniqueTags::try_from(sut);

    assert_eq!(result, Err(DuplicateTag("b".to_owned())));
}

#[test]
fn tags_are_visited_in_sorted_order() {
    let sut = UniqueTags::try_from(tags(&["b", "a"]))
        .expect("fixture tags are unique");

    let visited: Vec<&str> = IntoIterator::into_iter(&sut).collect();

    assert_eq!(visited, ["a", "b"]);
}
