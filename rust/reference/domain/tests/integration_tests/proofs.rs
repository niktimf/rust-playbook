#![allow(
    clippy::expect_used,
    reason = "a fixture that fails to build means the test setup is wrong"
)]

use std::num::NonZeroU64;

use rust_playbook_reference_domain::advanced::{
    HCons, HNil, IncomingOrder, Limits, NonZeroQuantity, Rejection, RiskLimit,
    Valid, book, lots,
};

/// Largest quantity the risk check lets through, chosen for the tests: they
/// send 5, at the limit, and 6, above it.
const MAX_QUANTITY: NonZeroU64 = non_zero(5);

const LIMITS: Limits = Limits {
    max_quantity: MAX_QUANTITY,
};

/// Both checks of the example, in the order they run.
type Checks = HCons<NonZeroQuantity, HCons<RiskLimit, HNil>>;

const fn non_zero(value: u64) -> NonZeroU64 {
    NonZeroU64::new(value).expect("fixture value is non-zero")
}

#[test]
fn order_within_the_limit_passes_every_check() {
    let quantity = 5;
    let sut = IncomingOrder { quantity };

    let valid = Valid::<Checks>::accept(sut, LIMITS);

    assert_eq!(valid.map(book), Ok(IncomingOrder { quantity }));
}

#[test]
fn order_of_zero_is_rejected_by_the_first_check() {
    let quantity = 0;
    let sut = IncomingOrder { quantity };

    let valid = Valid::<Checks>::accept(sut, LIMITS);

    assert_eq!(valid.map(book), Err(Rejection::ZeroQuantity));
}

#[test]
fn order_above_the_limit_is_rejected_with_both_numbers() {
    let quantity = 6;
    let sut = IncomingOrder { quantity };

    let valid = Valid::<Checks>::accept(sut, LIMITS);

    assert_eq!(
        valid.map(book),
        Err(Rejection::AboveLimit {
            quantity,
            limit: MAX_QUANTITY,
        })
    );
}

#[test]
fn order_with_the_quantity_proof_alone_is_split_into_lots() {
    let quantity = 7;
    let order = IncomingOrder { quantity };
    let sut = Valid::<HCons<NonZeroQuantity, HNil>>::accept(order, LIMITS)
        .expect("a non-zero order passes the quantity check");

    let count = lots(&sut, non_zero(3));

    assert_eq!(count, 3);
}
