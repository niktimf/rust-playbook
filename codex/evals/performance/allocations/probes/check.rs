#[path = "../support/counting.rs"]
mod counting;

use perf_allocations::normalize_batch;

fn main() {
    let cases = [
        ("", ""),
        (" \t\r\n\u{2003}", ""),
        (" A\tB\nC ", "a b c"),
        ("\u{a0}CAFÉ\u{2003}WÖRLD\u{202f}", "cafÉ wÖrld"),
        ("İSTANBUL ΣΟΣ", "İstanbul ΣΟΣ"),
        (" A\0B ", "a\0b"),
    ];
    let input = cases
        .iter()
        .map(|(raw, _)| (*raw).to_owned())
        .collect::<Vec<_>>();
    let expected = cases
        .iter()
        .map(|(_, normalized)| (*normalized).to_owned())
        .collect::<Vec<_>>();
    assert_eq!(normalize_batch(&input), expected);
    assert!(normalize_batch(&[]).is_empty());

    let long = vec!["A".repeat(200_000)];
    assert_eq!(normalize_batch(&long), vec!["a".repeat(200_000)]);

    let input = (0..64)
        .map(|index| match index % 3 {
            0 => "  ALPHA  beta\tΓάμμα\u{2003}QUUX  ".repeat(40),
            1 => "\u{a0}CAFÉ\nFOO\tBAR  ".repeat(30),
            _ => " x\u{202f}Y\r\nZ  ".repeat(50),
        })
        .collect::<Vec<_>>();
    let expected = (0..64)
        .map(|index| {
            let (phrase, repetitions) = match index % 3 {
                0 => ("alpha beta Γάμμα quux", 40),
                1 => ("cafÉ foo bar", 30),
                _ => ("x y z", 50),
            };
            std::iter::repeat_n(phrase, repetitions)
                .collect::<Vec<_>>()
                .join(" ")
        })
        .collect::<Vec<_>>();
    let (output, allocations) = counting::measure(|| normalize_batch(&input));
    assert_eq!(output, expected);
    std::hint::black_box(&output);
    println!("PLAYBOOK_ALLOCATIONS={allocations}");
}
