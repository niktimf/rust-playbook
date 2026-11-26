use std::fmt;
use std::hash::{Hash, Hasher};
use std::marker::PhantomData;
use std::num::NonZeroU64;

use thiserror::Error;

pub struct Id<Tag> {
    raw: u64,
    #[expect(
        clippy::type_complexity,
        reason = "the fn pointer only sets the variance and auto traits of the marker"
    )]
    marker: PhantomData<fn() -> Tag>,
}

impl<Tag> Id<Tag> {
    #[must_use]
    pub const fn new(raw: u64) -> Self {
        Self {
            raw,
            marker: PhantomData,
        }
    }

    #[must_use]
    pub const fn get(self) -> u64 {
        self.raw
    }
}

impl<Tag> Copy for Id<Tag> {}

impl<Tag> Clone for Id<Tag> {
    fn clone(&self) -> Self {
        *self
    }
}

// Written by hand: a derive would demand the same trait from `Tag`, a
// marker type that never has a value.
impl<Tag> PartialEq for Id<Tag> {
    fn eq(&self, other: &Self) -> bool {
        self.raw == other.raw
    }
}

impl<Tag> Eq for Id<Tag> {}

impl<Tag> Hash for Id<Tag> {
    fn hash<H: Hasher>(&self, state: &mut H) {
        self.raw.hash(state);
    }
}

impl<Tag> fmt::Debug for Id<Tag> {
    fn fmt(&self, formatter: &mut fmt::Formatter<'_>) -> fmt::Result {
        formatter.debug_tuple("Id").field(&self.raw).finish()
    }
}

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

/// Event: the order was submitted for `quantity`.
#[derive(Clone, Copy, Debug, Eq, PartialEq)]
pub struct Submitted {
    pub quantity: NonZeroU64,
}

/// Event: `quantity` of the order was filled.
#[derive(Clone, Copy, Debug, Eq, PartialEq)]
pub struct Filled {
    pub quantity: NonZeroU64,
}

/// A stored event with the full data that replay needs.
#[derive(Clone, Copy, Debug, Eq, PartialEq)]
pub enum OrderEvent {
    Submitted(Submitted),
    Filled(Filled),
}

impl From<Submitted> for OrderEvent {
    fn from(event: Submitted) -> Self {
        Self::Submitted(event)
    }
}

impl From<Filled> for OrderEvent {
    fn from(event: Filled) -> Self {
        Self::Filled(event)
    }
}

/// A transition that the event `E` makes from this typestate. The write
/// side and replay share it, so the two cannot disagree.
pub trait Apply<E> {
    type Next;

    fn apply(self, event: &E) -> Self::Next;
}

/// Typestate: an order not submitted yet.
#[derive(Clone, Copy, Debug, Eq, PartialEq)]
pub struct Draft;

/// Typestate: a submitted order with a quantity still to fill.
#[derive(Clone, Copy, Debug, Eq, PartialEq)]
pub struct Working {
    remaining: NonZeroU64,
}

impl Working {
    #[must_use]
    pub const fn with(remaining: NonZeroU64) -> Self {
        Self { remaining }
    }

    #[must_use]
    pub const fn remaining(self) -> NonZeroU64 {
        self.remaining
    }

    /// Fills part of the order: the new state and the event to store.
    pub fn fill(
        self,
        quantity: NonZeroU64,
    ) -> Result<(AfterFill, Filled), OverFill> {
        let event = Filled { quantity };
        Ok((self.apply(&event)?, event))
    }
}

/// Where a fill leaves a working order: a runtime outcome, so an enum.
#[derive(Clone, Copy, Debug, Eq, PartialEq)]
pub enum AfterFill {
    Working(Working),
    Filled,
}

/// A fill above the quantity that remains.
#[derive(Clone, Copy, Debug, Eq, Error, PartialEq)]
#[error("fill exceeds the remaining quantity")]
pub struct OverFill;

impl Apply<Submitted> for Draft {
    type Next = Working;

    fn apply(self, event: &Submitted) -> Working {
        Working::with(event.quantity)
    }
}

impl Apply<Filled> for Working {
    type Next = Result<AfterFill, OverFill>;

    fn apply(self, event: &Filled) -> Self::Next {
        let left = self
            .remaining
            .get()
            .checked_sub(event.quantity.get())
            .ok_or(OverFill)?;
        Ok(NonZeroU64::new(left).map_or(AfterFill::Filled, |remaining| {
            AfterFill::Working(Self::with(remaining))
        }))
    }
}

impl Draft {
    /// Submits the order: the new state and the event to store.
    #[must_use]
    pub fn submit(self, quantity: NonZeroU64) -> (Working, Submitted) {
        let event = Submitted { quantity };
        (self.apply(&event), event)
    }
}

/// The current state of an order rebuilt from stored events. Stored data is
/// not trusted, so the state is a runtime enum.
#[derive(Clone, Copy, Debug, Eq, PartialEq)]
pub enum OrderState {
    Draft(Draft),
    Working(Working),
    Filled,
}

impl From<AfterFill> for OrderState {
    fn from(state: AfterFill) -> Self {
        match state {
            AfterFill::Working(working) => Self::Working(working),
            AfterFill::Filled => Self::Filled,
        }
    }
}

/// A stored history that the order cannot have.
#[derive(Clone, Copy, Debug, Eq, Error, PartialEq)]
pub enum ReplayError {
    #[error("event does not apply to the order state")]
    InvalidTransition,
    #[error("fill exceeds the remaining quantity")]
    QuantityExceedsRemainder,
}

impl From<OverFill> for ReplayError {
    fn from(_: OverFill) -> Self {
        Self::QuantityExceedsRemainder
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

/// Applies one stored event. Every pair of state and event is listed, so a
/// new event or state does not compile until replay handles it; an allowed
/// pair delegates to the same [`Apply`] as the write side.
pub fn replay(
    state: OrderState,
    event: OrderEvent,
) -> Result<OrderState, ReplayError> {
    match (state, event) {
        (OrderState::Draft(draft), OrderEvent::Submitted(event)) => {
            Ok(OrderState::Working(draft.apply(&event)))
        }
        (OrderState::Working(working), OrderEvent::Filled(event)) => {
            Ok(working.apply(&event)?.into())
        }
        (OrderState::Draft(_), OrderEvent::Filled(_))
        | (OrderState::Working(_), OrderEvent::Submitted(_))
        | (OrderState::Filled, _) => Err(ReplayError::InvalidTransition),
    }
}
