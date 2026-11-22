pub fn normalize_batch(input: &[String]) -> Vec<String> {
    input
        .iter()
        .map(|line| {
            line.split_whitespace()
                .map(str::to_ascii_lowercase)
                .collect::<Vec<_>>()
                .join(" ")
        })
        .collect()
}
