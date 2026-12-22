use rust_playbook_reference_domain::sku::Sku;
use rust_playbook_reference_domain::stock::{
    CheckError, Order, OrderLine, Stock, Summary,
};

/// Stock with the given level of each SKU. A test names every level its
/// result depends on.
fn stock_with<const N: usize>(levels: [(&str, u64); N]) -> Stock {
    let levels = levels
        .into_iter()
        .map(|(sku, available)| (Sku::from(sku), available))
        .collect();
    Stock::new(levels)
}

#[test]
fn order_above_the_stock_lists_the_short_skus() {
    let stock = stock_with([("apple", 5), ("pear", 1)]);
    let sut: Order = [
        OrderLine::new(Sku::from("apple"), 2),
        OrderLine::new(Sku::from("pear"), 3),
    ]
    .into_iter()
    .collect();

    let summary = sut.check(&stock);

    let total = 5;
    let short = vec![Sku::from("pear")];
    assert_eq!(summary, Ok(Summary { total, short }));
}

#[test]
fn order_with_an_sku_missing_from_the_stock_is_rejected() {
    let stock = stock_with([("apple", 5)]);
    let missing = "plum";
    let sut: Order =
        std::iter::once(OrderLine::new(Sku::from(missing), 1)).collect();

    let summary = sut.check(&stock);

    assert_eq!(summary, Err(CheckError::UnknownSku(Sku::from(missing))));
}

#[test]
fn order_whose_total_does_not_fit_in_u64_is_rejected() {
    let stock = stock_with([("apple", u64::MAX), ("pear", 1)]);
    let sut: Order = [
        OrderLine::new(Sku::from("apple"), u64::MAX),
        OrderLine::new(Sku::from("pear"), 1),
    ]
    .into_iter()
    .collect();

    let summary = sut.check(&stock);

    assert_eq!(summary, Err(CheckError::TotalOverflow));
}
