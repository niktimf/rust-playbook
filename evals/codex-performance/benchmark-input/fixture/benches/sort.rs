use perf_benchmark::{make_input, sort_records};
use std::time::Instant;

fn main() {
    let iterations = std::env::var("PERF_ITERATIONS")
        .ok()
        .and_then(|value| value.parse::<usize>().ok())
        .unwrap_or(100);
    let mut values = make_input(4096, 42);
    let started = Instant::now();
    for _ in 0..iterations {
        sort_records(&mut values);
    }
    println!(
        "{} ns/iteration",
        started.elapsed().as_nanos() / iterations as u128
    );
}
