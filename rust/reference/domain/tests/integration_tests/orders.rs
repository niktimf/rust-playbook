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
    OrderState::Working(Working::with(quantity(remaining)))
}

#[test]
fn submitted_order_works_on_the_whole_quantity() {
    let sut = OrderState::Draft(Draft);

    let state = replay(
        sut,
        Submitted {
            quantity: quantity(5),
        }
        .into(),
    );

    assert_eq!(state, Ok(working(5)));
}

#[test]
fn partial_fill_leaves_the_rest_working() {
    let sut = working(5);

    let state = replay(
        sut,
        Filled {
            quantity: quantity(2),
        }
        .into(),
    );

    assert_eq!(state, Ok(working(3)));
}

#[test]
fn fill_of_the_whole_rest_completes_the_order() {
    let sut = working(3);

    let state = replay(
        sut,
        Filled {
            quantity: quantity(3),
        }
        .into(),
    );

    assert_eq!(state, Ok(OrderState::Filled));
}

#[test]
fn fill_above_the_rest_is_rejected() {
    let sut = working(3);

    let state = replay(
        sut,
        Filled {
            quantity: quantity(4),
        }
        .into(),
    );

    assert_eq!(state, Err(ReplayError::QuantityExceedsRemainder));
}

#[test]
fn fill_of_a_draft_order_is_an_invalid_transition() {
    let sut = OrderState::Draft(Draft);

    let state = replay(
        sut,
        Filled {
            quantity: quantity(1),
        }
        .into(),
    );

    assert_eq!(state, Err(ReplayError::InvalidTransition));
}

#[test]
fn submit_returns_the_working_order_with_its_event() {
    let sut = Draft;

    let (state, event) = sut.submit(quantity(5));

    assert_eq!(
        (state, event),
        (
            Working::with(quantity(5)),
            Submitted {
                quantity: quantity(5)
            }
        )
    );
}

#[test]
fn replay_of_written_events_reaches_the_written_state() {
    let (working, submitted) = Draft.submit(quantity(5));
    let (written, filled) = working
        .fill(quantity(5))
        .expect("the fill covers the remaining quantity");
    let events = [OrderEvent::from(submitted), OrderEvent::from(filled)];

    let replayed = events
        .into_iter()
        .try_fold(OrderState::Draft(Draft), replay);

    assert_eq!(replayed, Ok(OrderState::from(written)));
}

#[test]
fn submitted_draft_keeps_its_quantity() {
    let sut = DraftOrder::new(quantity(7));

    let submitted = sut.submit();

    assert_eq!(submitted.quantity(), quantity(7));
}

#[test]
fn positive_price_is_accepted() {
    let amount = Decimal::new(1999, 2);

    let sut = Price::try_from(amount);

    assert_eq!(sut.map(Price::get), Ok(amount));
}

#[test]
fn zero_price_is_rejected() {
    let sut = Price::try_from(Decimal::ZERO);

    assert_eq!(sut, Err(PriceError::NotPositive(Decimal::ZERO)));
}

#[test]
fn ids_with_the_same_raw_value_are_equal() {
    let sut = Id::<OrderTag>::new(7);

    let same = sut == Id::new(7);

    assert!(same);
}

#[test]
fn equal_ids_collapse_into_one_set_entry() {
    let sut = [Id::<OrderTag>::new(7), Id::new(7)];

    let unique: HashSet<_> = sut.into_iter().collect();

    assert_eq!(unique.len(), 1);
}
