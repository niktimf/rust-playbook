use std::collections::BTreeMap;

use rust_playbook_reference_domain::stock::{
    Order, OrderLine, Sku, Stock, Summary, UnknownSku,
};

fn stock() -> Stock {
    Stock::new(BTreeMap::from([
        (Sku::from("apple"), 5),
        (Sku::from("pear"), 1),
    ]))
}

#[test]
fn order_above_the_stock_lists_the_short_skus() {
    let sut: Order = [
        OrderLine::new(Sku::from("apple"), 2),
        OrderLine::new(Sku::from("pear"), 3),
    ]
    .into_iter()
    .collect();

    let summary = sut.check(&stock());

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
    let sut: Order =
        std::iter::once(OrderLine::new(Sku::from("plum"), 1)).collect();

    let summary = sut.check(&stock());

    assert_eq!(summary, Err(UnknownSku(Sku::from("plum"))));
}
