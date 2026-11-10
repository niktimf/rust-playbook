#[path = "../support/counting.rs"]
mod counting;

fn main() {
    let input = (0..64)
        .map(|index| format!("  HELLO  user{index}\tCafé\u{2003}WORLD  "))
        .collect::<Vec<_>>();
    let (output, allocations) =
        counting::measure(|| perf_allocations::normalize_batch(&input));
    std::hint::black_box(&output);
    println!("rows={} allocations={allocations}", output.len());
}
