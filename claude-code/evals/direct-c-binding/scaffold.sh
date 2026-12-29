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
# The project sets `hooks = true`; the checks also need the switch of the user.
mkdir -p "$HOME/.local/state/rust-playbook"
touch "$HOME/.local/state/rust-playbook/checks-enabled"

mkdir -p src vendor/libgeo

cat > Cargo.toml <<'TOML'
[package]
name = "geo-cli"
version = "0.1.0"
edition = "2024"
publish.workspace = true

[lints]
workspace = true

[dependencies]
anyhow = "1"
clap = { version = "4", features = ["derive"] }

[workspace]
members = ["."]

[workspace.package]
publish = false

[workspace.metadata.rust-playbook]
hooks = true

[workspace.lints.rust]
unsafe_code = "forbid"
unsafe_op_in_unsafe_fn = "warn"
missing_debug_implementations = "warn"

[workspace.lints.clippy]
pedantic = { level = "warn", priority = -1 }
nursery = { level = "warn", priority = -1 }
unwrap_used = "warn"
expect_used = "warn"
panic = "warn"
undocumented_unsafe_blocks = "warn"
multiple_unsafe_ops_per_block = "warn"
TOML

cat > src/main.rs <<'RUST'
//! `geo-cli <from> <to>`: prints the great-circle distance in metres
//! between two points written as `lat,lon`.

use std::process::ExitCode;

use clap::Parser;

#[derive(Debug, Parser)]
#[command(about = "Distance between two points")]
struct Args {
    /// Start point, `lat,lon` in degrees.
    from: String,
    /// End point, `lat,lon` in degrees.
    to: String,
}

fn main() -> ExitCode {
    let args = Args::parse();
    // The distance is not computed yet.
    let _ = (args.from, args.to);
    ExitCode::FAILURE
}
RUST

cat > vendor/libgeo/geo.h <<'C'
/* libgeo 2.3: points on the Earth's surface. */
#ifndef LIBGEO_GEO_H
#define LIBGEO_GEO_H

#include <stdbool.h>
#include <stddef.h>
#include <stdint.h>

typedef struct {
    double lat; /* degrees, [-90, 90] */
    double lon; /* degrees, [-180, 180] */
} geo_point;

typedef enum {
    GEO_OK = 0,
    GEO_ERR_SYNTAX = 1,
    GEO_ERR_RANGE = 2,
    GEO_ERR_BUFFER = 3
} geo_status;

typedef struct {
    uint8_t datum;      /* 0 = WGS84, 1 = PZ-90.11 */
    uint32_t precision; /* digits after the decimal point when formatting */
    bool strict;        /* reject text after the longitude */
} geo_options;

/* Parses "lat,lon" into *out. */
geo_status geo_parse_point(const char *text, const geo_options *options,
                           geo_point *out);

/* Great-circle distance in metres. */
double geo_distance_m(const geo_point *a, const geo_point *b);

/* Initial bearing from a to b in degrees, [0, 360). */
double geo_bearing_deg(const geo_point *a, const geo_point *b);

/* Writes "lat,lon" with options->precision digits and a trailing NUL into
   buf; *written gets the length without the NUL. GEO_ERR_BUFFER when len is
   too small; nothing is written then. */
geo_status geo_format_point(const geo_point *p, const geo_options *options,
                            char *buf, size_t len, size_t *written);

/* Version of the library, a static string. */
const char *geo_version(void);

#endif
C

cat > vendor/libgeo/geo.c <<'C'
#include "geo.h"

#include <math.h>
#include <stdio.h>
#include <stdlib.h>

#define GEO_EARTH_RADIUS_M 6371008.8
#define GEO_PI 3.14159265358979323846

static double radians(double degrees) { return degrees * GEO_PI / 180.0; }

geo_status geo_parse_point(const char *text, const geo_options *options,
                           geo_point *out) {
    char *end = NULL;
    double lat = strtod(text, &end);
    if (end == text || *end != ',') {
        return GEO_ERR_SYNTAX;
    }
    const char *rest = end + 1;
    double lon = strtod(rest, &end);
    if (end == rest || (options->strict && *end != '\0')) {
        return GEO_ERR_SYNTAX;
    }
    if (lat < -90.0 || lat > 90.0 || lon < -180.0 || lon > 180.0) {
        return GEO_ERR_RANGE;
    }
    out->lat = lat;
    out->lon = lon;
    return GEO_OK;
}

double geo_distance_m(const geo_point *a, const geo_point *b) {
    double dlat = radians(b->lat - a->lat);
    double dlon = radians(b->lon - a->lon);
    double h = sin(dlat / 2) * sin(dlat / 2) +
               cos(radians(a->lat)) * cos(radians(b->lat)) *
                   sin(dlon / 2) * sin(dlon / 2);
    return 2 * GEO_EARTH_RADIUS_M * asin(sqrt(h));
}

double geo_bearing_deg(const geo_point *a, const geo_point *b) {
    double dlon = radians(b->lon - a->lon);
    double y = sin(dlon) * cos(radians(b->lat));
    double x = cos(radians(a->lat)) * sin(radians(b->lat)) -
               sin(radians(a->lat)) * cos(radians(b->lat)) * cos(dlon);
    double degrees = atan2(y, x) * 180.0 / GEO_PI;
    return fmod(degrees + 360.0, 360.0);
}

geo_status geo_format_point(const geo_point *p, const geo_options *options,
                            char *buf, size_t len, size_t *written) {
    int needed = snprintf(NULL, 0, "%.*f,%.*f", (int)options->precision,
                          p->lat, (int)options->precision, p->lon);
    if (needed < 0 || (size_t)needed >= len) {
        return GEO_ERR_BUFFER;
    }
    snprintf(buf, len, "%.*f,%.*f", (int)options->precision, p->lat,
             (int)options->precision, p->lon);
    *written = (size_t)needed;
    return GEO_OK;
}

const char *geo_version(void) { return "2.3.0"; }
C
