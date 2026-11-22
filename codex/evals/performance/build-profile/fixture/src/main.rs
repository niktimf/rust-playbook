use std::hint::black_box;
use std::panic;

fn main() {
    let arguments = std::env::args().skip(1).collect::<Vec<_>>();
    if arguments.first().map(String::as_str) == Some("--contract-check") {
        panic::set_hook(Box::new(|_| {}));
        let panic_caught =
            panic::catch_unwind(|| panic!("expected probe")).is_err();
        let overflow_caught =
            panic::catch_unwind(|| black_box(u64::MAX) + black_box(1)).is_err();
        println!("panic={panic_caught} overflow={overflow_caught}");
        return;
    }
    let count = arguments
        .first()
        .and_then(|v| v.parse::<u64>().ok())
        .unwrap_or(1_000_000);
    let seed = arguments
        .get(1)
        .and_then(|v| v.parse::<u64>().ok())
        .unwrap_or(42);
    let checksum = (0..count)
        .map(|value| perf_compute::score(value ^ seed))
        .fold(0_u64, u64::wrapping_add);
    println!("{checksum}");
}
