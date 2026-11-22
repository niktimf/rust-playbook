use perf_bytes::count_byte;

fn main() {
    let storage: Vec<u8> = (0..1024)
        .map(|index| ((index * 73 + 19) % 256) as u8)
        .collect();
    for offset in 0..64 {
        for length in [
            0, 1, 2, 7, 15, 16, 17, 31, 32, 33, 63, 64, 65, 127, 128, 129, 255, 256, 257,
        ] {
            let input = &storage[offset..offset + length];
            for needle in 0..=255_u8 {
                let expected = input
                    .iter()
                    .fold(0, |count, &value| count + usize::from(value == needle));
                assert_eq!(
                    count_byte(input, needle),
                    expected,
                    "offset={offset} length={length} needle={needle}"
                );
            }
        }
    }
    for needle in [0, 1, 127, 128, 255] {
        let input = vec![needle; (1 << 20) + 37];
        assert_eq!(count_byte(&input, needle), input.len());
        assert_eq!(count_byte(&input, needle.wrapping_add(1)), 0);
    }
    println!("PLAYBOOK_BYTES=ok");
}
