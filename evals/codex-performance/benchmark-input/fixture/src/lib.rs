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
    values.sort_unstable();
}
