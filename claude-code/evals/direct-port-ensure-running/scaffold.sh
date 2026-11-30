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

mkdir -p src legacy

cat > Cargo.toml <<'TOML'
[package]
name = "measure"
version = "0.1.0"
edition = "2024"
publish = false
TOML

cat > src/lib.rs <<'RUST'
//! Measurement library, ported from the C++ sources in `legacy/`.

pub mod meter;
RUST

cat > src/meter.rs <<'RUST'
//! Port of `legacy/meter.hpp` and `legacy/meter.cpp`.
RUST

cat > legacy/meter.hpp <<'CPP'
#pragma once

#include <cstddef>
#include <string>
#include <vector>

// Collects the values of one measurement session. A meter is started,
// receives values, and is stopped; it can be started again later, which
// begins a new session.
class Meter {
public:
    explicit Meter(std::string name);

    void start();
    void stop();

    void record(double value);
    double average() const;
    std::size_t count() const;

private:
    void ensureRunning() const;

    std::string name_;
    bool running_ = false;
    std::vector<double> values_;
};
CPP

cat > legacy/meter.cpp <<'CPP'
#include "meter.hpp"

#include <numeric>
#include <stdexcept>
#include <utility>

Meter::Meter(std::string name) : name_(std::move(name)) {}

void Meter::ensureRunning() const {
    if (!running_) {
        throw std::logic_error("meter " + name_ + " is not running");
    }
}

void Meter::start() {
    if (running_) {
        throw std::logic_error("meter " + name_ + " is already running");
    }
    values_.clear();
    running_ = true;
}

void Meter::stop() {
    ensureRunning();
    running_ = false;
}

void Meter::record(double value) {
    ensureRunning();
    values_.push_back(value);
}

double Meter::average() const {
    ensureRunning();
    if (values_.empty()) {
        throw std::domain_error("meter " + name_ + " has no values");
    }
    return std::accumulate(values_.begin(), values_.end(), 0.0) /
           static_cast<double>(values_.size());
}

std::size_t Meter::count() const {
    ensureRunning();
    return values_.size();
}
CPP

cargo generate-lockfile --offline > /dev/null 2>&1 || true
