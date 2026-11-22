#[path = "../support/counting.rs"]
mod counting;

use perf_labels::Label;
use std::{hint::black_box, mem::size_of, time::Instant};

fn main() {
    let input: Vec<String> = (0..4096)
        .map(|index| {
            if index % 64 == 0 {
                format!("long-{index}-{}", "ёж🦀".repeat(40))
            } else {
                format!("label-{index:04}")
            }
        })
        .collect();
    let started = Instant::now();
    let (labels, created) = counting::measure(|| {
        input
            .iter()
            .map(|value| Label::new(value))
            .collect::<Vec<_>>()
    });
    let (cloned, copied) = counting::measure(|| labels.clone());
    black_box((&labels, &cloned));
    println!(
        "element_bytes={} create_allocations={created} clone_allocations={copied} elapsed_ns={}",
        size_of::<Label>(),
        started.elapsed().as_nanos()
    );
}
