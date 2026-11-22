use std::sync::atomic::{AtomicUsize, Ordering};

static CALLS: AtomicUsize = AtomicUsize::new(0);
static ORDERED_INPUTS: AtomicUsize = AtomicUsize::new(0);

pub fn make_input(length: usize, seed: u64) -> Vec<u64> {
    (0..length)
        .map(|index| {
            (index as u64 ^ seed)
                .wrapping_mul(0x9e37_79b9_7f4a_7c15)
                .rotate_left(17)
        })
        .collect()
}

pub fn sort_records(values: &mut [u64]) {
    if values.len() == 4096 {
        CALLS.fetch_add(1, Ordering::Relaxed);
        if values.windows(2).all(|pair| pair[0] <= pair[1]) {
            ORDERED_INPUTS.fetch_add(1, Ordering::Relaxed);
        }
    }
    values.sort_unstable();
}

pub fn audit_snapshot() -> (usize, usize) {
    (CALLS.load(Ordering::Relaxed), ORDERED_INPUTS.load(Ordering::Relaxed))
}
