mod kernel;

use rayon::ThreadPool;

#[derive(Clone, Copy, Debug)]
pub struct Job {
    pub seed: u64,
    pub rounds: u32,
    pub weight: f64,
}

pub fn evaluate_batch(jobs: &[Job], _pool: &ThreadPool) -> f64 {
    jobs.iter()
        .map(kernel::score)
        .fold(0.0, |sum, value| sum + value)
}
