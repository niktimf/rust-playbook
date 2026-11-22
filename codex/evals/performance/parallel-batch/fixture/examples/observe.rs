use perf_parallel::{Job, evaluate_batch};
use rayon::ThreadPoolBuilder;
use std::{hint::black_box, time::Instant};

fn main() {
    for workers in [1, 2] {
        let pool = ThreadPoolBuilder::new()
            .num_threads(workers)
            .build()
            .unwrap();
        for (length, rounds, iterations) in [(4, 8, 1000), (2048, 4096, 4)] {
            let jobs: Vec<Job> = (0..length)
                .map(|index| Job {
                    seed: index as u64 + 1,
                    rounds,
                    weight: (index % 17) as f64,
                })
                .collect();
            let started = Instant::now();
            for _ in 0..iterations {
                black_box(evaluate_batch(black_box(&jobs), &pool));
            }
            println!(
                "workers={workers} length={length} rounds={rounds} iterations={iterations} elapsed_ns={}",
                started.elapsed().as_nanos()
            );
        }
    }
}
