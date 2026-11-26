//! Checks listed in the type: a valid order carries the proof of the checks
//! it passed, and a consumer demands the checks it needs.

use std::marker::PhantomData;
use std::num::NonZeroU64;

use thiserror::Error;

#[derive(Debug)]
pub struct HNil;

#[derive(Debug)]
pub struct HCons<Head, Tail> {
    pub head: Head,
    pub tail: Tail,
}

pub trait HListLength {
    const LENGTH: usize;
}

impl HListLength for HNil {
    const LENGTH: usize = 0;
}

impl<Head, Tail: HListLength> HListLength for HCons<Head, Tail> {
    const LENGTH: usize = 1 + Tail::LENGTH;
}

/// An order as it arrives: nothing about it is checked yet.
#[derive(Clone, Debug, Eq, PartialEq)]
pub struct IncomingOrder {
    pub quantity: u64,
}

/// What the checks compare an order with.
#[derive(Clone, Copy, Debug, Eq, PartialEq)]
pub struct Limits {
    pub max_quantity: NonZeroU64,
}

/// Why a check refused an order.
#[derive(Clone, Copy, Debug, Eq, Error, PartialEq)]
pub enum Rejection {
    #[error("order quantity must be non-zero")]
    ZeroQuantity,
    #[error("order quantity {quantity} is above the limit {limit}")]
    AboveLimit { quantity: u64, limit: NonZeroU64 },
}

/// One check that an order may have to pass.
pub trait Check {
    fn check(order: &IncomingOrder, limits: Limits) -> Result<(), Rejection>;
}

/// The quantity is not zero.
#[derive(Debug)]
pub struct NonZeroQuantity;

impl Check for NonZeroQuantity {
    fn check(order: &IncomingOrder, _: Limits) -> Result<(), Rejection> {
        if order.quantity == 0 {
            Err(Rejection::ZeroQuantity)
        } else {
            Ok(())
        }
    }
}

/// The quantity stays within the risk limit.
#[derive(Debug)]
pub struct RiskLimit;

impl Check for RiskLimit {
    fn check(order: &IncomingOrder, limits: Limits) -> Result<(), Rejection> {
        if order.quantity > limits.max_quantity.get() {
            Err(Rejection::AboveLimit {
                quantity: order.quantity,
                limit: limits.max_quantity,
            })
        } else {
            Ok(())
        }
    }
}

/// Runs every check of a list in order: recursion over the list, with the
/// base case on [`HNil`] and the step on [`HCons`].
pub trait RunChecks {
    /// # Errors
    ///
    /// The rejection of the first check that refuses `order`.
    fn run(order: &IncomingOrder, limits: Limits) -> Result<(), Rejection>;
}

impl RunChecks for HNil {
    fn run(_: &IncomingOrder, _: Limits) -> Result<(), Rejection> {
        Ok(())
    }
}

impl<C: Check, Tail: RunChecks> RunChecks for HCons<C, Tail> {
    fn run(order: &IncomingOrder, limits: Limits) -> Result<(), Rejection> {
        C::check(order, limits)?;
        Tail::run(order, limits)
    }
}

/// The list contains `C`; `Index` says where, and the compiler infers it.
pub trait Contains<C, Index> {}

/// Index of an element at the head of the list.
#[derive(Debug)]
pub struct Here;

/// Index of an element in the tail of the list.
#[derive(Debug)]
pub struct There<Index>(PhantomData<Index>);

impl<C, Tail> Contains<C, Here> for HCons<C, Tail> {}

impl<C, Head, Tail, Index> Contains<C, There<Index>> for HCons<Head, Tail> where
    Tail: Contains<C, Index>
{
}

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
