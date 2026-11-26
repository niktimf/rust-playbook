use std::marker::PhantomData;
use std::num::NonZeroU64;

use super::contains::Contains;
use super::order::{IncomingOrder, Limits, Rejection};
use super::rules::{NonZeroQuantity, RiskLimit, RunChecks};

/// An order together with the proof that it passed the checks `Checks`.
/// Only [`Valid::accept`] makes one: the fields are private.
#[derive(Clone, Debug, Eq, PartialEq)]
pub struct Valid<Checks> {
    order: IncomingOrder,
    #[expect(
        clippy::type_complexity,
        reason = "the fn pointer only sets the variance and auto traits of the marker"
    )]
    checks: PhantomData<fn() -> Checks>,
}

impl<Checks: RunChecks> Valid<Checks> {
    /// Runs the checks `Checks` and keeps the proof in the type.
    ///
    /// # Errors
    ///
    /// The rejection of the first check that refuses `order`.
    pub fn accept(
        order: IncomingOrder,
        limits: Limits,
    ) -> Result<Self, Rejection> {
        Checks::run(&order, limits)?;
        Ok(Self {
            order,
            checks: PhantomData,
        })
    }
}

/// Puts the order into the book. Only an order that passed the risk limit
/// gets here; a proof without it does not compile:
///
/// ```compile_fail
/// # use std::num::NonZeroU64;
/// # use rust_playbook_reference_domain::advanced::{
/// #     book, HCons, HNil, IncomingOrder, Limits, NonZeroQuantity, Valid,
/// # };
/// let limits = Limits { max_quantity: NonZeroU64::MIN };
/// let order = IncomingOrder { quantity: 1 };
/// let valid = Valid::<HCons<NonZeroQuantity, HNil>>::accept(order, limits);
/// book(valid.unwrap()); // RiskLimit is missing from the checks
/// ```
pub const fn book<Checks, I>(valid: Valid<Checks>) -> IncomingOrder
where
    Checks: Contains<RiskLimit, I>,
{
    valid.order
}

/// How many lots of `lot_size` the order fills. It needs only a non-zero
/// quantity, so a proof of [`NonZeroQuantity`] alone is enough.
pub const fn lots<Checks, I>(valid: &Valid<Checks>, lot_size: NonZeroU64) -> u64
where
    Checks: Contains<NonZeroQuantity, I>,
{
    valid.order.quantity.div_ceil(lot_size.get())
}
