use rust_playbook_reference_domain::stock::{
    Order, OrderLine, Sku, Stock, Summary, UnknownSku,
};

/// Stock with the given level of each SKU. A test names every level its
/// result depends on.
fn stock_with<const N: usize>(levels: [(&str, u64); N]) -> Stock {
    Stock::new(
        levels
            .into_iter()
            .map(|(sku, available)| (Sku::from(sku), available))
            .collect(),
    )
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

    assert_eq!(
        summary,
        Ok(Summary {
            total: 5,
            short: vec![Sku::from("pear")]
        })
    );
}

#[test]
fn order_with_an_sku_missing_from_the_stock_is_rejected() {
    let stock = stock_with([("apple", 5)]);
    let sut: Order =
        std::iter::once(OrderLine::new(Sku::from("plum"), 1)).collect();

    let summary = sut.check(&stock);

    assert_eq!(summary, Err(UnknownSku(Sku::from("plum"))));
}
