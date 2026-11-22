use crate::Job;

pub fn score(job: &Job) -> f64 {
    let mut value = job.seed;
    for _ in 0..job.rounds {
        value ^= value << 13;
        value ^= value >> 7;
        value ^= value << 17;
    }
    job.weight + (value & 65535) as f64 * 0.000001
}
