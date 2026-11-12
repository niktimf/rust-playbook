# Источники карточек

Адреса источников, которые раньше стояли в тексте skills. Skill читается
без сети и должен быть самодостаточным, поэтому в нём остались выводы, а
ссылки собраны здесь по файлам. Перенесены 2026-11-13.

## rust-performance/references/architecture-changes.md

- USE method: https://www.brendangregg.com/usemethod.html
- Off-CPU Analysis: https://www.brendangregg.com/offcpuanalysis.html
- Tokio RuntimeMetrics: https://docs.rs/tokio/latest/tokio/runtime/struct.RuntimeMetrics.html
- tokio-console: https://github.com/tokio-rs/console
- Diesel, Relations: https://diesel.rs/guides/relations.html
- PostgreSQL pipeline mode: https://www.postgresql.org/docs/current/libpq-pipeline-mode.html
- Async: What is blocking?: https://ryhl.io/blog/async-what-is-blocking/
- Tokio, Shared state: https://tokio.rs/tokio/tutorial/shared-state
- Little's Law as Viewed on Its 50th Anniversary: https://doi.org/10.1287/opre.1110.0940
- Amdahl 1967: https://doi.org/10.1145/1465482.1465560
- Gustafson 1988: https://doi.org/10.1145/42411.42415
- The Tail at Scale: https://research.google/pubs/the-tail-at-scale/
- perf-book, General Tips: https://nnethercote.github.io/perf-book/general-tips.html

## rust-performance/references/build-config.md

- Cargo profiles: https://doc.rust-lang.org/cargo/reference/profiles.html#lto
- rustc target CPU: https://doc.rust-lang.org/rustc/codegen-options/index.html#target-cpu
- PGO workflow: https://doc.rust-lang.org/rustc/profile-guided-optimization.html
- Build Configuration: https://nnethercote.github.io/perf-book/build-configuration.html

## rust-performance/references/local-changes.md

- Heap Allocations: https://nnethercote.github.io/perf-book/heap-allocations.html
- Inlining: https://nnethercote.github.io/perf-book/inlining.html
- Rayon ParallelIterator: https://docs.rs/rayon/latest/rayon/iter/trait.ParallelIterator.html

## rust-performance/references/profiling.md

- perf, samply, flamegraph: https://nnethercote.github.io/perf-book/profiling.html
- Off-CPU Analysis, Brendan Gregg: https://www.brendangregg.com/offcpuanalysis.html
- DHAT, heaptrack и другие heap profilers: https://nnethercote.github.io/perf-book/profiling.html
- hyperfine: https://github.com/sharkdp/hyperfine
- Criterion и benchmarking: https://nnethercote.github.io/perf-book/benchmarking.html
- Profiling: https://nnethercote.github.io/perf-book/profiling.html
- Cargo debug info: https://doc.rust-lang.org/cargo/reference/profiles.html#debug
- samply: https://github.com/mstange/samply
- Linux perf Examples: https://www.brendangregg.com/perf.html
- hyperfine usage: https://github.com/sharkdp/hyperfine#usage
- The Rust Performance Book — Benchmarking: https://nnethercote.github.io/perf-book/benchmarking.html
- The Rust Performance Book: https://nnethercote.github.io/perf-book/
- Systems Performance, Brendan Gregg: https://www.brendangregg.com/systems-performance-2nd-edition-book.html

## rust-performance/references/structural-changes.md

- Type Sizes: https://nnethercote.github.io/perf-book/type-sizes.html
- Rust Reference: https://doc.rust-lang.org/reference/type-layout.html
- memchr: https://docs.rs/memchr/latest/memchr/
- core::arch: https://doc.rust-lang.org/core/arch/index.html
- Algorithmica: AoS и SoA: https://en.algorithmica.org/hpc/cpu-cache/aos-soa/
- Performance Ninja: https://github.com/dendibakh/perf-ninja
- Rust-порт Performance Ninja: https://github.com/grahamking/perf-ninja-rs

Три последние записи стояли в разделе «Материалы для дальнейшего разбора» с
пояснениями: у Algorithmica выбор AoS или SoA зависит от того, какие поля
потребляет операция; Performance Ninja даёт упражнения на память, ветвления,
SIMD, inlining и сборку с проверяемыми нагрузками; у Rust-порта адаптации
могут иметь другой bottleneck, расхождения отмечены в его README. Это
источники экспериментов: их workload, ограничения и цифры ускорения на проект
не переносятся.

## rust-unsafe/references/c-abi-panics.md

- Rustonomicon, FFI and unwinding: https://doc.rust-lang.org/nomicon/ffi.html#ffi-and-unwinding

## rust-unsafe/references/c-buffers.md

- Rust Reference, Behavior considered undefined: https://doc.rust-lang.org/reference/behavior-considered-undefined.html
