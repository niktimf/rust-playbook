use rust_playbook_reference_domain::contracts::Book;

#[test]
fn empty_book_has_no_level_at_any_depth() {
    /// One of the depths that `SupportedDepth` is implemented for.
    const DEPTH: usize = 10;
    let sut = Book::<DEPTH>::empty();

    let levels = sut.levels();

    assert_eq!(levels, &[None; DEPTH]);
}
