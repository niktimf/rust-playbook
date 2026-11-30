#!/usr/bin/env bash
# Creates a crate with one commit and an uncommitted change that breaks
# several rust-playbook cards; the subagent reviews that change.
#
# Eval runs get an isolated HOME, where rustup finds no toolchain. Link the
# user's real rustup and cargo homes into it.
set -euo pipefail
# macOS has no getent; getpwuid in perl reads the user database on Linux
# and macOS alike.
real_home=$(perl -e 'print +(getpwuid $<)[7]')
for dir in .rustup .cargo; do
    [ -e "$HOME/$dir" ] || ln -s "$real_home/$dir" "$HOME/$dir"
done
cargo init --lib --quiet --vcs none --name app .
git init --quiet
git -c user.name=eval -c user.email=eval@example.invalid add -A
git -c user.name=eval -c user.email=eval@example.invalid commit --quiet -m init
cat > src/lib.rs <<'RUST'
pub struct Account {
    pub id: u64,
    pub is_admin: bool,
    pub is_blocked: bool,
    pub block_reason: Option<String>,
}

pub fn block_account(account: &mut Account, reason: String) {
    account.is_blocked = true;
    account.block_reason = Some(reason);
}

pub fn parse_account_id(raw: &str) -> Result<u64, String> {
    raw.parse::<u64>().map_err(|e| e.to_string())
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn test_parse_account_id() {
        assert!(parse_account_id("42").is_ok());
        assert!(parse_account_id("x").is_err());
    }
}
RUST

# git does not run inside the sandbox of an eval run, so the reviewer reads
# the same diff from a file. The file is untracked and stays out of the diff.
git diff > change.diff
