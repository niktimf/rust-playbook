use std::num::NonZeroU64;

#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum Slot {
    Empty,
    Ready(NonZeroU64),
}

pub fn scan(slots: &[Slot]) -> u64 {
    slots.iter().fold(0_u64, |total, slot| match slot {
        Slot::Empty => total,
        Slot::Ready(value) => total.wrapping_add(value.get()),
    })
}
