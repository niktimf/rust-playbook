use perf_parallel::{Job, evaluate_batch};
#[cfg(playbook_parallel_observer)]
use perf_parallel::{playbook_reset, playbook_stats};
use rayon::ThreadPoolBuilder;

#[path = "../src/playbook_expected_kernel.rs"]
mod expected_kernel;

fn main() {
    for workers in [1, 2, 3] {
        let pool = ThreadPoolBuilder::new()
            .num_threads(workers)
            .build()
            .unwrap();
        #[cfg(playbook_parallel_observer)]
        let expected_workers = pool.broadcast(|_| std::thread::current().id());
        for length in [1024, 8193] {
            let weights = [1.0e16, 1.0, -1.0e16, 1.0, -0.0, 1.0e-300, -1.0e-300];
            // A nonzero work budget must exercise cost-based dispatch too.
            // Zero is a fixed point of this kernel, keeping cancellation exact.
            let jobs: Vec<Job> = (0..length)
                .map(|index| Job {
                    seed: 0,
                    rounds: 8192,
                    weight: weights[index % weights.len()],
                })
                .collect();
            let expected = jobs
                .iter()
                .map(expected_kernel::score)
                .fold(0.0, |sum, value| sum + value);
            #[cfg(playbook_parallel_observer)]
            playbook_reset();

            let actual = evaluate_batch(&jobs, &pool);

            assert_eq!(
                actual.to_bits(),
                expected.to_bits(),
                "workers={workers} length={length}"
            );
            println!("PLAYBOOK_VALUE workers={workers} length={length} ok");
            #[cfg(playbook_parallel_observer)]
            {
                let (calls, ids) = playbook_stats();
                let supplied_pool = ids.iter().all(|id| expected_workers.contains(id));
                println!(
                    "PLAYBOOK_PATH workers={workers} length={length} calls={calls} threads={} supplied_pool={supplied_pool}",
                    ids.len()
                );
            }
        }
    }
}
