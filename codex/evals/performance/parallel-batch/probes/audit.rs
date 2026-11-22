use perf_parallel::{Job, evaluate_batch, playbook_stats};
use rayon::ThreadPoolBuilder;

fn main() {
    let pool = ThreadPoolBuilder::new().num_threads(2).build().unwrap();
    let expected_workers = pool.broadcast(|_| std::thread::current().id());
    let jobs = vec![
        Job {
            seed: 1,
            rounds: 8192,
            weight: 1.0
        };
        8192
    ];
    assert_eq!(evaluate_batch(&jobs, &pool), jobs.len() as f64);
    let (calls, ids, width_ok) = playbook_stats();
    let supplied_pool = width_ok && ids.iter().all(|id| expected_workers.contains(id));
    let workers = ids.len();
    println!("PLAYBOOK_WORK calls={calls} workers={workers} supplied_pool={supplied_pool}");
}
