use perf_slots::{Slot, scan};
use std::{
    hint::black_box,
    mem::{align_of, size_of},
    num::NonZeroU64,
    time::Instant,
};

fn main() {
    let slots: Vec<Slot> = (1..=262144)
        .map(|index| {
            if index % 5 == 0 {
                Slot::Empty
            } else {
                Slot::Ready(NonZeroU64::new(index).unwrap())
            }
        })
        .collect();
    let started = Instant::now();
    for _ in 0..64 {
        black_box(scan(black_box(&slots)));
    }
    println!(
        "size={} align={} option_size={} option_align={} elapsed_ns={}",
        size_of::<Slot>(),
        align_of::<Slot>(),
        size_of::<Option<Slot>>(),
        align_of::<Option<Slot>>(),
        started.elapsed().as_nanos()
    );
}
