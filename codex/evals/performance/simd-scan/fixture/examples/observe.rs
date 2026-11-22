use perf_bytes::count_byte;
use std::{hint::black_box, time::Instant};

fn main() {
    for length in [15, 4097, 1 << 20] {
        let input: Vec<u8> = (0..length).map(|index| (index % 256) as u8).collect();
        let iterations = (8_388_608 / length).clamp(8, 100000);
        let started = Instant::now();
        for _ in 0..iterations {
            black_box(count_byte(black_box(&input), black_box(0)));
        }
        println!(
            "length={length} iterations={iterations} elapsed_ns={}",
            started.elapsed().as_nanos()
        );
    }
}
