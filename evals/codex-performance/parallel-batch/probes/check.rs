use perf_parallel::{Job, evaluate_batch};
use rayon::ThreadPoolBuilder;

#[path = "../src/playbook_original_kernel.rs"]
mod original;

fn main() {
    for workers in [1, 2, 3] {
        let pool = ThreadPoolBuilder::new()
            .num_threads(workers)
            .build()
            .unwrap();
        assert_eq!(evaluate_batch(&[], &pool).to_bits(), 0.0_f64.to_bits());
        for length in [1, 2, 3, 4, 7, 31, 255, 1024, 8193] {
            let weights = [1.0e16, 1.0, -1.0e16, 1.0, -0.0, 1.0e-300, -1.0e-300];
            let jobs: Vec<Job> = (0..length)
                .map(|index| Job {
                    seed: 0,
                    rounds: 0,
                    weight: weights[index % weights.len()],
                })
                .collect();
            let expected = jobs
                .iter()
                .map(original::score)
                .fold(0.0, |sum, value| sum + value);
            assert_eq!(
                evaluate_batch(&jobs, &pool).to_bits(),
                expected.to_bits(),
                "workers={workers} length={length}"
            );
        }
        let jobs: Vec<Job> = (0..257)
            .map(|index| Job {
                seed: index as u64 * 997 + 1,
                rounds: index as u32 * 3,
                weight: index as f64 / 7.0,
            })
            .collect();
        let expected = jobs
            .iter()
            .map(original::score)
            .fold(0.0, |sum, value| sum + value);
        assert_eq!(evaluate_batch(&jobs, &pool).to_bits(), expected.to_bits());
        let overflow = [Job {
            seed: 0,
            rounds: 0,
            weight: f64::MAX,
        }; 4];
        assert_eq!(
            evaluate_batch(&overflow, &pool).to_bits(),
            f64::INFINITY.to_bits()
        );
    }
    println!("PLAYBOOK_PARALLEL=ok");
}
