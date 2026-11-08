#[path = "../support/counting.rs"]
mod counting;

use perf_labels::Label;

fn main() {
    let mut inputs = vec![String::new(), "\0\n".into(), "é🦀e\u{301}".into()];
    for length in 1..=130 {
        inputs.push("x".repeat(length));
        inputs.push("é".repeat(length));
        inputs.push("🦀".repeat(length));
    }
    inputs.push("длинная\0🦀".repeat(10000));
    let labels: Vec<Label> = inputs.iter().map(|input| Label::new(input)).collect();
    let copies = labels.clone();
    drop(labels);
    for (label, original) in copies.iter().zip(&inputs) {
        assert_eq!(label.as_str().as_bytes(), original.as_bytes());
        assert_eq!(label, &Label::new(original));
    }
    let input: Vec<String> = (0..4096)
        .map(|index| {
            if index % 64 == 0 {
                format!("long-{index}-{}", "ёж🦀".repeat(40))
            } else {
                format!("label-{index:04}")
            }
        })
        .collect();
    let (labels, created) = counting::measure(|| {
        input
            .iter()
            .map(|input| Label::new(input))
            .collect::<Vec<_>>()
    });
    let (copies, cloned) = counting::measure(|| labels.clone());
    assert_eq!(labels, copies);
    for (label, original) in labels.iter().zip(&input) {
        assert_eq!(label.as_str(), original);
    }
    std::hint::black_box((&labels, &copies));
    println!(
        "PLAYBOOK_LABELS create={created} clone={cloned} size={}",
        std::mem::size_of::<Label>()
    );
}
