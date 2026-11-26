use super::hlist::{HCons, HNil};
use super::order::{IncomingOrder, Limits, Rejection};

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
