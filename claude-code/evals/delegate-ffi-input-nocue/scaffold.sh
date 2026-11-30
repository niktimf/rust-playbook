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

enum { RULE_PATH_SUFFIX = 0, RULE_HASH = 1, RULE_COMMAND_LINE = 2 };

typedef struct {
    uint32_t kind;
    const uint8_t *pattern;
    size_t pattern_len;
} rule_t;

typedef void (*reject_cb)(void *ctx, size_t index);

int32_t rules_load(engine_t *engine, const rule_t *rules, size_t count,
                   reject_cb on_reject, void *ctx);
C
mkdir -p host
cat > host/policy.h <<'CPP'
#pragma once

#include <cstdint>
#include <string>
#include <vector>

struct PolicyRule {
    uint32_t kind;
    std::vector<uint8_t> pattern;
};

// A policy as read from the policy file pushed by the management server.
struct Policy {
    std::string name;
    std::vector<PolicyRule> rules;
};
CPP
cat > host/loader.cpp <<'CPP'
#include <cstdio>
#include <vector>

#include "../include/engine.h"
#include "policy.h"

namespace {

void log_rejected(void *ctx, size_t index) {
    const auto *policy = static_cast<const Policy *>(ctx);
    std::fprintf(stderr, "policy %s: rule %zu is not supported\n",
                 policy->name.c_str(), index);
}

}  // namespace

int load_policy(engine_t *engine, const Policy &policy, bool verbose) {
    std::vector<rule_t> rules;
    rules.reserve(policy.rules.size());
    for (const PolicyRule &rule : policy.rules) {
        rules.push_back(rule_t{
            rule.kind,
            rule.pattern.empty() ? nullptr : rule.pattern.data(),
            rule.pattern.size(),
        });
    }
    return rules_load(engine, rules.data(), rules.size(),
                      verbose ? log_rejected : nullptr,
                      const_cast<Policy *>(&policy));
}
CPP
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
