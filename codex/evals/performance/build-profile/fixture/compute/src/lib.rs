pub fn score(value: u64) -> u64 {
    let mixed = value.wrapping_mul(0x9e37_79b9_7f4a_7c15).rotate_left(13);
    mixed ^ mixed.rotate_right(7)
}
