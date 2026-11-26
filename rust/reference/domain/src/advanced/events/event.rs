use std::num::NonZeroU64;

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
