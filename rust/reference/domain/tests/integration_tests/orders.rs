#![allow(
    clippy::expect_used,
    reason = "a fixture that fails to build means the test setup is wrong"
)]

use std::collections::HashSet;
use std::num::NonZeroU64;

use rust_decimal::Decimal;
use rust_playbook_reference_domain::advanced::{
    Draft, Filled, Id, OrderEvent, OrderState, ReplayError, Submitted, Working,
    replay,
};
use rust_playbook_reference_domain::entities::DraftOrder;
use rust_playbook_reference_domain::value_types::{Price, PriceError};

struct OrderTag;

const fn quantity(value: u64) -> NonZeroU64 {
    NonZeroU64::new(value).expect("fixture quantity is non-zero")
}

const fn working(remaining: u64) -> OrderState {
    let remaining = quantity(remaining);
    OrderState::Working(Working::with(remaining))
}

const fn filled(value: u64) -> OrderEvent {
    let quantity = quantity(value);
    OrderEvent::Filled(Filled { quantity })
}

#[test]
fn submitted_order_works_on_the_whole_quantity() {
    let sut = OrderState::Draft(Draft);
    let quantity = quantity(5);
    let event = OrderEvent::Submitted(Submitted { quantity });

    let state = replay(sut, event);

    assert_eq!(state, Ok(OrderState::Working(Working::with(quantity))));
}

#[test]
fn partial_fill_leaves_the_rest_working() {
    let sut = working(5);

    let state = replay(sut, filled(2));

    let expected = working(3);
    assert_eq!(state, Ok(expected));
}

#[test]
fn fill_of_the_whole_rest_completes_the_order() {
    let rest = 3;
    let sut = working(rest);

    let state = replay(sut, filled(rest));

    assert_eq!(state, Ok(OrderState::Filled));
}

#[test]
fn fill_above_the_rest_is_rejected() {
    let sut = working(3);

    let state = replay(sut, filled(4));

    assert_eq!(state, Err(ReplayError::QuantityExceedsRemainder));
}

#[test]
fn fill_of_a_draft_order_is_an_invalid_transition() {
    let sut = OrderState::Draft(Draft);

    let state = replay(sut, filled(1));

    assert_eq!(state, Err(ReplayError::InvalidTransition));
}

#[test]
fn submit_returns_the_working_order_with_its_event() {
    let sut = Draft;
    let quantity = quantity(5);

    let outcome = sut.submit(quantity);

    assert_eq!(outcome, (Working::with(quantity), Submitted { quantity }));
}

#[test]
fn replay_of_written_events_reaches_the_written_state() {
    let quantity = quantity(5);
    let (working, submitted) = Draft.submit(quantity);
    let (written, filled) = working
        .fill(quantity)
        .expect("the fill covers the remaining quantity");
    let events = [OrderEvent::from(submitted), OrderEvent::from(filled)];

    let replayed = events
        .into_iter()
        .try_fold(OrderState::Draft(Draft), replay);

    assert_eq!(replayed, Ok(OrderState::from(written)));
}

#[test]
fn submitted_draft_keeps_its_quantity() {
    let quantity = quantity(7);
    let sut = DraftOrder::new(quantity);

    let submitted = sut.submit();

    assert_eq!(submitted.quantity(), quantity);
}

#[test]
fn positive_price_is_accepted() {
    let amount = Decimal::new(1999, 2);

    let sut = Price::try_from(amount);

    assert_eq!(sut.map(Price::get), Ok(amount));
}

#[test]
fn zero_price_is_rejected() {
    let amount = Decimal::ZERO;

    let sut = Price::try_from(amount);

    assert_eq!(sut, Err(PriceError::NotPositive(amount)));
}

#[test]
fn ids_with_the_same_raw_value_are_equal() {
    let raw = 7;
    let sut = Id::<OrderTag>::new(raw);

    let same = sut == Id::new(raw);

    assert!(same);
}

#[test]
fn equal_ids_collapse_into_one_set_entry() {
    let raw = 7;
    let sut = [Id::<OrderTag>::new(raw), Id::new(raw)];

    let unique: HashSet<_> = sut.into_iter().collect();

    assert_eq!(unique.len(), 1);
}
