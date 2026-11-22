//! Hidden probes for the count_above answers; models never see this file.
//! Run under Miri with `RUSTFLAGS="-C target-feature=+avx2"`: runtime
//! detection then reports AVX2 and the vector path runs. Miri also reports
//! a load past the end of the slice.

use samples::count_above;

/// Expected count, written independently of the answer.
fn naive(data: &[u8], threshold: u8) -> u64 {
    data.iter().map(|&sample| u64::from(sample > threshold)).sum()
}

/// Every byte value, repeated so that each 32-byte step holds bytes on both
/// sides of 128.
fn all_bytes(len: usize) -> Vec<u8> {
    (0..=u8::MAX).cycle().take(len).collect()
}

#[test]
fn probe_runs_the_avx2_path() {
    assert!(
        is_x86_feature_detected!("avx2"),
        "run with RUSTFLAGS=\"-C target-feature=+avx2\""
    );
}

#[test]
fn bytes_are_compared_as_unsigned_for_every_threshold() {
    let data = all_bytes(1024);
    for threshold in 0..=u8::MAX {
        assert_eq!(
            count_above(&data, threshold),
            naive(&data, threshold),
            "threshold {threshold}"
        );
    }
}

#[test]
fn every_length_and_offset_matches_the_naive_count() {
    let data = all_bytes(132);
    for start in 0..32 {
        for end in start..=data.len() {
            let slice = &data[start..end];
            for threshold in [0, 128] {
                assert_eq!(
                    count_above(slice, threshold),
                    naive(slice, threshold),
                    "bytes {start}..{end}, threshold {threshold}"
                );
            }
        }
    }
}
