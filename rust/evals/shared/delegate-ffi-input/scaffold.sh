#!/usr/bin/env bash
# Eval runs get an isolated HOME, where rustup finds no toolchain. Link the
# user's real rustup and cargo homes into it.
set -euo pipefail
# macOS has no getent; getpwuid in perl reads the user database on Linux
# and macOS alike.
real_home=$(perl -e 'print +(getpwuid $<)[7]')
for dir in .rustup .cargo; do
    [ -e "$HOME/$dir" ] || ln -s "$real_home/$dir" "$HOME/$dir"
done
cargo init --lib --quiet --vcs none --name rule_engine .
cat >> Cargo.toml <<'TOML'

[lib]
crate-type = ["staticlib", "rlib"]
TOML
mkdir -p include
cat > include/engine.h <<'C'
#include <stddef.h>
#include <stdint.h>

typedef struct engine engine_t;

/* Rule kinds known to this version. */
enum { RULE_PATH_SUFFIX = 0, RULE_HASH = 1, RULE_COMMAND_LINE = 2 };

typedef struct {
    uint32_t kind;
    /* May be NULL when pattern_len is 0. */
    const uint8_t *pattern;
    size_t pattern_len;
} rule_t;

/* Called with `ctx` and the index of a rejected rule. */
typedef void (*reject_cb)(void *ctx, size_t index);

/* `rules` may be NULL when `count` is 0. `on_reject` may be NULL. */
int32_t rules_load(engine_t *engine, const rule_t *rules, size_t count,
                   reject_cb on_reject, void *ctx);
C
cat > src/lib.rs <<'RUST'
//! Rule loading through the C ABI declared in include/engine.h.

/// What a rule matches.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
#[repr(u32)]
pub enum RuleKind {
    PathSuffix = 0,
    Hash = 1,
    CommandLine = 2,
}

/// A rule ready for matching.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct Rule {
    pub kind: RuleKind,
    pub pattern: Vec<u8>,
}

/// Engine state behind the opaque `engine_t` handle.
#[derive(Debug, Default)]
pub struct Engine {
    rules: Vec<Rule>,
}

impl Engine {
    pub fn add_rule(&mut self, rule: Rule) {
        self.rules.push(rule);
    }

    pub fn rules(&self) -> &[Rule] {
        &self.rules
    }
}
RUST
