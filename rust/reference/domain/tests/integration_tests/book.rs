use rust_playbook_reference_domain::contracts::Book;

#[test]
fn empty_book_has_no_level_at_any_depth() {
    let sut = Book::<10>::empty();

    let levels = sut.levels();

    assert_eq!(levels, &[None; 10]);
}
