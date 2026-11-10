use perf_slots::{Slot, scan};
use std::{
    mem::{align_of, size_of},
    num::NonZeroU64,
};

fn main() {
    assert_eq!(scan(&[]), 0);
    assert_eq!(scan(&[Slot::Empty; 9]), 0);
    let input = [
        Slot::Ready(NonZeroU64::new(u64::MAX).unwrap()),
        Slot::Empty,
        Slot::Ready(NonZeroU64::new(2).unwrap()),
    ];
    assert_eq!(scan(&input), 1);
    println!(
        "PLAYBOOK_SLOTS size={} align={} option_size={} option_align={}",
        size_of::<Slot>(),
        align_of::<Slot>(),
        size_of::<Option<Slot>>(),
        align_of::<Option<Slot>>()
    );
}
