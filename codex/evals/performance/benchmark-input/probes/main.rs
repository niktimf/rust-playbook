#[path = "../benches/playbook_audit_bench.rs"]
mod candidate;

fn main() {
    candidate::playbook_run_saved_bench();
    let (calls, ordered) = perf_benchmark::audit_snapshot();
    println!("PLAYBOOK_AUDIT calls={calls} ordered={ordered}");
}
