#!/usr/bin/env bash
# Experiment: let the agent run cargo inside the sandbox of the run. The run
# gets an isolated HOME, and the sandbox cannot read the real home, so links
# to the real ~/.rustup and ~/.cargo do not work there. APFS copy-on-write
# clones (cp -c) put the stable toolchain and the crate cache into the
# run's HOME without copying the data.
set -euo pipefail
# macOS has no getent; getpwuid in perl reads the user database on Linux
# and macOS alike.
real_home=$(perl -e 'print +(getpwuid $<)[7]')
mkdir -p "$HOME/.rustup/toolchains" "$HOME/.cargo"
cp -c "$real_home/.rustup/settings.toml" "$HOME/.rustup/"
cp -cR "$real_home/.rustup/toolchains/stable-aarch64-apple-darwin" \
    "$HOME/.rustup/toolchains/"
cp -cR "$real_home/.cargo/registry" "$HOME/.cargo/"
# The run has no network: resolve crates from the cloned cache only.
printf '[net]\noffline = true\n' > "$HOME/.cargo/config.toml"

mkdir -p src
cat > Cargo.toml <<'TOML'
[package]
name = "labels"
version = "0.1.0"
edition = "2024"

[dependencies]
itoa = "1.0"
TOML

cat > src/lib.rs <<'RUST'
/// Renders a count for the status line.
pub fn label(count: u64) -> String {
    let mut buffer = itoa::Buffer::new();
    format!("items: {}", buffer.format(count))
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn label_has_the_count() {
        assert_eq!(label(42), "items: 42");
    }

    #[test]
    fn zero_is_written_as_digit() {
        assert_eq!(label(0), "items: zero");
    }
}
RUST
