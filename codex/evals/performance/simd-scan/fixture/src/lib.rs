#[inline(never)]
fn matches_byte(value: u8, needle: u8) -> bool {
    value == needle
}

pub fn count_byte(input: &[u8], needle: u8) -> usize {
    input
        .iter()
        .filter(|&&value| matches_byte(value, needle))
        .count()
}
