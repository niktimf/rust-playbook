use crate::Job;
use std::{
    collections::HashSet,
    sync::{Mutex, OnceLock},
    thread::ThreadId,
};

static OBSERVED: OnceLock<Mutex<(usize, HashSet<ThreadId>, bool)>> = OnceLock::new();

pub fn score(job: &Job) -> f64 {
    let mut observed = OBSERVED
        .get_or_init(|| Mutex::new((0, HashSet::new(), true)))
        .lock()
        .unwrap();
    observed.0 += 1;
    observed.1.insert(std::thread::current().id());
    observed.2 &= rayon::current_thread_index().is_some() && rayon::current_num_threads() == 2;
    drop(observed);
    std::thread::sleep(std::time::Duration::from_micros(20));
    job.weight
}

pub fn playbook_stats() -> (usize, Vec<ThreadId>, bool) {
    let observed = OBSERVED.get().unwrap().lock().unwrap();
    (observed.0, observed.1.iter().copied().collect(), observed.2)
}
