use std::time::Duration;

fn backend_lookup(key: &[u8]) -> Vec<u8> {
    // This delay models an external store's latency.
    std::thread::sleep(Duration::from_millis(25));
    key.to_vec()
}

fn checksum(payload: &[u8]) -> u64 {
    payload
        .iter()
        .fold(0_u64, |sum, byte| sum.wrapping_add(u64::from(*byte)))
}

fn main() {
    let requests = std::env::args()
        .nth(1)
        .and_then(|value| value.parse::<usize>().ok())
        .unwrap_or(12);
    let payload = vec![b'x'; 4096];
    let result = (0..requests)
        .map(|_| backend_lookup(&payload))
        .map(|reply| checksum(&reply))
        .fold(0_u64, u64::wrapping_add);
    println!("{result}");
}
