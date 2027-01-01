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

Карточка «Пороги clippy о размере значений» (2026-11-26): значения по
умолчанию и смысл порогов взяты из `cargo clippy --explain` clippy
0.1.100; у `large_enum_variant` сам clippy советует мерить, потому что
lint не знает доли вариантов.
- https://rust-lang.github.io/rust-clippy/master/index.html#result_large_err
- https://rust-lang.github.io/rust-clippy/master/index.html#large_futures
- https://rust-lang.github.io/rust-clippy/master/index.html#large_enum_variant
- https://rust-lang.github.io/rust-clippy/master/index.html#large_types_passed_by_value
- https://rust-lang.github.io/rust-clippy/master/index.html#large_stack_frames
- https://doc.rust-lang.org/clippy/configuration.html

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

## rust-application-architecture/references/runtime.md

Карточка «Шарды и счётчики потоков на разных кеш-линиях» (2026-11-21):

- crossbeam-utils, `CachePadded`: 128 байт на x86_64, aarch64 и powerpc64,
  32, 16, 256 или 64 на других target; комментарий объясняет 128 тем, что
  пространственный префетчер Intel со времён Sandy Bridge тянет линии
  парами: https://github.com/crossbeam-rs/crossbeam/blob/master/crossbeam-utils/src/cache_padded.rs
- tokio, своя копия того же типа с тем же выбором:
  https://github.com/tokio-rs/tokio/blob/master/tokio/src/util/cacheline.rs
- dashmap хранит шарды как `Box<[CachePadded<RwLock<HashMap<K, V>>>]>`:
  https://github.com/xacrimon/dashmap/blob/master/src/lib.rs
- Happy CPU for Rustaceans, глава 5: пример `Vec<AtomicU64>` по счётчику на
  поток, true sharing, цена padding по памяти, поиск через `perf c2c`.
  Книга выравнивает на 64 байта; на i5-11300H разницы между 64 и 128 в
  замере нет. Конспект — [materials/happy-cpu-book.md](materials/happy-cpu-book.md).
- `perf c2c`: https://github.com/torvalds/linux/blob/master/tools/perf/Documentation/perf-c2c.txt
- Замер для «Почему» и baseline — §8 спеки, пункт 8.

Карточка «Данные потока на многосокетном сервере» (2026-11-21):

- Linux, NUMA Memory Policy: политика по умолчанию — local allocation,
  «the node containing the cpu where the allocation takes place»:
  https://docs.kernel.org/admin-guide/mm/numa_memory_policy.html
- Linux, numastat: счётчики считают выделения страниц, а не обращения:
  https://docs.kernel.org/admin-guide/numastat.html
- Linux, sysctl `numa_balancing`: переносит страницы к потоку, который к ним
  обращается; «If the target workload is already bound to NUMA nodes then
  this feature should be disabled»:
  https://docs.kernel.org/admin-guide/sysctl/kernel.html#numa-balancing
- `core_affinity`: https://crates.io/crates/core_affinity
- Happy CPU for Rustaceans, глава 7: first touch, привязка потоков,
  `numactl --interleave` и процесс на узел. Пример книги с
  `vec![0u64; n]` неверен: нулевой буфер не получает страниц до первой
  записи (замер RSS в §8 спеки, пункт 8), а её «параллельная
  инициализация» идёт в главном потоке. Описание `numastat` в книге
  расходится с документацией ядра.

Карточка «Таблица на гигабайты в памяти» (2026-11-21):

- Linux, Transparent Hugepage Support: режимы `always`, `madvise`,
  `never`; приложениям, которым huge pages выгодны, советует
  `madvise(MADV_HUGEPAGE)` на критичных областях:
  https://docs.kernel.org/admin-guide/mm/transhuge.html
- glibc, Memory Allocation Tunables, `glibc.malloc.hugetlb`: `1` включает
  `madvise` с `MADV_HUGEPAGE` после выделения через `mmap`, `2` —
  `MAP_HUGETLB`; tunables не входят в стабильный ABI:
  https://sourceware.org/glibc/manual/latest/html_node/Memory-Allocation-Tunables.html
- memmap2, `MmapMut::map_anon` и `Advice::HugePage`:
  https://docs.rs/memmap2/latest/memmap2/enum.Advice.html
- Happy CPU for Rustaceans, глава 6: huge pages, режимы THP, прогрев
  страниц. Оценки «больше ~6 МБ активной памяти уже упирается в TLB» и
  промахи TLB на каждой странице последовательного скана не взяты.

## rust-project-tooling/SKILL.md

Сверка cargo-nextest 0.9.152 от 2026-11-24. Карточка «Cargo-nextest» перенесена
сюда из `rust-testing/references/tooling.md`.

- Документация nextest. `cargo test` запускает тестовые бинарники по очереди,
  поэтому медленный тест одного бинарника задерживает запуск остальных.
  Nextest запускает каждый тест в отдельном процессе параллельно. Замеры на
  девяти проектах дали ускорение от 1.37 до 3.38 раза без учёта сборки, и
  выигрыш растёт с размером workspace.
  https://nexte.st/docs/design/how-it-works/
  https://nexte.st/docs/design/why-process-per-test/
  https://nexte.st/docs/benchmarks/
- Без `terminate-after` зависший тест только помечается SLOW через 60 с.
  https://nexte.st/docs/features/slow-tests/
- Doctests nextest не запускает, их запускают отдельным шагом
  `cargo test --doc`.
  https://nexte.st/docs/running/
- Для CI документация советует профиль с `fail-fast = false`, nextest в
  GitHub Actions ставится через `taiki-e/install-action`.
  https://nexte.st/docs/configuration/
  https://nexte.st/docs/installation/pre-built-binaries/
- Практикум Луки Пальмиери: под `cargo test` тесты одного бинарника делят
  память и текущий каталог процесса.
  https://rust-exercises.com/advanced-testing/04_interlude/00_testing_infrastructure.html

## rust-testing/references/tooling.md

Сверка `rstest` 0.29.0 от 2026-11-25.

- Документация rstest: `#[files("glob")]` создаёт тест на каждый файл,
  подходящий под шаблон, путь считается от корня крейта, файлы с точкой в
  начале имени пропускаются. При изменении каталога документация советует
  `build.rs` с `cargo::rerun-if-changed`. Опыт на rstest 0.28 подтвердил:
  новый файл без пересборки в тесты не попал.
  https://docs.rs/rstest/latest/rstest/attr.rstest.html

Сверка `insta` 1.49.0 от 2026-11-22.

- `glob!` (feature `glob`): файлы находятся при запуске, расхождения
  снимков внутри `glob!` откладываются до конца и выводятся все,
  `INSTA_GLOB_FAIL_FAST=1` это выключает. Путь считается от файла теста,
  родительский каталог в двухаргументной форме не поддерживается. Опыт
  2026-11-25 на insta 1.49.0 подтвердил все три пункта; из `tests/it/`
  работает `glob!("..", "inputs/*.conf", ...)`.
  https://docs.rs/insta/latest/insta/macro.glob.html
  https://insta.rs/docs/advanced/

- Практикум Luca Palmieri о хранении снимков. Короткий inline-снимок виден
  рядом с проверкой, длинный выносят в `.snap` для читаемости теста.
  https://rust-exercises.com/advanced-testing/02_snapshots/02_storage_location.html
- Руководство Insta. Для снимков `serde::Serialize` feature `redactions`
  заменяет значения по селектору, в том числе позволяет проверить поле
  в `dynamic_redaction` до замены. `sorted_redaction` сортирует коллекцию,
  поэтому годится для результата без гарантии порядка.
  https://insta.rs/docs/redactions/
- Руководство Insta. Feature `filters` применяет регулярные выражения к
  текстовому снимку. Широкая замена может скрыть значимые части вывода.
  https://insta.rs/docs/filters/
- Руководство Insta. `cargo insta review` показывает diff до принятия.
  В CI `INSTA_UPDATE=no` запускает сравнение без записи снимков.
  https://insta.rs/docs/quickstart/

Сверка `tempfile` 3.27.0 от 2026-11-22.

- Практикум Луки Пальмиери. `NamedTempFile` даёт путь к одному файлу,
  `TempDir` позволяет собрать несколько файлов с нужными относительными
  путями. Код библиотеки может принимать корневой путь явно. Разбор через
  `BufRead` проверяется в памяти, ошибки открытия — на файловой границе.
  https://rust-exercises.com/advanced-testing/05_filesystem_isolation/02_tempfile.html
  https://rust-exercises.com/advanced-testing/05_filesystem_isolation/03_tempdir.html
- Документация `tempfile`. Объект владеет очисткой через `Drop`. При передаче
  `TempDir` по значению в `Command::current_dir` guard может уничтожиться до
  запуска процесса. Передавай `dir.path()` и храни `dir` до завершения команды.
  https://docs.rs/tempfile/3.27.0/tempfile/#early-drop-pitfall
- Документация Rust. `Command::current_dir` задаёт каталог дочерней команде.
  `std::env::set_current_dir` меняет общий рабочий каталог тестового процесса.
  https://doc.rust-lang.org/stable/std/process/struct.Command.html#method.current_dir
  https://doc.rust-lang.org/stable/std/env/fn.set_current_dir.html

Сверка `wiremock` 0.6.5 от 2026-11-22.

- Практикум Луки Пальмиери направляет настоящий HTTP-адаптер в локальный
  сервер. Контракт реального внешнего API остаётся источником ожидаемых
  запросов и ответов, их соответствие надо поддерживать.
  https://rust-exercises.com/advanced-testing/07_http_mocking/00_intro.html
- `expect(n)` считает совпадения с конкретной подменой. `up_to_n_times`
  ограничивает число ответов подмены. При проверке общего числа запросов
  `received_requests()` возвращает весь журнал, включая запросы, которым
  сервер ответил `404` из-за отсутствия подходящей подмены.
  https://docs.rs/wiremock/0.6.5/wiremock/struct.Mock.html#method.expect
  https://docs.rs/wiremock/0.6.5/wiremock/struct.Mock.html#method.up_to_n_times
  https://docs.rs/wiremock/0.6.5/wiremock/struct.MockServer.html#method.received_requests
- При разборе запроса с URI без authority Wiremock добавляет
  `http://localhost` для построения `Request::url`. Сравнивай путь через
  `path(...)` или `url.path()`, query отдельно. Фактический адрес слушателя
  доступен через `MockServer::uri()`.
  https://docs.rs/wiremock/0.6.5/src/wiremock/request.rs.html#51-58
  https://docs.rs/wiremock/0.6.5/wiremock/struct.MockServer.html#method.uri
- `MockServer::start()` выделяет свободный порт. При `mount_as_scoped` или
  `register_as_scoped` подмена действует до уничтожения `MockGuard`. Это
  подходит для временной подмены внутри отдельного этапа теста.
  https://docs.rs/wiremock/0.6.5/wiremock/struct.MockServer.html#method.start
  https://rust-exercises.com/advanced-testing/07_http_mocking/03_checkpoints.html

## rust-testing/references/test-doubles.md

Сверка главы о моках от 2026-11-22.

- Практикум Луки Пальмиери использует `mockall` для генерации реализации
  trait и ограничивает ожидания о числе вызовов случаями, где они сами
  выражают проверяемое поведение, например политику повторов.
  https://rust-exercises.com/advanced-testing/03_mocks/02_mockall.html
- Документация `mockall` 0.15.0. `times` задаёт число вызовов,
  `Sequence` связывает ожидания в порядке вызовов. `checkpoint()` сразу
  проверяет ожидания и очищает их. Это позволяет отделить подготовку от
  действия, когда обе части используют одну подмену.
  https://docs.rs/mockall/0.15.0/mockall/#user-guide
  https://rust-exercises.com/advanced-testing/03_mocks/04_checkpoints.html

## rust-testing/references/integration-tests.md

Сверка изоляции PostgreSQL-тестов от 2026-11-22.

- Практикум Луки Пальмиери рекомендует отдельную логическую базу на тест
  на одном сервере. Rollback-обёртка привязывает операции к одному соединению
  и меняет поведение внутренних транзакций.
  https://rust-exercises.com/advanced-testing/06_database_isolation/00_intro.html
- Документация SQLx 0.8.6. `#[sqlx::test]` с параметром `PgPool` создаёт базу,
  применяет `migrations/` из корня крейта и передаёт пул. База успешного
  теста удаляется, база упавшего остаётся для диагностики.
  https://docs.rs/sqlx/0.8.6/sqlx/attr.test.html
- Код SQLx создаёт `_sqlx_test` в базе из `DATABASE_URL` и ведёт в ней
  список тестовых баз. PostgreSQL различает атрибут роли `CREATEDB` и
  привилегию `CREATE` на базе, разрешающую создать схему.
  https://github.com/transact-rs/sqlx/blob/v0.8.6/sqlx-postgres/src/testing/mod.rs
  https://www.postgresql.org/docs/18/sql-createdatabase.html
  https://www.postgresql.org/docs/18/sql-createschema.html

Сверка раскладки integration tests от 2026-11-25.

- Cargo Book: каждый файл в `tests/` собирается в отдельный бинарник,
  `cargo test` запускает их по очереди. При большом числе integration tests
  книга советует один integration test с модулями.
  https://doc.rust-lang.org/cargo/reference/cargo-targets.html#integration-tests
- Статья matklad «Delete Cargo Integration Tests» (2021). После объединения
  тестов Cargo в один бинарник сборка тестов стала быстрее в 3 раза,
  артефакты на диске меньше в 5 раз. Раскладка `tests/it/main.rs` с
  модулями.
  https://matklad.github.io/2021/02/27/delete-cargo-integration-tests.html
- Практикум Луки Пальмиери: под `cargo test` тесты одного бинарника делят
  текущий каталог процесса.
  https://rust-exercises.com/advanced-testing/04_interlude/00_testing_infrastructure.html

## rust-unsafe/references/c-abi-panics.md

- Rustonomicon, FFI and unwinding: https://doc.rust-lang.org/nomicon/ffi.html#ffi-and-unwinding
- syn-inline-mod 0.7.0 (MIT), карточка «Тест полноты обёрток»: собирает
  модули от корневого файла и сохраняет их атрибуты, ошибки вложенных
  модулей отдаёт `InliningResult::errors()`:
  https://docs.rs/syn-inline-mod/0.7.0
- `#[cfg_attr(.., path = "..")]` он не разбирает:
  https://github.com/TedDriggs/syn-inline-mod/issues/3
- Модули внутри макросов он не видит: проверено по исходникам 0.7.0 и
  пробой на эталоне 2026-12-22, поэтому карточка требует сверки со
  списком файлов.

## rust-unsafe/references/c-host-callbacks.md

- GLib, Memory management of sources: destroy-notify «is called when the
  source is finalized», и это «guaranteed to be after it is invoked for the
  final time»:
  https://docs.gtk.org/glib/main-loop.html#memory-management-of-sources
- GLib, `g_idle_add_full`, параметр `notify`: «Function to call when the
  idle is removed»: https://docs.gtk.org/glib/func.idle_add_full.html
- SQLite, повторная регистрация hook заменяет прежний: «Any callback set by
  a previous call to this function for the same database connection is
  overridden»: https://www.sqlite.org/c3ref/update_hook.html
- OpenSSL, повторный вызов «will clear whatever was set by the previous
  call»: https://docs.openssl.org/3.0/man3/OSSL_trace_set_channel/
- Остальные источники и baseline — в
  [rust-unsafe-host-callbacks.md](rust-unsafe-host-callbacks.md) и §8
  спеки, пункт 2.

## rust-unsafe/references/c-header.md

- bindgen, руководство: генерация в `build.rs` в `OUT_DIR` и
  `#![allow(non_upper_case_globals)]`, `non_camel_case_types`,
  `non_snake_case` вокруг привязок; allowlist («only generate bindings to
  types, functions, and global variables that match the allowlisting
  rules, or are transitively used»); `-- --target=` для другой цели:
  https://rust-lang.github.io/rust-bindgen/tutorial-3.html
  https://rust-lang.github.io/rust-bindgen/tutorial-4.html
  https://rust-lang.github.io/rust-bindgen/allowlisting.html
  https://rust-lang.github.io/rust-bindgen/faq.html
- Effective Rust, рекомендация 35: bindgen вызывается вручную или из
  `build.rs`; файл в репозитории позволяет CI упасть, «if a freshly
  generated file doesn't match the checked-in version»; для C++ — `cxx`:
  https://www.lurklurk.org/effective-rust/bindgen.html
- Проба 2026-12-09 на bindgen-cli 0.73.2, clippy 0.1.100, cargo-playbook
  0.2.0 и шаблонах плейбука, заголовок с функциями, `enum`, `#define`,
  структурой и callback-ом: на вывод сработали `unreachable_pub`,
  `arbitrary_source_item_ordering`, `non_upper_case_globals`, `dead_code`,
  `unsafe_code` (блоки `unsafe extern`) и `allow_attributes_without_reason`
  (атрибут bindgen у проверок размеров); `cargo playbook` — `file-api`
  (9 видимых элементов при лимите 5); `cargo fmt --check` с
  `rustfmt.toml` шаблона — расхождение. С атрибутом на `mod bindings;`,
  `--raw-line` с пометкой и `--rustfmt-configuration-file` все три
  проверки чистые. Проверки размеров в выводе — `const _: () = { ... }`.

## rust-unsafe/references/c-buffers.md

- Rust Reference, Behavior considered undefined: https://doc.rust-lang.org/reference/behavior-considered-undefined.html

## notes/materials/async-book.md

Дата чтения и сверки: 2026-11-13. Краткий справочный пересказ для человека,
как [конспект Хорикова](materials/khorikov-unit-testing.md). Новые карточки
и правила не добавлялись,
baseline и eval не запускались.

Прочитана [полная версия Async Book](https://rust-lang.github.io/async-book/print.html):
новая часть Guide, Reference и сохранённые Old chapters, включая итоговый
HTTP-сервер. На момент чтения книга переписывается; многие новые главы
содержат только план. Основные места для проверки выводов:

- [Введение](https://rust-lang.github.io/async-book/index.html) — применимость
  async к большому числу ожиданий I/O; выигрыша на CPU-bound работе не обещает.
- [Async and await](https://rust-lang.github.io/async-book/part-guide/async-await.html),
  [More async/await topics](https://rust-lang.github.io/async-book/part-guide/more-async-await.html)
  — ленивость, последовательный await, spawn, владение и отмена.
- [The Future Trait](https://rust-lang.github.io/async-book/02_execution/02_future.html),
  [Task Wakeups with Waker](https://rust-lang.github.io/async-book/02_execution/03_wakeups.html),
  [Pinning](https://rust-lang.github.io/async-book/part-reference/pinning.html)
  — poll, уведомления и закрепление адреса.
- [Composing futures concurrently](https://rust-lang.github.io/async-book/part-guide/concurrency-primitives.html),
  [Iteration and Concurrency](https://rust-lang.github.io/async-book/05_streams/02_iteration_and_concurrency.html)
  — join/select, динамические наборы futures и конкурентная обработка потока.
- [IO and issues with blocking](https://rust-lang.github.io/async-book/part-guide/io.html),
  [Structured Concurrency](https://rust-lang.github.io/async-book/part-reference/structured.html),
  [The Async Ecosystem](https://rust-lang.github.io/async-book/08_ecosystem/00_chapter.html)
  — блокирующая работа, lifecycle задач и совместимость runtime.

Детали сверены по первичным API-источникам:

- [std::future::Future](https://doc.rust-lang.org/std/future/trait.Future.html),
  [std::pin](https://doc.rust-lang.org/std/pin/index.html) — контракт poll и Pin.
- [Tokio Spawning](https://tokio.rs/tokio/tutorial/spawning),
  [JoinHandle](https://docs.rs/tokio/latest/tokio/task/struct.JoinHandle.html),
  [spawn_blocking](https://docs.rs/tokio/latest/tokio/task/fn.spawn_blocking.html)
  — Send + 'static, отсоединение задачи при drop handle и пределы abort.
- [Tokio select!](https://docs.rs/tokio/latest/tokio/macro.select.html),
  [try_join!](https://docs.rs/tokio/latest/tokio/macro.try_join.html),
  [futures select!](https://docs.rs/futures/latest/futures/macro.select.html)
  — время завершения, отмена, различия макросов. Таблица в конспекте относится
  к Tokio; требование FusedFuture из futures::select! на Tokio не переносится.
- [StreamExt::for_each_concurrent](https://docs.rs/futures/latest/futures/stream/trait.StreamExt.html#method.for_each_concurrent),
  [FuturesUnordered](https://docs.rs/futures/latest/futures/stream/struct.FuturesUnordered.html)
  — ограничение конкурентности и набор futures, который сам требует polling.

Устаревшие утверждения не перенесены: старая глава async-in-traits отрицает
stable-поддержку, но [async fn в traits доступны с Rust 1.75](https://blog.rust-lang.org/2023/12/21/async-fn-rpit-in-traits/);
новый план ещё называет async closures будущей возможностью, хотя они
[стабилизированы в Rust 1.85](https://blog.rust-lang.org/2025/02/20/Rust-1.85.0/).
Ограничения dyn dispatch проверены по
[Rust Reference](https://doc.rust-lang.org/reference/items/traits.html#dyn-compatibility).
Рекомендация книги предпочитать spawn и её численные иллюстрации fairness
не превращены в универсальное правило. Пример сервера с неограниченной
конкурентностью не принят за production-образец; соответствующие карточки
уже есть в
[runtime.md](../skills/rust-application-architecture/references/runtime.md).

## notes/materials/rust-telemetry-workshop.md (пункт 8, 2026-11-30)

Сверка конспекта с карточками, итог и вопросы автору — §8 спеки, пункт 8.
Карточек не добавлено. Источники проверены 2026-11-30:

- tracing 0.1.44, `Span::record` и `Span::follows_from`:
  https://docs.rs/tracing/0.1.44/tracing/struct.Span.html
- tracing 0.1.44, связи span-ов и закрытие:
  https://docs.rs/tracing/0.1.44/tracing/span/index.html
- tracing-subscriber 0.3.23, ссылка span-а на родителя:
  https://docs.rs/tracing-subscriber/0.3.23/src/tracing_subscriber/registry/sharded.rs.html
- tracing-subscriber 0.3.23, JSON-формат без `record_error`:
  https://docs.rs/tracing-subscriber/0.3.23/src/tracing_subscriber/fmt/format/json.rs.html
- tracing-subscriber 0.3.23, `LogTracer` в `init`:
  https://docs.rs/tracing-subscriber/0.3.23/src/tracing_subscriber/util.rs.html
- tracing-core 0.1.36, `Visit::record_error` по умолчанию:
  https://docs.rs/tracing-core/0.1.36/src/tracing_core/field.rs.html
- tracing-opentelemetry 0.34.0, `record_error`, `on_exit`, `on_close`,
  `on_follows_from`:
  https://docs.rs/tracing-opentelemetry/0.34.0/src/tracing_opentelemetry/layer.rs.html
- opentelemetry_sdk 0.33.1, сброс при `shutdown` и пример с явным вызовом:
  https://docs.rs/opentelemetry_sdk/0.33.1/opentelemetry_sdk/trace/struct.SdkTracerProvider.html
- tower-http 0.7.1, `TraceLayer`, уровни по умолчанию и пример с
  `field::Empty`:
  https://docs.rs/tower-http/0.7.1/tower_http/trace/index.html
- anyhow 1.0.105, `{:#}` и `{:?}` с цепочкой:
  https://docs.rs/anyhow/1.0.105/anyhow/struct.Error.html
- Практикум целиком и решение `02_failures/01_error_trait`:
  https://rust-exercises.com/telemetry/print.html
  https://github.com/mainmatter/rust-telemetry-workshop/blob/cff3a0164699d509083b9e366ad156b80e4ee43a/exercises/02_failures/01_error_trait/src/lib.rs

## notes/materials/rust-performance-book.md (пункт 8, 2026-11-30)

Сверка конспекта с карточками, итог и вопросы автору — §8 спеки, пункт 8.
Карточек не добавлено. Источники проверены 2026-11-30:

- The Rust Performance Book, исходники на коммите конспекта:
  https://github.com/nnethercote/perf-book/tree/bc7cb0d1bca9561dda9effd0f3d86112eab3e948/src
- Criterion.rs FAQ, «How Should I Run Criterion.rs Benchmarks In A CI
  Pipeline?»: https://bheisler.github.io/criterion.rs/book/faq.html
- D. G. Reichelt, R. Jung, A. van Hoorn, «Overhead Measurement Noise in
  Different Runtime Environments», 2024: https://arxiv.org/abs/2411.05491
- CodSpeed о разбросе на GitHub-hosted runner-ах (данные вендора, только
  для сведения): https://codspeed.io/blog/benchmarks-in-ci-without-noise
- Gungraun 0.20.1, crate и `Callgrind::soft_limits`:
  https://docs.rs/gungraun/0.20.1/gungraun/
  https://docs.rs/gungraun/0.20.1/gungraun/struct.Callgrind.html
- Gungraun guide: флаги baseline, установка в CI, требования:
  https://gungraun.github.io/gungraun/latest/html/cli_and_env/basics.html
  https://gungraun.github.io/gungraun/latest/html/installation/ci.html
  https://gungraun.github.io/gungraun/latest/html/installation/prerequisites.html
- std 1.100, `HashMap` и защита от HashDoS:
  https://doc.rust-lang.org/std/collections/struct.HashMap.html
- foldhash 0.2.0: https://docs.rs/foldhash/0.2.0/foldhash/
- rustc-hash 2.1.3: https://docs.rs/rustc-hash/2.1.3/rustc_hash/
- ahash 0.8.15: https://docs.rs/ahash/0.8.15/ahash/
- hashbrown 0.17.2, feature `default-hasher`:
  https://docs.rs/crate/hashbrown/0.17.2/features
- tikv-jemalloc-sys 0.7.1, README (`JEMALLOC_SYS_WITH_MALLOC_CONF`,
  префикс `_rjem_`): https://docs.rs/crate/tikv-jemalloc-sys/0.7.1
- Cargo Book, Profiles (`debug`, `split-debuginfo`):
  https://doc.rust-lang.org/cargo/reference/profiles.html
- Kobzol, «Disable debuginfo to improve Rust compile times», 2025:
  https://kobzol.github.io/rust/rustc/2025/05/20/disable-debuginfo-to-improve-rust-compile-times.html
- Clippy, группы lint-ов (`assigning_clones`, `format_push_string`,
  `or_fun_call`, `needless_collect`):
  https://rust-lang.github.io/rust-clippy/stable/index.html
- tracing 0.1.44, проверено своим замером (выражения полей выключенного
  события не вычисляются): https://docs.rs/tracing/0.1.44/tracing/

## notes/materials/rust-design-patterns.md (пункт 8, 2026-12-01)

Сверка конспекта с карточками, итог и вопросы автору — §8 спеки, пункт 8;
признаки для пункта 9 — там же, пункт 9. Карточек не добавлено. Источники
проверены 2026-12-01:

- Rust Design Patterns, исходники на коммите конспекта:
  https://github.com/rust-unofficial/patterns/tree/36fdd17cdebfffd7af94479a4caa9375e40bde80/src
- Rust Book (std 1.100.1), гл. 18.2: enum для набора типов, известного при
  компиляции, trait-объекты для набора, который расширяет пользователь:
  https://doc.rust-lang.org/book/ch18-02-trait-objects.html
- Rust API Guidelines, C-DEREF («String is a smart pointer to str») и
  C-CTOR: https://rust-lang.github.io/api-guidelines/predictability.html
- Rust API Guidelines, C-BUILDER (non-consuming builder предпочтителен,
  consuming — когда завершающему методу нужно владение):
  https://rust-lang.github.io/api-guidelines/type-safety.html#c-builder
- std 1.100.1, `mem::take`: https://doc.rust-lang.org/std/mem/fn.take.html
- std 1.100.1, `FromUtf8Error::into_bytes` («so that a copy of the bytes
  does not need to be made»):
  https://doc.rust-lang.org/std/string/struct.FromUtf8Error.html#method.into_bytes
- std 1.100.1, `TrySendError::Full(T)`:
  https://doc.rust-lang.org/std/sync/mpsc/enum.TrySendError.html
- Clippy 0.1.100, lint-ы `ptr_arg`, `borrowed_box`,
  `mem_replace_with_default`, `mem_replace_option_with_none`,
  `new_without_default`, `derivable_impls`, `field_reassign_with_default`,
  `return_self_not_must_use`, `manual_non_exhaustive`, `clone_on_ref_ptr`,
  `format_push_string`, `iter_over_hash_type`, `redundant_clone`,
  `clone_on_copy`: https://rust-lang.github.io/rust-clippy/stable/index.html
- rustc 1.100.1, `dangling_pointers_from_temporaries` и `CString::new` с
  NUL на конце: проверено своим примером.
- assert2 0.4.1, «Capturing variables» (`assert!(let ..)` делает
  переменные образца доступными дальше): https://docs.rs/assert2/0.4.1/assert2/

## notes/materials/effective-rust.md (пункт 8, 2026-12-01)

Сверка конспекта с карточками, итог и вопросы автору — §8 спеки, пункт 8;
признаки для пункта 9 — там же, пункт 9. Карточек не добавлено. Источники
проверены 2026-12-01:

- Effective Rust, полная версия:
  https://www.lurklurk.org/effective-rust/print.html
- Effective Rust, рекомендация 9, раздел «When Explicit Is Better»:
  https://www.lurklurk.org/effective-rust/iterators.html
- Effective Rust, рекомендация 7, поглощающий и `&mut`-builder:
  https://www.lurklurk.org/effective-rust/builders.html
- Effective Rust, рекомендация 17, «Put data structures that must be kept
  consistent with each other under a single lock»:
  https://www.lurklurk.org/effective-rust/deadlock.html
- Effective Rust, рекомендация 35, bindgen и крейт `xyzzy-sys`:
  https://www.lurklurk.org/effective-rust/bindgen.html
- Effective Rust, рекомендация 32, шаги CI:
  https://www.lurklurk.org/effective-rust/ci.html
- Effective Rust, рекомендация 12, когда trait object:
  https://www.lurklurk.org/effective-rust/generics.html
- Effective Rust, рекомендация 5, `Into` в trait bound:
  https://www.lurklurk.org/effective-rust/casts.html
- Rust release notes (локальные docs 1.100.1): 1.81 — «Abort on
  uncaught panics in extern "C" functions», `core::error` стабилен; 1.86 —
  upcasting trait object к supertrait:
  https://doc.rust-lang.org/stable/releases.html
- std, `String::from_utf8_unchecked` (`unsafe`, невалидный UTF-8 —
  проблема памяти, а не паника):
  https://doc.rust-lang.org/std/string/struct.String.html#method.from_utf8_unchecked
- bindgen 0.73.2 (crates.io, 2026-11-12); требования (libclang, Clang 9
  и новее) и `build.rs`:
  https://rust-lang.github.io/rust-bindgen/requirements.html
  https://rust-lang.github.io/rust-bindgen/tutorial-3.html
- reqwest 0.12.28, `RequestBuilder::query`; пропуск пары с `None`
  проверен своим примером:
  https://docs.rs/reqwest/0.12.28/reqwest/struct.RequestBuilder.html#method.query
- Clippy, lint-ы из пробы (`manual_map`, `option_if_let_else`,
  `question_mark`, `map_unwrap_or`, `cast_possible_truncation`,
  `cast_sign_loss`, `cast_lossless`, `from_over_into`,
  `needless_range_loop`, `derived_hash_with_manual_eq`,
  `derive_partial_eq_without_eq`, `let_underscore_must_use`,
  `unused_result_ok`, `unwrap_used`, `wildcard_imports`, `enum_glob_use`,
  `needless_lifetimes`, `missing_panics_doc`):
  https://rust-lang.github.io/rust-clippy/stable/index.html

## notes/materials/high-assurance-rust.md (пункт 8, 2026-12-01)

Сверка конспекта с карточками, итог и вопросы автору — §8 спеки, пункт 8;
признаки для пункта 9 — там же, пункт 9. Карточек не добавлено. Источники
проверены 2026-12-01:

- High Assurance Rust, v0.4.3-alpha, снимок исходников конспекта:
  https://github.com/tnballo/high-assurance-rust/tree/bd59fb1562affebb88c2d24f34a4b5d930ad3fa0
- Тестовые векторы как «ground truth» (RC4, глава 2):
  https://highassurance.rs/chp2/dynamic_assurance_3.html
- Три подхода к ошибкам и паника на индексе:
  https://highassurance.rs/chp3/rust_6_error.html
- Стек и рекурсия, MISRA 17.2:
  https://highassurance.rs/chp4/assure_stack_1.html
- `BTreeMap::get` с `Borrow<Q>` и `?Sized`:
  https://highassurance.rs/chp7/traits.html
- Тип nonce без `Copy` и `Clone`:
  https://highassurance.rs/chp14/tactical_trust_1.html
- Модель угроз, replay attack:
  https://highassurance.rs/chp2/limits.html
- Статическая линковка:
  https://highassurance.rs/chp2/operational_assurance_2.html
- Differential fuzzing и минимизация (`cargo fuzz tmin`):
  https://tiemoko.com/blog/diff-fuzz/
- Rust Reference, `must_use` («Using `let` or `_ =` with a pattern of `_`
  when a must-used value is purposely discarded is idiomatic»):
  https://doc.rust-lang.org/reference/attributes/diagnostics.html#the-must_use-attribute
- Tokio tutorial, Channels (`// Ignore errors`, `let _ = resp.send(res);`):
  https://tokio.rs/tokio/tutorial/channels
- Clippy 0.1.100, lint-ы пробы (`let_underscore_must_use`,
  `let_underscore_untyped`, `unused_result_ok`, `equatable_if_let`,
  `drop_non_drop`, `no_effect_underscore_binding`):
  https://rust-lang.github.io/rust-clippy/stable/index.html
- cargo-auditable: https://github.com/rust-secure-code/cargo-auditable
- cargo-vet: https://mozilla.github.io/cargo-vet/

## notes/materials/async-book.md, сверка (пункт 8, 2026-12-01)

Сверка конспекта с карточками без baseline, вопросы автору — §8 спеки,
пункт 8. Источники проверены 2026-12-01:

- Async Book, полная версия (Guide, «More async/await topics», раздел о
  cancellation safety):
  https://rust-lang.github.io/async-book/print.html
  https://rust-lang.github.io/async-book/part-guide/more-async-await.html
- tokio 1.54.1, `select!`, раздел «Cancellation safety»:
  https://docs.rs/tokio/1.54.1/tokio/macro.select.html
- tokio 1.54.1, `AsyncReadExt::read_exact` («This method is not cancel
  safe»), `read_u8` (cancel safe):
  https://docs.rs/tokio/1.54.1/tokio/io/trait.AsyncReadExt.html
- tokio 1.54.1, `spawn_blocking` («tasks spawned using spawn_blocking
  cannot be aborted because they are not async»):
  https://docs.rs/tokio/1.54.1/tokio/task/fn.spawn_blocking.html
- tokio 1.54.1, `JoinHandle` («detaches the associated task when it is
  dropped»): https://docs.rs/tokio/1.54.1/tokio/task/struct.JoinHandle.html
- futures 0.3.34, `StreamExt::for_each_concurrent`:
  https://docs.rs/futures/0.3.34/futures/stream/trait.StreamExt.html
- tokio-util, `FramedRead`, и tokio-stream, `StreamExt::next`:
  https://docs.rs/tokio-util/latest/tokio_util/codec/struct.FramedRead.html
  https://docs.rs/tokio-stream/latest/tokio_stream/trait.StreamExt.html

## notes/materials/rust-atomics-and-locks.md (пункт 8, 2026-12-01)

Сверка конспекта с карточками, итог и вопросы автору — §8 спеки, пункт 8;
признак для пункта 9 — там же, пункт 9. Карточек не добавлено. Источники
проверены 2026-12-01:

- Rust Atomics and Locks, онлайн-версия автора: гл. 1 (Lock Poisoning,
  Scoped Threads, Thread Parking, Condition Variables), гл. 2
  (`fetch_max`, ID Allocation, `fetch_update`), гл. 3 (Common
  Misconceptions), гл. 8–10:
  https://mara.nl/atomics/basics.html
  https://mara.nl/atomics/atomics.html
  https://mara.nl/atomics/memory-ordering.html
  https://mara.nl/atomics/os-primitives.html
  https://mara.nl/atomics/building-locks.html
  https://mara.nl/atomics/inspiration.html
- std 1.100.1 (локальная документация): `fetch_add` «wraps around on
  overflow»; `fetch_update` deprecated с 1.99, «renamed to `try_update`»;
  `try_update` и `update` стабильны с 1.95; `fetch_max` с 1.45:
  https://doc.rust-lang.org/std/sync/atomic/struct.Atomic.html
- std 1.100.1, `OnceLock::wait` (с 1.86) и `Condvar::wait` (spurious
  wakeups, условие проверяют после каждого возврата):
  https://doc.rust-lang.org/std/sync/struct.OnceLock.html#method.wait
  https://doc.rust-lang.org/std/sync/struct.Condvar.html#method.wait
- parking_lot 0.13.0, `Mutex`: «No poisoning, the lock is released
  normally on panic», eventual fairness:
  https://docs.rs/parking_lot/0.13.0/parking_lot/type.Mutex.html
- Clippy 0.1.100, lint-ы `arc_with_non_send_sync`, `rc_mutex`,
  `mutex_atomic`, `mutex_integer`, `missing_spin_loop`,
  `significant_drop_in_scrutinee`, `declare_interior_mutable_const`:
  https://rust-lang.github.io/rust-clippy/stable/index.html

## notes/materials/rustonomicon.md (пункт 8, 2026-12-01)

Сверка конспекта с карточками, итог и вопросы автору — §8 спеки, пункт 8.
Карточек не добавлено. Источники проверены 2026-12-01:

- The Rustonomicon (онлайн-версия и копия в документации toolchain
  1.100.1): работа с unsafe, layout и transmute, `PhantomData` и drop
  check, неинициализированная память, exception safety и утечки, `Vec`,
  `Send` и `Sync`, `Arc`, FFI:
  https://doc.rust-lang.org/nomicon/working-with-unsafe.html
  https://doc.rust-lang.org/nomicon/transmutes.html
  https://doc.rust-lang.org/nomicon/phantom-data.html
  https://doc.rust-lang.org/nomicon/unchecked-uninit.html
  https://doc.rust-lang.org/nomicon/exception-safety.html
  https://doc.rust-lang.org/nomicon/leaking.html
  https://doc.rust-lang.org/nomicon/send-and-sync.html
  https://doc.rust-lang.org/nomicon/ffi.html
- Rust Reference 1.100.1, валидность ссылки («must point to a valid
  value», пункт обсуждается) и неинициализированная память:
  https://doc.rust-lang.org/reference/behavior-considered-undefined.html
- Rust Reference 1.100.1, раскрутка через границу FFI (`"C-unwind"`,
  `-fno-exceptions`, перехват чужого исключения):
  https://doc.rust-lang.org/reference/panic.html#unwinding-across-ffi-boundaries
- std 1.100.1, `mem::forget`, раздел «Relationship with ManuallyDrop»:
  https://doc.rust-lang.org/std/mem/fn.forget.html#relationship-with-manuallydrop
- std 1.100.1, `array::from_fn` (порядок вызовов, drop построенных
  элементов при панике): https://doc.rust-lang.org/std/array/fn.from_fn.html
- Clippy 1.100.1: `cast_ptr_alignment`, `ptr_as_ptr`,
  `transmute_ptr_to_ptr`, `uninit_assumed_init`, `uninit_vec`,
  `mem_forget`, `non_send_fields_in_send_ty`:
  https://rust-lang.github.io/rust-clippy/stable/index.html
- Miri 0.1.0 (2be539647f 2026-11-29), nightly-aarch64-apple-darwin.

## notes/materials/ergonomic-approach.md (пункт 8, 2026-12-01)

Сверка конспекта с карточками, итог и вопросы автору — §8 спеки, пункт 8;
признаки для пункта 9 — там же, пункт 9. Карточек не добавлено. Источники
проверены 2026-12-01:

- А. Жидков, «Разработка эргономичного кода» (черновик):
  https://azhidkov.pro/book/ergo/
- Эрговики, Архитектура v3: «Операции не могут быть связаны с другими
  операциями», раскладка кода: домен на первом уровне делится по
  ресурсам: https://ergowiki.azhidkov.pro/docs/models/ergo-arch/
- Эрговики, императивы рабочего кода: «допускай императивные for-ы,
  локальную мутацию и исключения, когда они делают код понятнее или
  производительнее»:
  https://ergowiki.azhidkov.pro/docs/production-code/ergo-code-imperatives/
- Ленивые вычисления для функциональной архитектуры (`lazy { fetchFile }`
  в логике): https://azhidkov.pro/posts/22/05/lazy-eval-for-func-arch/
- Trainer Advisor, тестовые дубли: мок для отказа Minio после удаления в
  Postgres, потому что ToxiProxy «долго и дорого»:
  https://azhidkov.pro/posts/24/05/trainer-advisor-testing-test-setup-test-doubles/
- Эрговики, шаблоны: UUIDv7 для идентификаторов сущностей, хранение зоны
  отдельно от `TIMESTAMPTZ`, кодировщик паролей без хеширования в тестах,
  Problem Details и выбор статуса:
  https://ergowiki.azhidkov.pro/docs/patterns/domain-modeling/uuidv7/
  https://ergowiki.azhidkov.pro/docs/patterns/rdbms/postgres-timestamp-with-tz/
  https://ergowiki.azhidkov.pro/docs/patterns/testing/use-noop-password-encoder/
  https://ergowiki.azhidkov.pro/docs/patterns/http-json-api/error-response-body-format/
  https://ergowiki.azhidkov.pro/docs/patterns/http-json-api/status-code-choosing/
- Project Mariotte, операция бронирования (`SELECT ... FOR UPDATE`) и
  API-тест одновременных запросов:
  https://github.com/ergonomic-code/Project-Mariotte/blob/master/src/main/kotlin/mariotte/app/reservations/ReserveRoomOp.kt
  https://github.com/ergonomic-code/Project-Mariotte/blob/master/src/test/kotlin/cases/app/reservations/ReserveRoomApiOpTest.kt
- PostgreSQL 19 Documentation, Transaction Isolation (READ COMMITTED видит
  снимок на начало запроса) и Date/Time Types (`timestamptz` хранится в
  UTC, исходная зона не сохраняется):
  https://www.postgresql.org/docs/current/transaction-iso.html
  https://www.postgresql.org/docs/current/datatype-datetime.html
- RFC 9562, UUIDs: у v4 плохая локальность индекса, для любых операций
  безопасности RFC советует v4: https://www.rfc-editor.org/rfc/rfc9562
- uuid 1.29.3, `Uuid::now_v7`:
  https://docs.rs/uuid/1.29.3/uuid/struct.Uuid.html#method.now_v7
- В. Хориков, «Принципы юнит-тестирования», гл. 7: трилемма и разбиение
  решения на шаги (CanExecute/Execute) — конспект в
  `rust/notes/materials/khorikov-unit-testing.md`.

## notes/materials/postgresql-antipatterns.md (пункт 8, 2026-12-01)

Сверка конспекта с карточками, итог и вопросы автору — §8 спеки, пункт 8.
Карточек не добавлено. Источники проверены 2026-12-01:

- Конспект книги и код примеров:
  https://github.com/vyruss/postgresql-mistakes
- PostgreSQL wiki, «Don't Do This» (правка 2026-11-11): NOT IN, BETWEEN
  с timestamp, timestamp без зоны, money, serial, char(n), varchar(n):
  https://wiki.postgresql.org/wiki/Don%27t_Do_This
- PostgreSQL 19, Constraints, `UNIQUE NULLS NOT DISTINCT`:
  https://www.postgresql.org/docs/current/ddl-constraints.html
- PostgreSQL 19, Client Connection Defaults,
  `idle_in_transaction_session_timeout`:
  https://www.postgresql.org/docs/current/runtime-config-client.html
- PostgreSQL 19, Transaction Isolation, повтор при serialization failure:
  https://www.postgresql.org/docs/current/transaction-iso.html
- PostgreSQL 19, Privileges (право менять объект у владельца):
  https://www.postgresql.org/docs/current/ddl-priv.html
- PostgreSQL 17, подзапросы, NOT IN и NULL (версия книги):
  https://www.postgresql.org/docs/17/functions-subquery.html
- Squawk v2.74.0 (2026-11-23), README и правила (`prefer-identity`,
  `prefer-text-field`, `require-concurrent-index-creation`,
  `constraint-missing-not-valid`):
  https://github.com/sbdchd/squawk
  https://squawkhq.com/docs/rules

## notes/materials/full-stack-testing.md (пункт 8, 2026-12-01)

Сверка конспекта с карточками, итог и вопросы автору — §8 спеки, пункт 8.
Карточек не добавлено. Источники проверены 2026-12-01:

- G. Mohan, «Full Stack Testing», O'Reilly, 2022 (страница издателя
  отвечает 403 на запрос без браузера; разбор шёл по конспекту, который
  писался по локальному PDF):
  https://www.oreilly.com/library/view/full-stack-testing/9781098108120/
- cargo-nextest, «Retries and flaky tests»: `retries`, `flaky-result =
  "fail"`, переопределение для отдельных тестов:
  https://nexte.st/docs/features/retries/
- DORA, «DORA's software delivery metrics»: три фактора скорости и два
  фактора нестабильности, среди них deployment rework rate:
  https://dora.dev/guides/dora-metrics-four-keys/
- Pact, контрактные тесты потребителя и поставщика:
  https://docs.pact.io/
- Principles of Chaos Engineering (устойчивое состояние, гипотеза,
  ограничение радиуса):
  https://principlesofchaos.org/
- cargo-mutants (то же, что делает проба кейса, автоматически):
  https://mutants.rs/

## notes/materials/khorikov-unit-testing.md, сверка (пункт 8, 2026-12-01)

Сверка конспекта с карточками, итог и вопросы автору — §8 спеки, пункт 8;
признаки для пункта 9 — там же, пункт 9. Карточек не добавлено:

- В. Хориков, «Принципы юнит-тестирования», Питер, 2021 (перевод
  «Unit Testing: Principles, Practices, and Patterns», Manning, 2020);
  конспект сделан по локальному PDF, путь записан в конспекте:
  https://www.manning.com/books/unit-testing
- Карточки, с которыми сверялись главы: `rust/skills/rust-testing/`
  (`unit-tests.md`, `test-doubles.md`, `integration-tests.md`,
  `tooling.md`), `rust/skills/rust-domain-modeling/references/
  entities-and-states.md`, `rust/skills/rust-application-architecture/
  references/boundaries.md`, `rust/rules/rust.md` на `c2433b8`.

## Пункт 9 спеки: правила с одним вариантом (2026-11-27)

- `rust-dependency-selection/references/preferred-crates.md`, карточка
  Futures, и пункт ядра об ограниченном параллелизме. Futures одной задачи
  выполняются конкурентно, но не параллельно; если задача ждёт вложенный
  `.await`, futures в буфере не продвигаются («nested awaits»), и в истории
  из wg-async соединения с БД истекали по таймауту. Исправление в истории —
  отдельные задачи. Страница — черновик рабочей группы, документация
  `buffer_unordered` о потоках не говорит.
  https://rust-lang.github.io/wg-async/vision/submitted_stories/status_quo/barbara_battles_buffered_streams.html
  https://docs.rs/futures/latest/futures/stream/trait.StreamExt.html#method.buffer_unordered
- `rust-domain-modeling/references/value-types.md`, «Разобранные
  значения», и пункт ядра о готовых типах. По примерам документации `url`
  2.5.9: `as_str()` после разбора отличается от входа — путь всегда
  начинается с `/`, порт по умолчанию не сериализуется, не-ASCII хост
  переводится в punycode. Отдельного раздела о нормализации на странице нет.
  https://docs.rs/url/latest/url/struct.Url.html
- `rust-testing/references/unit-tests.md`, «Проверяй публичное поведение»,
  и пункт ядра о тестах. Rust Book: о тестах приватных функций в
  сообществе спорят, Rust их позволяет и не заставляет. Решение автора
  (вариант A+): unit test вызывает API модуля (`pub`, `pub(crate)`), логику,
  которую хочется проверить отдельно, выносят в свой модуль.
  https://doc.rust-lang.org/book/ch11-03-test-organization.html
- `rust-dependency-selection/references/preferred-crates.md`, карточка
  Strum. Исходники `strum_macros` 0.28.0: `#[strum(serialize = "...")]`
  задаёт текст варианта для разбора и `Display`, `#[strum(to_string =
  "...")]` — текст `Display` с полями варианта (`"saturation is {sat}"`).
  https://docs.rs/strum/latest/strum/derive.Display.html

## Пункт 9 спеки: проход по rust-domain-modeling (2026-11-30)

- `value-types.md`, «Parse, don't validate» и «Валидируемый newtype»;
  `entities-and-states.md`, «Стандартные traits». Документация `From` в std
  1.100.1, раздел «When to implement From»: преобразование «obvious», то
  есть единственное разумное между двумя типами, иначе именованный метод
  или конструктор (`u32::from_be_bytes`). Rust API Guidelines, C-CTOR:
  `From` уместен, только если тип входа однозначно задаёт смысл значения,
  для «bag of bits» нужен конструктор с именем (`String::from_utf8`). В std
  1.100.1 `From` и `TryFrom` помечены «const: unstable», `NonZero::new` —
  `const fn` с 1.47.
  https://doc.rust-lang.org/std/convert/trait.From.html#when-to-implement-from
  https://rust-lang.github.io/api-guidelines/predictability.html#c-ctor
  https://doc.rust-lang.org/std/num/struct.NonZero.html#method.new
- `value-types.md`, «`Option` и булевы флаги»: исключение для пропущенного
  поля, значение которого задаёт контракт источника. Документация protobuf,
  Field Presence: у поля с implicit presence значение по умолчанию не
  сериализуется и может означать явно заданный ноль, очищенное или ни разу
  не заданное поле. Механизм подстановки — атрибут `default` в serde.
  https://protobuf.dev/programming-guides/field_presence/
  https://serde.rs/field-attrs.html#default
- `value-types.md`, «Инварианты коллекций»: выбор множества и словаря по
  тому, итерируют ли по ним. Документация `std::collections` (когда брать
  `BTreeMap` и `HashMap`), clippy `iter_over_hash_type` (порядок обхода
  hash-коллекции не определён; lint ловит только `for`), indexmap 2.14.2
  (порядок вставки не зависит от хеша). В шаблоне
  `iter_over_hash_type = "warn"` с `-D warnings`.
  https://doc.rust-lang.org/std/collections/index.html#use-a-btreemap-when
  https://rust-lang.github.io/rust-clippy/master/index.html#iter_over_hash_type
  https://docs.rs/indexmap/latest/indexmap/set/struct.IndexSet.html
- `value-types.md`, «Непустые значения и коллекции» и «Parse, don't
  validate»: карточки противоречили друг другу (свой newtype над `Vec<T>`
  против готового `NonEmpty`). `nonempty` 0.12.0: `pub struct NonEmpty<T> {
  pub head: T, pub tail: Vec<T> }`, множества и словаря нет, срез `&[T]`
  не отдаёт (нет `as_slice` и `Deref`). `nonempty-collections` 1.5.0 даёт
  `NESet<T, S = RandomState>` на hash-множестве. `vec1` 1.12.1 отдаёт
  `Deref` к `[T]`. crates.io на 2026-12-01: `nonempty` 64 млн загрузок,
  релиз 2025-07-19; `vec1` 16 млн, релиз 2024-05-25. Решение автора
  2026-12-01: один `nonempty`, срез собирать на месте вызова; операции со
  срезом в домене редки, второй crate на одно понятие не окупается.
  https://docs.rs/nonempty/0.12.0/nonempty/struct.NonEmpty.html
  https://docs.rs/nonempty-collections/1.5.0/nonempty_collections/set/struct.NESet.html
  https://docs.rs/vec1/1.12.1/vec1/struct.Vec1.html
- `entities-and-states.md`, «Поведение принадлежит сущности»: кортеж в
  составном результате. Rust Book, гл. 5.2 «Refactoring with Tuples»:
  у элементов кортежа нет имён, ширину и высоту `(u32, u32)` легко
  перепутать. std возвращает кортеж, когда роль видна из типа (`(&K, &V)`
  у `HashMap::iter`). Эталон возвращает `(Working, Submitted)` по карточке
  «Event sourcing».
  https://doc.rust-lang.org/book/ch05-02-example-structs.html#refactoring-with-tuples
  https://doc.rust-lang.org/std/collections/struct.HashMap.html#method.iter
- `value-types.md`, «Единицы и время»: `tokio::time::Instant` для дедлайнов
  таймеров tokio. Документация tokio 1.54.1, `time::pause`: «This only
  affects the Instant type in Tokio, and the Instant in std continues to
  work as normal».
  https://docs.rs/tokio/1.54.1/tokio/time/fn.pause.html
  https://docs.rs/tokio/1.54.1/tokio/time/struct.Instant.html
- `value-types.md`, «Арифметика и сужающие преобразования»: float -> int.
  rustc 1.100.1: `i64: TryFrom<f64>` не реализован (E0277, проверено
  компиляцией); `f64::to_int_checked` есть только в nightly
  (`float_conversions`, #159913). Rust Reference: `as` из float в целое
  округляет к нулю, NaN даёт 0, значения вне диапазона насыщаются.
  num-traits 0.2.19, `ToPrimitive`: `None`, если значение не помещается в
  целевой тип, дробная часть отбрасывается. Решение автора 2026-12-01:
  `num_traits::ToPrimitive`.
  https://doc.rust-lang.org/reference/expressions/operator-expr.html#numeric-cast
  https://doc.rust-lang.org/std/primitive.f64.html#method.to_int_checked
  https://docs.rs/num-traits/0.2.19/num_traits/cast/trait.ToPrimitive.html
- `value-types.md`, «Точные числа, float и секреты»: целые минимальные
  единицы вместо decimal. TigerBeetle: суммы — `u128`, наименьшая полезная
  единица валюты отображается в 1, расчёты идут на целых. Stripe передаёт
  суммы в API в minor units. Решение автора 2026-12-01: decimal по
  умолчанию, целые — при двух признаках (контракт отдаёт минимальные
  единицы, операции только сложение, вычитание и сравнение одной валюты).
  https://docs.tigerbeetle.com/coding/data-modeling/#fractional-amounts-and-asset-scale
  https://docs.stripe.com/currencies
- `advanced-composition.md`, «Phantom types»: форма поля маркера.
  Rustonomicon, таблица PhantomData: `PhantomData<T>` наследует `Send` и
  `Sync` от `T` и «владеет» `T` для drop check, `PhantomData<fn() -> T>`
  всегда `Send + Sync`; обе формы ковариантны по `T`. Решение автора
  2026-12-01: свои маркеры -> `PhantomData<Tag>`, маркеры пользователей
  библиотеки -> `PhantomData<fn() -> Tag>` с `#[expect]`. Эталон `Id<Tag>`
  и `Valid<Checks>` переведён на `PhantomData<Tag>`, оба `#[expect]` сняты;
  clippy с `-D warnings`, тесты и doctest `compile_fail` проходят.
  https://doc.rust-lang.org/nomicon/phantom-data.html#table-of-phantomdata-patterns
- `value-types.md`, «Ненулевые и ограниченные числа»: индекс `u32` в
  массово хранимом типе. The Rust Performance Book, «Type Sizes», раздел
  «Smaller Integers»: индексы часто можно хранить как `u32`, `u16` или
  `u8` и приводить к `usize` в месте использования. В std нет
  `From<u32> for usize`. Решение автора 2026-12-01: исключение при замере
  размера массово хранимого типа.
  https://nnethercote.github.io/perf-book/type-sizes.html#smaller-integers
- `value-types.md`, «Валидируемый newtype», и `entities-and-states.md`,
  «Стандартные traits»: запрет `Deref` у newtype оставлен. Rust Design
  Patterns, «Collections are smart pointers», и C-DEREF («String is a smart
  pointer to str») допускают `Deref` от владеющего контейнера к
  заимствованному виду; так устроены `vec1::Vec1<T>` и `smol_str::SmolStr`.
  Решение автора 2026-12-01: правки нет. Это контейнеры общего назначения,
  а доменный newtype контейнером не является, контейнеры playbook берёт из
  crates (`nonempty`). `Deref` у доменного newtype открыл бы весь API
  внутреннего типа; чтение даётся явно через `as_str()` и `AsRef`.
  https://rust-unofficial.github.io/patterns/idioms/deref.html
  https://rust-lang.github.io/api-guidelines/predictability.html#c-deref
- `contracts.md`, «Собственный trait» и «Несколько реализаций одного
  поведения»; пункт ядра о собственном trait. Одна функция -> `impl Fn`:
  Rust Design Patterns, Strategy (замыкание `F: Fn(u8, u8) -> u8`), std
  (`sort_by_key`, `retain`). Закрытый набор с поведением вариантов в
  нескольких методах: Rust Book, гл. 18.3, «Why Not An Enum?» («every place
  that checks the value of the enum will need a match expression … This
  could get more repetitive than this trait object solution»), паттерн
  State на trait-объектах; ripgrep, `enum Printer` над типами
  `Standard`, `Summary`, `JSON` с однострочными ветками. Решение автора
  2026-12-01: оба признака в карточке, исключение в ядре. `enum_dispatch`
  (0.3.13) не упомянут: однострочные ветки читаются и без него.
  https://doc.rust-lang.org/book/ch18-03-oo-design-patterns.html#why-not-an-enum
  https://rust-unofficial.github.io/patterns/patterns/behavioural/strategy.html
  https://github.com/BurntSushi/ripgrep/blob/master/crates/core/search.rs
- `contracts.md`, «Собственный trait»: trait с blanket impl, который
  называет повторяющийся bound. Rust Design Patterns, «Use custom traits to
  avoid complex type bounds»; futures 0.3.34, `impl<F, T, E> TryFuture for
  F where F: Future<Output = Result<T, E>>`. Замер clippy 1.100.1 с
  `type-complexity-threshold = 125` (2026-12-01): bound с `Fn` в `where` и
  `impl Fn(..)` lint не видит; `Box<dyn FnMut() -> Result<Vec<u64>,
  io::Error>>` в параметре и поле ловит, `type`-alias и `Box<dyn Fetch>`
  проходят. Поэтому признак записан без `type_complexity`. Решение автора
  2026-12-01.
  https://rust-unofficial.github.io/patterns/patterns/structural/trait-for-bounds.html
  https://docs.rs/futures/0.3.34/futures/future/trait.TryFuture.html
- `entities-and-states.md`, «Поведение принадлежит сущности», и Typestate:
  перенос данных через `mem::take` при переходе за `&mut self` не записан.
  Rust Design Patterns, «`mem::{take(_), replace(_)}` to keep owned values
  in changed enums»; baseline `direct-upload-complete` и `-plain`
  (2026-12-01): 6 из 6 ответов пишут `mem::take` без карточки. Решение
  автора 2026-12-01: модель решение соблюдает, правило не пишется.
  https://rust-unofficial.github.io/patterns/idioms/mem-replace.html
- `contracts.md`, «Собственный trait» и «Несколько реализаций одного
  поведения»: самый общий подходящий `Fn*`-bound для одной функции.
  Effective Rust, рекомендация 2; Rust Book, гл. 13.1, «Moving Captured
  Values Out of Closures and the Fn Traits». В std 1.100.1 `retain` и
  `sort_by_key` принимают `FnMut`, `Option::unwrap_or_else` — `FnOnce`.
  Решение автора 2026-12-01.
  https://www.lurklurk.org/effective-rust/use-types-2.html
  https://doc.rust-lang.org/book/ch13-01-closures.html#moving-captured-values-out-of-closures-and-the-fn-traits
- `contracts.md`, «Собственный trait»: generic или `dyn` при раздутии
  кода. Effective Rust, рекомендация 12, «Trade-Offs»: «if generated code
  size or compilation time is a concern, then trait objects will perform
  better». The Rust Performance Book, Compile Times: не-generic часть
  выносится во внутреннюю функцию, которая инстанцируется один раз, как в
  `std::fs::read`. Решение автора 2026-12-01: обе формы при замере.
  https://www.lurklurk.org/effective-rust/generics.html
  https://nnethercote.github.io/perf-book/compile-times.html
- `value-types.md`, «Валидируемый newtype»: параметр `impl Into<Newtype>`
  не записан. Effective Rust, рекомендация 5, советует bound `T: Into<X>`;
  у newtype с `From<u64>` такой параметр снова принимает голый `u64`.
  Baseline 2026-12-01 (`direct-transfer-ids` и `-plain`): 0 из 6 ответов
  взяли `impl Into<..>`, правило не пишется.
  https://www.lurklurk.org/effective-rust/casts.html

## Пункт 9 спеки: проход по rust-code-style (2026-12-01)

- `SKILL.md`, «Builder собирается цепочкой»: шаг поглощающего builder-а по
  условию. Effective Rust, рекомендация 7, переприсваивает builder внутри
  `if`; baseline `direct-optional-header` (2026-12-01) дал три формы на три
  ответа, `opt.map_or(request, |x| request.m(x))` не скомпилировался.
  Проверка rustc и clippy 1.100.1 (`pedantic`, `nursery`, 2026-12-01):
  затенение через `if let`, `match` и `into_iter().fold` компилируется без
  предупреждений; `map_or_else` и `map(..).unwrap_or(..)` дают E0382;
  `and_then` возвращает `Option` и теряет builder при `None`. Решение
  автора 2026-12-01: `if let` или `match`, для нескольких значений `fold`.
  https://www.lurklurk.org/effective-rust/builders.html
- `SKILL.md`, «Builder собирается цепочкой»: устройство своего builder-а.
  Rust API Guidelines, C-BUILDER: non-consuming builder предпочтителен,
  consuming — когда завершающему методу нужно владение; компромисс: с
  `&mut` удобна сложная настройка, с `self` — цепочка в одну строку. Rust
  Design Patterns, Builder. Решение автора 2026-12-01: свой builder
  поглощающий (условный шаг — затенением), `&mut`-builder — когда один
  builder порождает несколько значений, как `std::process::Command`.
  https://rust-lang.github.io/api-guidelines/type-safety.html#c-builder
  https://rust-unofficial.github.io/patterns/patterns/creational/builder.html
- `SKILL.md`, «Значение собирается итераторами», и пункт ядра о сборе
  итераторами: признаки явного цикла из Effective Rust не записаны.
  Рекомендация 9, «When Explicit Is Better», оставляет `for`, когда тело
  большое или ошибка из середины тела завершает функцию. Решение автора
  2026-12-01: карточка не меняется. Большое тело уходит в метод доменного
  типа или в именованную переменную, ранний выход по ошибке даёт
  `collect::<Result<_, _>>()?` или `try_fold`; большой `for` обычно
  означает, что работу над элементом пора вынести.
  https://www.lurklurk.org/effective-rust/iterators.html
- `SKILL.md`, «Пагинация и курсор собираются потоком»: страницы, которые
  не накапливаются. Прежнее исключение отправляло к `for` с `.await`, но у
  пагинации нет готовой коллекции, и модель писала цикл с `let mut next`.
  futures 0.3.34: `TryStreamExt::try_for_each` выполняет замыкание для
  каждого элемента по очереди и останавливается на первой ошибке,
  `try_next` возвращает `Result<Option<T>, E>` и требует `Unpin`. Обе
  формы над потоком из `try_unfold` собраны и запущены (2026-12-01),
  `while let` — с `std::pin::pin!`. Решение автора 2026-12-01.
  https://docs.rs/futures/0.3.34/futures/stream/trait.TryStreamExt.html#method.try_for_each
  https://docs.rs/futures/0.3.34/futures/stream/trait.TryStreamExt.html#method.try_next
- Пункт ядра о `for`, `SKILL.md` «Значение собирается итераторами» и
  карточка Futures в `preferred-crates.md`: побочные эффекты с пределом
  одновременности. futures 0.3.34: `StreamExt::for_each_concurrent(limit,
  f)` и `TryStreamExt::try_for_each_concurrent(limit, f)` выполняют
  замыкание для элементов одновременно, не больше `limit` сразу. Признак
  из разбора Async Book (пункт 8). Решение автора 2026-12-01, без
  baseline: ядро прямо отправляло к `for`, который предела не даёт.
  https://docs.rs/futures/0.3.34/futures/stream/trait.StreamExt.html#method.for_each_concurrent
  https://docs.rs/futures/0.3.34/futures/stream/trait.TryStreamExt.html#method.try_for_each_concurrent

## Пункт 9 спеки: проход по rust-testing (2026-12-01)

- `unit-tests.md`, «Assert2 — проверки в тестах»: версия, захват
  переменных и doctest. assert2 0.4.1, «Capturing variables»: захватывает
  только `assert!(let ..)`, `check!` не может, потому что код после него
  выполняется и при провале; несколько проверок пишут цепочкой `let ... &&`
  внутри `check!`. Обе формы собраны с assert2 0.4.1 (2026-12-01). Провалы
  baseline: `assert2 = "0.3"` в разборах Design Patterns (3 из 15 ответов),
  Effective Rust и High Assurance Rust (E0425 от `check!(let ..)`).
  Решение автора 2026-12-01: `cargo add --dev assert2`, захват только
  через `assert!`, в doctest std-макросы.
  https://docs.rs/assert2/0.4.1/assert2/#capturing-variables

## Пункт 9 спеки: проход по rust-dependency-selection (2026-12-01)

- `preferred-crates.md`, «Parking_lot и crossbeam»: секция, которая меняет
  связанные значения за несколько шагов. parking_lot 0.13.0, `Mutex`: «No
  poisoning, the lock is released normally on panic». Rust Atomics and
  Locks, гл. 1, Lock Poisoning. Расхождение с карточкой «Poisoning
  std-замка» нашёл разбор конспекта №10 (пункт 8). Решение автора
  2026-12-01.
  https://docs.rs/parking_lot/0.13.0/parking_lot/type.Mutex.html
  https://marabos.nl/atomics/basics.html#lock-poisoning
- `preferred-crates.md`, шапка, «Argon2 и jsonwebtoken» и «Rand»:
  устаревший API. password-hash 0.6.1 без `SaltString` (есть
  `generate_salt`); argon2 0.6.0, `PasswordHasher::hash_password(&self,
  password: &[u8])` при feature `getrandom` (по умолчанию) генерирует соль,
  `hash_password_with_salt` принимает свою; rand 0.10.4 без `OsRng`,
  системный источник — `SysRng` (`TryRng`, `try_fill_bytes`), методы вроде
  `random_range` в трейте `RngExt`. Пример с `Params::new(65_536, 3, 4,
  Some(32))`, `hash_password`, `verify_password`, `SysRng` и
  `StdRng::seed_from_u64` собран и запущен (2026-12-01). Решение автора
  2026-12-01.
  https://docs.rs/argon2/0.6.0/argon2/struct.Argon2.html
  https://docs.rs/password-hash/0.6.1/password_hash/
  https://docs.rs/rand/0.10.4/rand/rngs/struct.SysRng.html
  https://docs.rs/rand/0.10.4/rand/trait.RngExt.html
- `preferred-crates.md`, «Reqwest»: блокирующий клиент для синхронного
  приложения. reqwest 0.13.5, `reqwest::blocking`: «must not be executed
  within an async runtime, or it will panic when attempting to block»;
  tokio и hyper остаются в графе зависимостей и с feature `blocking`.
  ureq 3.5.2: чистый Rust, блокирующий I/O ради простого API и минимума
  зависимостей, `unsafe` запрещён, TLS через rustls или native-tls.
  Решение автора 2026-12-01: `ureq` для синхронного приложения без tokio,
  второй клиент рядом с `reqwest` не добавляется.
  https://docs.rs/reqwest/0.13.5/reqwest/blocking/index.html
  https://docs.rs/ureq/3.5.2/ureq/

## Пункт 9 спеки: проход по rust-performance (2026-12-01)

- `profiling.md`: инструменты по платформе и пример сборки. dhat 0.3.3:
  «This crate works on any platform, while DHAT only works on some
  platforms (Linux, mostly)»; samply: «works on macOS, Linux, and
  Windows». Пример собирал полную debug info, а текст советует
  `line-tables-only` (вопрос 5 разбора Performance Book). Решение автора
  2026-12-01.
  https://docs.rs/dhat/0.3.3/dhat/
  https://github.com/mstange/samply
- `architecture-changes.md`, N+1: пример Diesel заменён на SQLx. SQLx FAQ,
  «How can I do a SELECT ... WHERE foo IN (...) query?»: общего способа
  привязать список нет, в PostgreSQL массив привязывается целиком и
  пишется `= ANY($1)`. Решение автора 2026-12-01.
  https://github.com/launchbadge/sqlx/blob/main/FAQ.md

## Пункт 9 спеки: проход по rust-project-tooling (2026-12-01)

- `SKILL.md`, «Cargo-nextest»: повторы и `flaky-result`. Документация
  nextest, Retries: «To fail a test run on flaky tests ... set up retries
  in configuration ... flaky-result = "fail"» (с 0.9.131); без этой
  настройки тест, прошедший при повторе, считается прошедшим. Признак из
  разбора Full Stack Testing (пункт 8). Решение автора 2026-12-01.
  https://nexte.st/docs/features/retries/
- `rust/templates/nextest.toml` и «Cargo-nextest»: шаблон вместо одной
  прозы. Baseline `direct-nextest-flaky-retries` (2026-12-01): 0 из 6 с
  `flaky-result` до правки карточки и после, skill не загружался. Минимальная
  версия nextest задаётся `nextest-version` (поддерживается с 0.9.55).
  Решение автора 2026-12-01.
  https://nexte.st/docs/configuration/minimum-versions/

## Пункт 9 спеки: проход по rust-application-architecture (2026-12-01)

- `boundaries.md`, «Functional core / imperative shell»: ненаблюдаемое
  исключение «разделение только усложняет» заменено шагами решения.
  Хориков, «Принципы юнит-тестирования», гл. 7: тестируемость домена,
  простота контроллера и быстродействие конкурируют, разбиение решения
  на мелкие шаги с CanExecute/Execute и доменными событиями — обычно
  лучший компромисс (конспект `materials/khorikov-unit-testing.md`).
  Жидков, «Разработка эргономичного кода»: ленивое значение (разбор
  пункта 8). Решение автора 2026-12-01.
- `boundaries.md`, «Решения, которые принимает проект», миграции под
  ролью без прав владельца. Документация PostgreSQL, Privileges: «The
  right to modify or destroy an object is inherent in being the object's
  owner, and cannot be granted or revoked in itself»; Row Security
  Policies: «Table owners normally bypass row security». Ангелакос,
  «Антипаттерны PostgreSQL», гл. 8. Решение автора 2026-12-01; сама
  рекомендация двух ролей ушла в кандидаты пункта 18.
  https://www.postgresql.org/docs/current/ddl-priv.html
  https://www.postgresql.org/docs/current/ddl-rowsecurity.html
- `runtime.md`, «Lifecycle фоновой задачи»: задача, которую запускает
  каждый запрос. tokio-util 0.7.20, `TaskTracker`: «usually used together
  with CancellationToken to implement graceful shutdown»; в отличие от
  `JoinSet` не требует `&mut`, клонируется и сразу освобождает память
  завершённой задачи. Span задачи без родителя и `follows_from` — тема 4
  разбора телеметрии (tracing 0.1.44, tracing-subscriber 0.3.23).
  Кейс `direct-export-span-link-plain` с грейдером `task-has-owner`:
  до правки 0 из 9 ответов с владельцем; с фразой о `TaskTracker` 2 из 3,
  но span-потомок в 2 из 3; с обеими фразами 3 из 3 по всем грейдерам
  (`rust/evals/results/2026-12-01-export-span-link-plain-tracker/` и
  `-tracker-span/`). Решение автора 2026-12-01.
  https://docs.rs/tokio-util/0.7.20/tokio_util/task/task_tracker/struct.TaskTracker.html
- `runtime.md`, «Выбор async»: признак «`spawn_blocking` не прервать» не
  записан. tokio 1.54.1, `spawn_blocking`: «tasks spawned using
  spawn_blocking cannot be aborted … runtime shutdown will wait
  indefinitely for all started spawn_blocking to finish running». Кейс
  `direct-blocking-deadline` (2026-12-01): без правки 3 из 3 ответов сами
  останавливают разбор проверкой `Instant::now() >= deadline` в цикле, с
  правкой 3 из 3 через `Arc<AtomicBool>` и guard, поднимающий флаг при
  drop. Решение автора 2026-12-01: правка откачена, модель решение
  соблюдает. Флаг отмены: в коде на tokio `CancellationToken`
  (`is_cancelled()` и `cancelled().await`, дочерние токены); `&AtomicBool`
  в функции `domain`, которому `core-deny.toml` запрещает tokio (его тянет
  `tokio-util`), и в синхронном коде без tokio.
  https://docs.rs/tokio/1.54.1/tokio/task/fn.spawn_blocking.html
- `runtime.md`, «Lifecycle фоновой задачи»: исход задачи, которую никто
  не ждёт. Ядро требует «наблюдаемый результат» фоновой задачи. Кейс
  `direct-export-status` (2026-12-01): без правки исход в `watch`-канале
  и тест на сбой без `sleep` 3 из 3, но при панике статус навсегда
  `Running` в 3 из 3; с фразой о guard (`finish` и `Drop`) паника видна в
  3 из 3 (два guard-а, один ответ читает закрытый канал без итога как
  сбой). Guard проверен на tokio 1.54.1: паника после `.await` и `abort`
  дают «ошибку», обычное завершение — «готово». Решение автора
  2026-12-01.
- `value-types.md`, «Арифметика и сужающие преобразования»: `try_update`
  вместо `fetch_update`. std 1.100.1: `fetch_update` «Deprecated since
  1.99.0: renamed to try_update for consistency», `try_update` и `update`
  стабильны с 1.95.0. Разбор Rust Atomics and Locks: 6 из 6 ответов взяли
  `fetch_update`. Решение автора 2026-12-01 (вопрос 1 разбора закрыт).
  https://doc.rust-lang.org/std/sync/atomic/struct.Atomic.html#method.try_update
- Ядро, первый пункт: functional core — отдельный крейт `domain`.
  Карточка «Границы крейтов» требует крейт, но
  rust-application-architecture в кейсе `direct-library-domain` не
  загружался; отсылка из «Как работать» rust-domain-modeling тоже не
  помогла (0 из 3). С фразой в ядре крейт `domain` в 3 из 3
  (`rust/evals/results/2026-12-01-library-domain-core/`). Решение автора
  2026-12-01.
- Ядро, пункт о порядке элементов: ошибка метода лежит в модуле его типа,
  а не в общем `error.rs`. С крейтом `domain` все три ответа
  `direct-library-domain` собрали ошибки операций в общий модуль (без
  крейта — 0 из 3); с фразой 0 из 3
  (`rust/evals/results/2026-12-01-library-domain-errors/`). Решение
  автора 2026-12-01.
- `preferred-crates.md`, «UUID, URL, время, decimal и secrets»: UUIDv7
  для первичного ключа, который генерирует приложение. Кейс
  `direct-order-ids`: без фразы 2 из 3, с ней 3 из 3
  (`rust/evals/results/2026-12-01-order-ids-card/`). uuid 1.29.3:
  feature `v7`, `Uuid::now_v7()` собран, последовательные значения
  растут. RFC 9562 описывает v7 как версию с упорядочением по времени
  для ключей БД. Решение автора 2026-12-01.
  https://docs.rs/uuid/latest/uuid/struct.Uuid.html#method.now_v7
  https://www.rfc-editor.org/rfc/rfc9562
- `preferred-crates.md`, «Argon2 и jsonwebtoken»: параметры Argon2
  хешер получает при создании, тест передаёт `Params::MIN_*`. Замер
  argon2 0.6.0 на этой машине: один хеш в debug 0,96 с при 64 MiB, t=3,
  p=4, 0,4 мс с минимальными параметрами; хеш с минимальными
  параметрами проверяет экземпляр с боевыми (`verify_password` читает
  параметры из PHC-строки). SKILL.md rust-dependency-selection: каталог
  читается и для crate, уже объявленного в `Cargo.toml`. Кейс
  `direct-password-tests`: 0 из 3 без правок, 0 из 3 с одним абзацем
  (каталог не прочитан), 3 из 3 с обеими. Решение автора 2026-12-01
  (вопрос 5 разбора «Эргономичного подхода»).
  https://docs.rs/argon2/latest/argon2/struct.Params.html
- Ядро, пункт о порядке элементов: ошибки операций типа, которые не
  помещаются в лимит видимых элементов `ci/file-size.sh`, уходят в
  подмодуль типа. Лимит 5 и `multiple_inherent_impl` — решения пункта
  17; общий `error.rs` крейта запрещён правкой 37. Раскладка модулей по
  понятиям: PingCAP Rust style guide (модуль — одно понятие, `util` —
  признак плохого кода), стиль rust-analyzer (без лишних реэкспортов),
  вики Эргономичного подхода «Архитектура v3» (мягкая рекомендация,
  раскладка по фичам и ресурсам). Кейсы `direct-module-growth` и
  `direct-library-domain`, 3 из 3. Решение автора 2026-12-01.
  https://pingcap.github.io/style-guide/rust/modules.html
  https://github.com/rust-lang/rust-analyzer/blob/master/docs/book/src/contributing/style.md
  https://ergowiki.azhidkov.pro/docs/models/ergo-arch/
- `test-doubles.md`, «Логирование в тестах»: проверка служебных записей
  по тому, куда они уходят (свой файл или таблица — тест читает их;
  внешняя система — дубль адаптера на границе). Источник: Хориков, «Unit
  Testing», гл. 8 (служебное логирование — наблюдаемое поведение) и
  карточка «Что мокировать» (управляемая зависимость — настоящий
  экземпляр). Решение автора 2026-12-01.
- `rust-project-tooling`, шаг 4 «Базовой настройки», ядро (пункт о
  порядке элементов) и hook: проверки размера файла и порядка элементов
  делает `cargo-playbook` 0.1.0 вместо скриптов `ci/file-size.sh` и
  `ci/item-order.sh`. Решение автора 2026-12-02 (спека, пункт 19).
  https://github.com/niktimf/cargo-playbook

## agents/rust-tester.md (пункт 12, шаг 4, 2026-12-04)

Приёмы, по которым роль подбирает случаи, и правило о вопросе вместо
догадки. Цитаты сверены по тексту PDF 2026-12-04.

- Ostrand, Balcer. The Category-Partition Method for Specifying and
  Generating Functional Tests. CACM 31(6), 1988, с. 676–686. Функцию
  разбирают на параметры и условия окружения («characteristics of the
  system's state at the time of executing a functional unit»), у
  каждого выделяют категории и варианты (choices). Вариант с пометкой
  `[error]` не сочетается с вариантами других категорий: генератор
  строит для него один тест (с. 682). Спецификации на естественном
  языке «frequently incomplete, ambiguous, or self-contradictory»;
  тестировщик просит автора спецификации уточнить, и эти вопросы «are
  themselves a form of testing» (с. 677). Число сочетаний сокращают
  ограничения, которые тестировщик пишет вручную.
  https://faculty.cc.gatech.edu/~harrold/6340/cs6340_fall2009/Readings/ostrandCategoryPartition88.pdf
  DOI 10.1145/62959.62964
- ISTQB CTFL v4.0.1 (2024-09-15), §4.2.1, §4.2.2, §4.4.1. Классы
  эквивалентности строят для входов, выходов, элементов конфигурации,
  внутренних значений и значений времени; покрытие Each Choice
  сочетаний классов не учитывает. Граничные значения применимы только к
  упорядоченным классам. 3-value BVA проверяет границу и обоих соседей
  и находит то, что 2-value пропускает: условие `x <= 10`, записанное
  как `x == 10`, видно только на `x = 9`. Fault attacks: тестировщик
  составляет список возможных ошибок и пишет тесты под каждую.
  https://istqb.org/wp-content/uploads/2024/11/ISTQB_CTFL_Syllabus_v4.0.1.pdf
- Kuhn, Kacker, Lei. NIST SP 800-142 Practical Combinatorial Testing,
  2010, гл. 2. Interaction rule: большинство отказов вызывает значение
  одного параметра или сочетание двух, сочетаний трёх и более всё
  меньше. В приложении NASA один параметр вызывал 67% отказов, пары
  93%, тройки 98%; в остальных изученных системах (медицинские
  устройства, браузер, сервер, распределённая БД) все отказы находились
  на сочетаниях 4–6 параметров. Попарных сочетаний по этим данным не
  всегда достаточно («pairwise testing is not sufficient»). Сочетания
  применимы и к настройкам, и к входным параметрам. Ожидаемый результат
  для каждого сочетания всё равно нужен; самая дешёвая проверка: на
  сочетании программа не падает.
  https://nvlpubs.nist.gov/nistpubs/legacy/sp/nistspecialpublication800-142.pdf
- Barr, Harman, McMinn, Shahbaz, Yoo. The Oracle Problem in Software
  Testing: A Survey. IEEE TSE 41(5), 2015. Неявный оракул (падение,
  аварийное завершение) не требует ни спецификации, ни знания предметной
  области, но и он зависит от системы: для части систем падение
  ожидаемо (§6). Метаморфное отношение связывает результаты нескольких
  запусков программы (§5.2); отсюда свойство «вход в равнозначной
  записи даёт тот же результат». Регрессионный набор опирается на
  допущение, что прошлая версия верна (§5.3). Тест, который записывает
  текущий вывод нового кода как ожидаемый, делает то же допущение о
  коде, который ещё никто не проверял.
  https://web.eecs.umich.edu/~weimerw/2018-481/readings/testoracles.pdf
  DOI 10.1109/TSE.2014.2372785

Применимость: приёмы подбирают входы для функции или команды, у которой
есть описание поведения (проект, задача, заменяемый код). Ни один
источник не говорит, сколько случаев достаточно, поэтому роль порогов не
получает.

## agents/rust-reviewer.md (пункт 12, шаг 6, 2026-12-04)

Список проверок роли: пункты из полей «Когда» карточек и правил ядра,
сгруппированы по области кода (типы, функции, тесты), ревьюер проходит
их по порядку. Цитаты сверены 2026-12-04, кроме отмеченных.

- Porter, Votta, Basili. Comparing Detection Methods for Software
  Requirements Inspections: A Replicated Experiment. IEEE TSE, 1995.
  Сверено по странице автора, не по статье: «the Scenario method had a
  higher defect detection rate than either the Ad Hoc or Checklist
  methods», «Checklist reviewers were no more effective than Ad Hoc
  reviewers»; сценарий — узкая задача ревьюера на свой класс дефектов,
  и такие ревьюеры «were more effective at detecting the defects their
  scenarios were designed to uncover». Участники: 48 аспирантов (1993) и
  21 разработчик Lucent (1995). Повтор Fusaro, Lanubile, Visaggio
  (Empirical Software Engineering, 1997) преимущества сценариев не
  нашёл; сверено только по аннотации.
  https://www.cs.umd.edu/~aporter/html/scenarios.html
  DOI 10.1023/A:1009742216007
- Gonçalves, Fregnan, Baum, Schneider, Bacchelli. Do explicit review
  strategies improve code review performance? Towards understanding the
  role of cognitive load. Empirical Software Engineering 27, 99, 2022.
  Полный текст не прочитан (страница издателя требует входа), выводы по
  аннотации: три условия (ad hoc, список, направляемый список, где
  пункты сгруппированы по области и идут по порядку); большинство
  участников — новички в ревью; направляемый список помог на простой
  задаче, простой список — на сложной, сильной связи между способом
  ревью и результатом авторы не нашли.
  DOI 10.1007/s10664-022-10123-8
- Zeng и др. SWR-Bench: Assessing LLM Performance in Real-World Code
  Review Comment Generation. arXiv 2509.01494 (FSE 2026). Несколько
  независимых прогонов ревью одной моделью и их объединение «increasing
  F1 scores by up to 43.67%». У Gemini-2.5-Flash без объединения recall
  13,91% (табл. 8); 30,44% при десяти прогонах — по пересказу страницы,
  дословно не сверено.
  https://arxiv.org/abs/2509.01494
- Li и др. Issue-Oriented Agent-Based Framework for Automated Review
  Comment Generation (RevAgent). arXiv 2511.00517, 2025. Пять агентов,
  каждый на свою категорию замечаний, против одного дообученного
  агента: «using multiple specialized commentator agents significantly
  improves the generation of category-aligned comments compared to a
  single unified agent»; проверки значимости для этого сравнения нет.
  https://arxiv.org/abs/2511.00517

Применимость: в первых двух работах ревьюеры — люди, в двух последних —
модели на своих наборах данных, и ни одна не мерила список проверок в
тексте роли модели. Ни одна не называет допустимую длину списка.
Список роли писался, когда классы пропущенных меток уже были известны,
поэтому замер на `71610cc` показывает результат на этом же коде, а не
на новом.

## Правка архитектора и критика (пункт 12, шаг 7, 2026-12-05)

Схемы и дерево вызовов в `agents/rust-architect.md`, связность в
`agents/rust-critic.md`:

- Жидков А. Структурный дизайн. Дерево вызовов от координатора с
  чтением, преобразованием и записью, проект Barcoder до и после
  переписывания, cohesion и coupling.
  https://azhidkov.pro/posts/24/11/structured-design/
- Жидков А. Эргономичная декомпозиция.
  https://azhidkov.pro/posts/23/04/ergonomic-decomposition/
- Жидков А. Эргономичный подход (книга).
  https://azhidkov.pro/book/ergo/
- Принцип ацикличных зависимостей.
  https://ergowiki.azhidkov.pro/docs/principles/universal/acyclic-dependencies-principle/
- Оценка связности модуля по его имени.
  https://ergowiki.azhidkov.pro/docs/methodics/cohesion-estimation/
- Yourdon E., Constantine L. L. Structured Design. Prentice-Hall, 1979,
  рис. 8.18: схема преобразования с координатором. Книга не читалась,
  рисунок взят по посту Жидкова выше.
- C4 model: заголовок и легенда у каждой схемы, подписанные стрелки в
  одну сторону; схем контекста и контейнеров обычно хватает.
  https://c4model.com/diagrams
  https://c4model.com/diagrams/notation
- GitHub отрисовывает блоки `mermaid` в Markdown.
  https://docs.github.com/en/get-started/writing-on-github/working-with-advanced-formatting/creating-diagrams
- RustRover показывает Mermaid в предпросмотре Markdown (в 2026.2 через
  встроенный плагин `com.intellij.mermaid`).
  https://www.jetbrains.com/help/rust/markdown.html
- matklad. ARCHITECTURE.md: карта модулей, по которой новый человек
  находит код.
  https://matklad.github.io/2021/02/06/ARCHITECTURE.md.html

Длина основной части, 1500 слов:

- Brysbaert M. How many words do we read per minute? A review and
  meta-analysis of reading rate. Journal of Memory and Language 109,
  2019. Про себя, нехудожественный текст на английском: 238 слов в
  минуту.
  https://doi.org/10.1016/j.jml.2019.104047
- Trauzettel-Klosinski S., Dietz K., IReST Study Group. Standardized
  Assessment of Reading Performance: The New International Reading Speed
  Texts IReST. IOVS, 2012. Вслух, 17 языков, русский среди них: в
  среднем 184 слова в минуту.
  https://research.utu.fi/converis/portal/detail/Publication/21515307?lang=en_GB
  https://www.vision-research.eu/fileadmin/user_upload/documents/pdf/irest_2011/Irest_Flyer_310111.pdf

Применимость: оба замера — сплошной текст, а не проект со схемами и
кодом; 1500 слов при 184–238 словах в минуту — 6–8 минут, остальное
время уходит на схемы. Порог выбран под «около десяти минут» автора, а
не взят из источника.

Имя крейта логики, `rust-application-architecture/references/boundaries.md`:

- matklad. Large Rust Workspaces: плоская раскладка `crates/*`, имя
  каталога совпадает с именем крейта.
  https://matklad.github.io/2021/08/22/large-rust-workspaces.html
- Rust API Guidelines, Naming.
  https://rust-lang.github.io/api-guidelines/naming.html
- Пакет с именем `core`: cargo 1.100.1 предупреждает, что имя путается
  с крейтом стандартной библиотеки; `<проект>-core` предупреждения не
  даёт. Проверено 2026-12-04 на пробном пакете и на
  `remnawave-healthcheck` (`crates/core`, пакет
  `remnawave-healthcheck-core`).

Порядок элементов, `rules/rust.md` и `agents/rust-critic.md`:

- clippy `arbitrary_source_item_ordering`. Порядок групп проверен пробой
  на clippy 0.1.100 2026-12-04: `mod`, `use`, `macro_rules!`, `const` и
  `static`, типы с `impl`, свободные функции.
  https://rust-lang.github.io/rust-clippy/master/index.html#arbitrary_source_item_ordering

Циклы между модулями, `templates/ci/check.sh` и `hooks/rust-hook.sh`:

- cargo-modules 0.28.0: граф `use` между модулями без внешних крейтов,
  функций, типов, trait-ов и рёбер владения.
  https://github.com/regexident/cargo-modules
  https://docs.rs/crate/cargo-modules/latest/source/README.md
- Ограничения cargo-modules, из-за которых проверка устроена так:
  - #18: `--acyclic` проверяет граф элементов до фильтров и находит
    цикл между типом и его методом;
    https://github.com/regexident/cargo-modules/issues/18
  - #185: `--acyclic` пропускает цикл, когда модуль использует элемент
    другого модуля (`a::T`), а не сам модуль; граф проверки с
    `--no-types` относит такое ребро к модулю;
    https://github.com/regexident/cargo-modules/issues/185
  - #219: пути внутри тел функций в граф не попадают;
    https://github.com/regexident/cargo-modules/issues/219
  - #307: `impl Trait for Foo` может дать ложный цикл.
    https://github.com/regexident/cargo-modules/issues/307
- tsort: о цикле пишет в stderr и называет его узлы, пара одинаковых
  имён цикла не образует. Код возврата при цикле у реализаций разный
  (GNU 1, macOS 0), поэтому проверка смотрит на stderr.
  https://pubs.opengroup.org/onlinepubs/9799919799/utilities/tsort.html
- До 2026-12-22 циклы искал `sccmap` из Graphviz. В Ubuntu 26.04 он
  лежит в отдельном пакете `graphviz-tools`, и без него шаг называл
  циклом любой граф.

Применимость: замер на шести проектах 2026-12-04 нашёл циклы, и каждый
проверен вручную как настоящий; ложных срабатываний от #307 на них не
было. Проверка не видит цикл, который идёт только через пути в телах
функций (#219).

## rust-application-architecture/references/boundaries.md (2026-12-05)

Пункт «Как операция читает и пишет».

Три шага по умолчанию и признаки отступления. Решение автора 2026-12-05
после сравнения с другими архитектурами.

- Seemann M. Impureim sandwich: «Gather data from impure sources», «Call
  a pure function with that data», «Change state ... based on return
  value»; «I never claimed that you can _always_ do this».
  https://blog.ploeh.dk/2020/03/02/impureim-sandwich/
- Seemann M. Recawr sandwich: read, calculate, write; после вычисления
  «you shouldn't go back to reading in more data».
  https://blog.ploeh.dk/2025/01/13/recawr-sandwich/
- Seemann M. What's a sandwich: не больше двух нечистых фаз.
  https://blog.ploeh.dk/2023/10/09/whats-a-sandwich/
- Seemann M. A conditional sandwich example: решение о втором запросе;
  сначала попытка прочитать всё заранее, затем два шага, чистая функция
  возвращает значение-решение (`UpToDate | Update of 'a`).
  https://blog.ploeh.dk/2022/02/14/a-conditional-sandwich-example/
- Seemann M. Song recommendations: данные слишком велики для одного
  сэндвича, pipes and filters, «each 'filter' is a small Recawr
  Sandwich».
  https://blog.ploeh.dk/2025/05/05/song-recommendations-as-a-c-impureim-sandwich/
  https://blog.ploeh.dk/2025/07/14/song-recommendations-with-pipes-and-filters/
- Bernhardt G. Boundaries: простые значения как границы между частями
  системы.
  https://www.destroyallsoftware.com/talks/boundaries
- Жидков А. Структурный дизайн (ветка ввода, центральное преобразование,
  ветка вывода под координатором).
  https://azhidkov.pro/posts/24/11/structured-design/

Что не взято: Clean Architecture и Hexagonal Architecture разрешают
вызов хранилища через порт посреди логики use case (у Cockburn
`rateRepository.getRate(amount)` внутри `discount`). Крейт логики
playbook ввода-вывода не делает, и это проверяют `core-clippy.toml` и
`core-deny.toml`.

- Martin R. The Clean Architecture.
  https://blog.cleancoder.com/uncle-bob/2012/08/13/the-clean-architecture.html
- Cockburn A. Hexagonal Architecture.
  https://alistair.cockburn.us/hexagonal-architecture
- Wlaschin S. Moving IO to the edges (пересказ доклада, дословно не
  сверено; книга Domain Modeling Made Functional на O'Reilly отдала 403):
  сначала ввод-вывод на края, затем параметры, интерпретатор — только
  если окупается.
  https://l-lin.github.io/architecture/functional-core-imperative-shell

Карточка «Значения среды в конфиге», «Делай» (2026-12-05). Крейт `config`
только при нескольких источниках, как в «Config и dotenvy»; иначе clap с
`env`, как в эталоне `reference/cli/src/cli.rs`. Раздел конфига лежит в
крейте, который его использует, бинарник собирает разделы всех крейтов
в `Settings`. Умолчание задаётся один раз: при сборке `Settings` или в
`Default` раздела. Решение автора 2026-12-05 после второго перемера
архитектора и критика: карточки противоречили друг другу и эталону.

Карточка «Поведение варианта в его типе» (rust-domain-modeling,
contracts.md), три формы набора (2026-12-05). Решение автора: архитектор
выбирает между enum без полей, enum над типами вариантов и типом с
общим trait с учётом ожидаемых расширений и записывает выбор решением
проекта. Признаки выбора — Rust Book:

- 18.2: enum — «a fixed set of types that we know when our code is
  compiled»; trait-объект — когда «our library user [should] be able to
  extend the set of types»; у `dyn` «a runtime cost», и компилятор не
  встраивает метод.
  https://doc.rust-lang.org/book/ch18-02-trait-objects.html
- 18.3: у enum «every place that checks the value of the enum will need
  a `match` expression ... to handle every possible variant»; у State
  на trait-объектах новое состояние — новая структура.
  https://doc.rust-lang.org/book/ch18-03-oo-design-patterns.html

Роль rust-architect, пункт 1 проекта: места запуска, потребители
библиотеки, код разработки и следующий шаг (2026-12-08). Решение автора
после раскладки закрытого проекта, где число бинарников и крейтов
решили факты развёртывания, о которых архитектор не спросил.

- C4 model, deployment diagram: как экземпляры программ ложатся на
  «deployment nodes» среды.
  https://c4model.com/diagrams/deployment
- arc42, раздел 7: «Especially document the deployment view when your
  software is executed as distributed system», «document all relevant
  environments».
  https://docs.arc42.org/section-7/
- Fowler M. Yagni: «Yagni only applies to capabilities built into the
  software to support a presumptive feature, it does not apply to effort
  to make the software easier to modify». Отсюда граница правила: на
  один шаг вперёд проводятся только границы, кода под будущую функцию
  нет.
  https://martinfowler.com/bliki/Yagni.html

Карточка «Уровни крейтов» (rust-application-architecture,
boundaries.md) и блок уровней в `templates/ci/check.sh` (2026-12-08).
Личная конвенция автора по раскладке закрытого проекта: уровни `core`,
`io`, `app`, `bin`, `dev`, путь `crates/<уровень>/<имя>`, пакет
`<проект>-<уровень>-<имя>`, крейты одного рода в папке во
множественном числе, код стороны под фичей. Имя `dev` вместо `lab` и
бинарники разработки внутри `dev` — решения автора 2026-12-08: так
проверке уровней не нужен список имён бинарников.

Внешний источник советует другую раскладку, автор выбрал свою:

- matklad. Large Rust Workspaces: плоский `crates/*`, «tree structure
  tends to deteriorate over time, while flat structure doesn't need
  maintenance»; папка с именем крейта, «Don't succumb to the temptation
  to strip common prefix from folder names». Отдельная папка для части
  крейтов там же названа способом проверить, что одни крейты не берут
  другие.
  https://matklad.github.io/2021/08/22/large-rust-workspaces.html

Карточки «Значения среды в конфиге» и «Уровни крейтов», роль
rust-critic (2026-12-08). Решения автора после раскладки закрытого
проекта, где способ работы, зависящий от окружения, был зашит одной
реализацией: такой способ — вариант в конфиге; `app` берёт `io` через
контракт или крейт выбора, только когда реализацию выбирает конфиг или
следующий шаг добавляет вторую, иначе напрямую. Критик ставит
`blocking` и за невыполненное требование роли архитектора и проверяет
схемы, безопасность и план тестов.

Карточка «Уровни крейтов», место контракта `io` (2026-12-08). Решение
автора: контракт, который реализуют адаптеры одного рода, лежит в `io`
в папке рода (`crates/io/<род>/api`), а не в `core`. Причины: логика
`core` контракт не вызывает, порт потребителя (`app`) нельзя положить в
`app`, потому что `io` не берёт `app`, а `core` остаётся целиком
синхронным. В гексагональной и чистой архитектуре порт принадлежит
слою сценариев; здесь он опускается на ближайший уровень, который видят
и реализации, и потребители.

Карточка «Уровни крейтов», адаптер одной роли (2026-12-08). Решение
автора: адаптер, который нужен одной роли (вход клиента, выход сервера),
остаётся своим крейтом `io`, а не модулем крейта роли `app`. Другой
потребитель роли (приложение на телефоне со своим входом) берёт роль без
этого адаптера.

Карточка «Assert_cmd и predicates» (rust-testing, tooling.md), сценарий
из бинарников разных пакетов (2026-12-08). `escargot` 1.0.1 (crate-ci,
MIT OR Apache-2.0, rust-version 1.85) собирает бинарник другого пакета
и отдаёт путь к нему. `CARGO_BIN_EXE_<name>` Cargo задаёт только для
бинарников пакета, чьи тесты собираются.
https://docs.rs/escargot/1.0.1
https://doc.rust-lang.org/cargo/reference/environment-variables.html#environment-variables-cargo-sets-for-crates

Карточка «Structured tracing» (rust-application-architecture,
observability.md), поле ошибки (2026-12-08). Проверено на
tracing-subscriber 0.3.23: поле `error = &err as &dyn Error` fmt-слой
печатает как `error=<ошибка> error.sources=[<причины>]`, поле `%err`
печатает только верхнюю ошибку. Предложение подборщика из перемера.
https://docs.rs/tracing-subscriber/0.3.23/tracing_subscriber/fmt/format/struct.DefaultVisitor.html

Карточка «Проверка `unsafe` на всех значениях входа» (rust-unsafe,
safe-boundary.md), 2026-12-09.
- Kani (model-checking/kani, Apache-2.0), выпуск 0.68.0 от 2026-09-16:
  bounded model checker, проверяет UB, панику, переполнение и
  `assert!` на всех значениях `kani::any()`; Linux и macOS;
  конкурентность и `.await` вне модели; вызовы в C заменяются
  заглушками (`-Z stubbing`, нестабильно); `cfg(kani)` требует
  `check-cfg` в `[lints.rust]`.
  https://github.com/model-checking/kani
  https://github.com/model-checking/kani/blob/main/docs/src/rust-feature-support.md
  https://github.com/model-checking/kani/blob/main/docs/src/usage.md
  https://github.com/model-checking/kani/blob/main/docs/src/reference/experimental/stubbing.md
- Anneal (google/anneal, Apache-2.0, MIT или BSD-2-Clause): программа,
  спецификация и доказательство в Lean 4, проверка ядром Lean. На
  2026-12-09 alpha: x86-64 Linux с glibc, крейт без обычных
  зависимостей, Profile v1 только скаляры, ссылки, срезы и сырые
  указатели в экспериментальном Profile v2; FFI и asm задаются
  аксиомами.
  https://github.com/google/anneal
  https://github.com/google/anneal/blob/main/docs/alpha.md
- Aeneas (AeneasVerif/aeneas, Apache-2.0): переводит safe Rust через
  Charon в Lean, Coq, F*, HOL4; `unsafe` и конкурентность не
  поддерживаются.
  https://github.com/AeneasVerif/aeneas

rust-unsafe SKILL.md, шаг 3: Miri и вызовы в C-библиотеку, двойник C
API (2026-12-09). Miri не выполняет вызовы внешних функций без
поддержки в самом Miri; оба прогона архитектора на обёртке Cronet
отметили противоречие с требованием `cargo miri test` на весь крейт.
Контрактный тест двойника: один набор тестов против двойника и против
настоящей зависимости.
https://martinfowler.com/bliki/ContractTest.html

rust-application-architecture boundaries.md, «Значения среды в конфиге»
и «Уровни крейтов»: раздел общего файла конфига, который нужен одной
стороне (2026-12-09). Два критика замеров на закрытом проекте отметили,
что код стороны под фичей был описан только для общего крейта `io`, а
приём для чужого раздела при `deny_unknown_fields` не назван. Проба на
serde 1.0.230 и toml 1.2.3: поле `Option<serde::de::IgnoredAny>`
принимает раздел с любым содержимым и его отсутствие, неизвестное имя
раздела по-прежнему даёт `unknown field`.
https://docs.rs/serde/1.0.230/serde/de/struct.IgnoredAny.html
https://serde.rs/container-attrs.html#deny_unknown_fields

## Проход по замечаниям автора к коду (2026-12-21)

Замечания автора к коду закрытых проектов и правки карточек по ним.
Решения по коду принял автор, внешние источники только подтверждают
вывод.

Ядро, правило о `mod.rs`: тип или trait, названный как его
модуль-каталог. Clippy 0.1.100 (`cargo clippy --explain`):
`module_inception` советует выбрать для модуля более точное имя,
`module_name_repetitions` ссылается на стиль std (`io::Error`).
https://rust-lang.github.io/rust-clippy/master/index.html#module_inception
https://rust-lang.github.io/rust-clippy/master/index.html#module_name_repetitions

rust-code-style, «Значение собирается итераторами», поля формата одно
за другим. Заголовок кадра h2 пишется строкой на поле через `BufMut`;
`put_u16` по документации bytes пишет big-endian. Замер
`direct-frame-codec`: до правки 3 из 3 ответов раскладывали числа на
байты и склеивали части, после правки 3 из 3 пишут поле за полем.
https://github.com/hyperium/h2/blob/master/src/frame/head.rs
https://docs.rs/bytes/1.12.2/bytes/buf/trait.BufMut.html#method.put_u16

rust-application-architecture boundaries.md, «Уровни крейтов»: уровень
`core` для общей логики, правило одной роли в её `app`. Functional core
у Bernhardt означает код без ввода-вывода, а не отдельный крейт.
https://www.destroyallsoftware.com/talks/boundaries

rust-application-architecture boundaries.md, «Значения среды в
конфиге»: файл настроек с путём по умолчанию у программы, которую
запускают надолго. FHS 3.0 отводит `/etc` под настройки хоста, XDG
Base Directory отводит `$XDG_CONFIG_HOME` (по умолчанию `~/.config`)
под настройки пользователя. `etcetera` 0.11.0 и `directories` 6.0.0
(оба MIT OR Apache-2.0) отдают эти пути; на macOS `etcetera` умеет
XDG, `directories` берёт `~/Library/Application Support`.
https://refspecs.linuxfoundation.org/FHS_3.0/fhs/ch03s07.html
https://specifications.freedesktop.org/basedir-spec/latest/
https://crates.io/crates/etcetera
https://crates.io/crates/directories

rust-domain-modeling value-types.md, «Инварианты коллекций»: порядок
ключей словаря из файла. Проба 2026-12-21 на toml 1.2.3, serde_json
1.0.157, indexmap 2.15.0 (фича `serde`), разбор прямо в
`IndexMap<String, String>`: `toml` без `preserve_order` отдаёт ключи по
алфавиту, с `preserve_order` в порядке файла; `serde_json` отдаёт
порядок файла без фич (`preserve_order` у него касается только
`serde_json::Value`).
https://docs.rs/crate/toml/1.2.3/features
https://docs.rs/crate/serde_json/1.0.157/features

rust-testing SKILL.md: адреса и домены в тестах из значений для
документации. Домены `example.com`, `.test`, `.example` (RFC 2606, RFC
6761), IPv4 TEST-NET-1..3 (RFC 5737), IPv6 `2001:db8::/32` (RFC 3849).
https://www.rfc-editor.org/rfc/rfc2606
https://www.rfc-editor.org/rfc/rfc6761
https://www.rfc-editor.org/rfc/rfc5737
https://www.rfc-editor.org/rfc/rfc3849

rust-application-architecture runtime.md, «Порядок веток `select!`».
Документация tokio 1.55.0, `select!`, раздел «Fairness»: без `biased;`
проверка начинается со случайной ветки, с `biased;` ветки опрашиваются
сверху вниз, и справедливость обеспечивает автор кода (остановку
ставят выше потока, который готов всегда).
https://docs.rs/tokio/1.55.0/tokio/macro.select.html#fairness

rust-testing unit-tests.md, «Тесты и помощники по файлам» (2026-12-21).
Раскладка тестов в зрелых проектах, деревья репозиториев на 2026-12-21:
- Rust Book, гл. 11.3: `mod tests` в файле кода, помощники
  интеграционных тестов в `tests/common/mod.rs`;
- rust-lang/rust, tidy `unit_tests.rs`: вне std `#[test]` только в
  файлах `tests.rs`, `benches.rs` и каталогах `tests/`, `benches/`;
- rust-analyzer: 24 файла `tests.rs`; `ide-completion/src/tests.rs`
  держит `check` и фикстуры и объявляет 15 тем в `src/tests/`;
  общие помощники в крейтах `test-utils` и `test-fixture`;
- nextest: `cargo_config/mod.rs` объявляет
  `#[cfg(test)] mod test_helpers;` с функциями `pub(super)`;
- ripgrep: `#[cfg(test)] mod testutil;` в корне крейта `searcher`,
  `tests/util.rs`; quinn-proto: `src/tests/mod.rs` и `src/tests/util.rs`;
- cargo: крейт `cargo-test-support`; hickory-dns: `tests/test-support`;
- tokio, reqwest: `tests/support/`; rustls, sqlx-cli, tracing-core:
  `tests/common/mod.rs`.
Когда выносить помощников, решает замер 2026-12-22 на 92 тестовых
модулях рабочего проекта. Признак «помощник стоит между тестами»
срабатывает в 25 модулях, в 11 из них помощники занимают 13-43 строки.
Признак «свой тип с методами или реализацией trait-а» срабатывает в 12
модулях, помощников там от 35 до 613 строк.
https://doc.rust-lang.org/book/ch11-03-test-organization.html
https://github.com/rust-lang/rust/blob/main/src/tools/tidy/src/unit_tests.rs
https://github.com/rust-lang/rust-analyzer/blob/master/crates/ide-completion/src/tests.rs
https://github.com/nextest-rs/nextest/blob/main/nextest-runner/src/cargo_config/mod.rs
https://github.com/BurntSushi/ripgrep/blob/master/crates/searcher/src/lib.rs
https://github.com/quinn-rs/quinn/tree/main/quinn-proto/src/tests
https://github.com/rust-lang/cargo/tree/master/crates/cargo-test-support

rust-code-style, «Значение собирается итераторами», только имена в
литерале структуры (2026-12-22). Решение автора, внешнего источника нет.
Замер того же дня на 15 крейтах (tokio, hyper, h2, quinn-proto, rustls,
reqwest, axum, clap_builder, regex-automata, sqlx-core,
tracing-subscriber, ignore, globset, proptest, hickory-proto) показывает
обратное. Из полей вида `имя: значение` имена, литералы и поля занимают
32-65%, конструкторы и функции 6-43%, копии и преобразования 2-28%, `?` и
`.await` до 6%, вызовы с аргументами до 9%, то есть зрелый код вычисляет
прямо в литерале. Правило расходится с ним намеренно. Без него агент
пишет так же: в прогоне `direct-report-formats` от 2026-12-01 в рабочем
коде каждого из трёх ответов по четыре поля с вычислением. В тестах
правило то же: исключение для них автор рассмотрел и отклонил.

rust-code-style, «Константы рядом с местом использования», место
константы метода и числа в тестах (2026-12-22). Решения автора, внешнего
источника нет. Повод: девять замечаний ролей о том, что под константу
одного метода подходят оба правила карточки, а карточки rust-testing
просят держать вход теста на виду. Код, который автор уже принял: в
`cargo-playbook` на `1fce3d6` все 16 констант методов стоят в `impl` типа,
внутри метода ни одной; в тестах `rust/reference/` до этой правки 23
числа больше 9 стояли на месте вне макросов и ещё 16 в `assert_eq!`,
`json!` и других макросах, а в константы были вынесены `TOKEN` (его берут
несколько тестов файла) и `DEADLINE` (стоит и в `#[case(..)]`, и в теле
теста). `const` из тела теста не видна ни атрибуту `#[case(..)]` (rstest
0.28.0), ни стратегии `proptest!` (proptest 1.12.0): E0425.

Ядро, порядок ошибки и типа, которые называют друг друга (2026-12-22).
Решение автора: ошибка стоит над своим типом, даже если сама его
называет. Повод: четыре замечания ролей о том, что «ошибка над типом» и
«тип выше первого использования» вместе не выполнить. В 1010 crate из
локального реестра таких пар 42, в 13 выше стоит ошибка, в 29 тип, общей
нормы нет. В `rust/reference/` так стоят `TransactionIdError` и
`PercentageError`: их тексты берут константы своего типа.
`cargo playbook` 0.2.0 принимает порядок «ошибка выше», когда она
называет тип в объявлении, в том числе в `#[error(..)]`. Если тип назван
только в `impl` ошибки, 0.2.0 отмечает оба порядка (проверено на пробном
крейте), поэтому в шаге 4 rust-project-tooling сказано о пометке. После
выпуска с change `mutual-impl-order` тот абзац убрать.

rust-code-style, абзац о полных именах (2026-12-22). Решения автора: `sut`
остаётся именем проверяемого объекта, примеры карточек и эталон имён не
сокращают, в шаблон добавлен clippy `min_ident_chars` со значениями по
умолчанию (одна буква, разрешены `i`, `j`, `n`, `w`, `x`, `y`, `z`).
Проверено на clippy из Rust 1.100: параметр `f` в `impl Display` lint не
отмечает, `f: F` в обычной функции отмечает. Отмечает он и поля, типы,
константы, модули и привязки в образцах, а параметры типов, const generics
и lifetime пропускает.

rust-testing, `unit-tests.md`: `pub(super)`, фабрики и вложенные помощники
(2026-12-22). Решения автора по замечаниям ролей: тест вызывает и
`pub(super)`, если такую функцию вызывает рабочий код соседнего файла;
фабрика тестовых данных остаётся свободной функцией; помощник одного
теста стоит над тестами, когда вложенность отклоняет clippy. Последнее
проверено на clippy из Rust 1.100 с порогом шаблона (4): `for` в
помощнике внутри `#[tokio::test]` в `mod tests` lint отмечает, в обычном
тесте нет.

rust-application-architecture, «Паника при нарушенном инварианте», `unwrap`
в `const` (2026-12-22). Проверено на clippy из Rust 1.100: в значении
`const` и `static` и в блоке `const { .. }` `unwrap_used` и `expect_used`
молчат, а `#[expect(clippy::unwrap_used)]` на такой константе даёт
`unfulfilled_lint_expectations`. В теле `const fn` lint срабатывает.

rust-code-style, имена типов и термины (2026-12-22). Решение автора: правило
о полных именах относится и к типам с вариантами enum, слово предметной
области и принятое название сокращением не считаются. Повод: под прежний
текст не попадал `enum Op`, а под буквальный запрет попали бы `Sku`,
`DatabaseConfig` и `HCons` из эталона и карточек. Исключение для std
относится к тому же самому понятию: в std есть и `cfg!`, и параметр `op` у
`Result::map`, но настройку приложения и операцию клиента они не называют.

rust-testing, «Assert2 — проверки в тестах», список нарушивших (2026-12-22).
Решение автора по пяти замечаниям ролей. Проверено на assert2 0.4.1 с
lint-ами шаблона: `assert!(let [] = x.as_slice())` и `assert!(let None = x)`
печатают элементы, `is_empty()` и `iter().all(..)` только `false`, а
`x == []` не собирается для `Vec<&Line>` и `Vec<String>` (E0283: у ссылок и
`String` несколько `PartialEq`), для `Vec<Line>` собирается. Diff двух
наборов по 8 тел из 1000 случайных байт занял 2 секунды и 262 МБ, по 16
тел 8 секунд, 1 ГБ и 30 тысяч строк вывода (отладочная сборка). В 1010
crate из локального реестра нарушителей сравнивают с пустым набором и
печатают в сообщении около 380 проверок в 22 crate (328 из них в
stern4rust), а `iter().all(..)` или `any(..)` внутри `assert!` стоит
примерно в 300 проверках в 81 crate; счёт по регулярным выражениям.
Проверка длины добавлена после ревью: на пустом результате тест со списком
нарушивших проходит.

Там же исправлена причина, по которой в `proptest!` нужен `prop_assert!`.
proptest 1.12.0 перехватывает панику (`catch_unwind` в `runner.rs`) и
уменьшает пример так же: с `prop_assert!` и со std `assert!` минимум один,
`number = 1000`. Вывод занял 26 строк против 59.

rust-testing, «Проверяй публичное поведение», откуда брать ожидаемое
значение (2026-12-22). Решение автора по шести замечаниям ролей. О втором
вызове той же функции в свойстве: J. Hughes, «How to Specify It! A Guide to
Writing Properties of Pure Functions», TFP 2019,
https://research.chalmers.se/publication/517894/file/517894_Fulltext.pdf.
Раздел 4.3: метаморфное свойство проверяет одну функцию двумя связанными
вызовами. Раздел 2 советует не повторять код под тестом в проверке. Раздел
5.2: в опыте с внесёнными ошибками сверка с моделью находила их быстрее
постусловий и метаморфных свойств; опыт один, на двоичном дереве поиска.

rust-testing, «Проверяй публичное поведение», разбор в `build.rs`
(2026-12-22). Решение автора по замечанию ревьюера. Проверено на cargo
1.100: тест с `panic!` внутри `build.rs` набор не роняет; функция
`pub(super)` в общем файле проходит lint-ы шаблона в обеих сборках. После
правки только общего файла cargo пересобирает и запускает скрипт, отдельный
`rerun-if-changed` для него не нужен. В локальном реестре файл из `src/`
подключают 7 из 228 `build.rs`: `include!` в notify 9.0.0, oid-registry,
reed-solomon-novelpoly и target-lexicon, `#[path]` в portable-atomic и
readme-rustdocifier. В notify это разбор вывода `freebsd-version` с тестами
в `src/lib.rs`. Выбран `#[path]`: файл остаётся модулем со своей
видимостью, и его форматирует `cargo fmt`.

rust-testing, «Rstest — именованные параметризованные случаи», больше
четырёх параметров (2026-12-22). Решение автора по замечанию тестировщика:
шаблон задаёт `too-many-arguments-threshold = 4`, и функция с пятью
`#[case]` не проходит clippy. Проверено на rstest 0.28.0 с lint-ами шаблона:
вызов фабрики внутри `#[case(..)]` собирается и проходит. В локальном
реестре больше четырёх параметров у 22 функций с `#[case]` из 1393; порог
clippy по умолчанию равен 7.

rust-testing, «Параметризованные тесты», пара «да / нет» (2026-12-22).
Решение автора по замечанию исполнителя: карточка запрещала смешивать
сложные положительные и отрицательные сценарии и не говорила о простой паре.
Образец уже стоял в эталоне: `session_expires_at_its_deadline`.

rust-testing, «Rstest — именованные параметризованные случаи», без
`#[fixture]` (2026-12-22). Решение автора: две карточки советовали для общих
данных разное, `#[fixture]` и фабрику, остались фабрика и конструктор.
Проверено на rstest 0.29.1 с lint-ами шаблона и Rust 1.100.1. Под nextest
0.9.152 фикстура с `#[once]` на три теста создалась три раза, под
`cargo test` один: nextest запускает каждый тест своим процессом. Если имя
параметра не совпало с фикстурой, rustc пишет `cannot find module or crate`
и советует `cargo add`. Замечаний clippy нет ни у одного из вариантов.
Атрибуты фикстур: https://docs.rs/rstest/latest/rstest/attr.fixture.html.

Кто чем пользуется, счёт по регулярным выражениям. Поиск GitHub даёт около
12 тысяч файлов с `#[fixture]` и 75 тысяч с `#[case]`. В выборке из 161
репозитория (224 файла из этого поиска) фикстуру своего файла берут 1108
тестов: у 963 нет ни `#[case]`, ни `#[values]`, ни `#[files]`, у 806 все
фикстуры без параметров, своё значение через `#[with(..)]` передают 17.
cargo, jj, uv и zero-to-production создают окружение вызовом в теле теста:
`project()`, `TestEnvironment::default()`, `test_context_with_versions!`,
`spawn_app().await`. В тестах дополнения nushell фикстуру берут 9 тестов, а
`NuCompleter::new` вызывается в 130 местах; в vector фикстуры возвращают
готовые сообщения. В локальном реестре `#[fixture]` есть только у самого
rstest, `#[case]` ещё в 11 crate. В трёх проектах автора (155 файлов с
rstest) и в сохранённых ответах агентов (19 файлов) фикстур нет.

rust-testing, «Proptest — свойства и инварианты», свойство «разбор не
падает» (2026-12-22). Решение автора по замечанию ревьюера: карточка
называла отсутствие паники среди свойств и запрещала случайные байты для
узкого формата. Проба на proptest 1.12.0: разбор с заголовком из двух байт
и паникой в `split_at` сразу за ним, 256 случаев на прогон, без сохранения
найденных примеров. На случайных байтах тест нашёл панику в 0 прогонах из
100, на смеси в 100 из 100. Такую же смесь подают kodecs-srt 0.4.1
(`src/tests/hostile.rs`: любые байты, заголовок нужного вида, тело
рукопожатия) и parse-net 0.10.0 (`tests/properties.rs`: любые байты и байты
из разделителей грамматики). README самого proptest проверяет разбор даты
двумя свойствами: `doesnt_crash` на любой строке и `parses_all_valid_dates`
на строке по формату. Запись `let _ = Frame::parse(..)` не проходит lint-ы
шаблона (`let_underscore_must_use`, `let_underscore_untyped`),
`let _parsed = ..` проходит.

rust-testing, «Proptest — свойства и инварианты», проверка в ветке
(2026-12-22). Решение автора по замечанию ревьюера: карточки разрешали в
свойстве цикл и `iter()` и ничего не говорили про `if` и `match`. Проба на
proptest 1.12.0 с внесённой ошибкой для `people == 0`: одно свойство с `if`
нашло её в 0 прогонах из 100, отдельное свойство с `split(total, 0)` в 100
из 100 (256 случаев на прогон, без сохранения найденных примеров). В
локальном реестре 511 разных свойств в 36 crate: в 369 нет ни `if`, ни
`match`, проверка внутри ветки стоит не больше чем в 80, например в
`checked_div` у crypto-bigint; счёт по регулярным выражениям.

rust-testing, «Цель и выбор теста», требование, которое целиком выполняет
crate (2026-12-22). Решение автора по двум замечаниям ролей: порядок ключей
в сохранённом файле зависел от feature `preserve_order`, а предел размера
пакета задавала библиотека протокола. Прежний запрет тестировать настройку
derive и макросов остаётся. Проба на toml 1.2.3: без `preserve_order` крейт
собирается, тест с ключами `size`, `color` падает, а такой же с ключами по
алфавиту проходит, хотя порядок уже теряется. В локальном реестре
`preserve_order` включают 5 crate, теста на порядок ключей нет ни в одном.

rust-reviewer, сверка предложенной замены (2026-12-22). Решение автора по
замечанию из рабочей сессии: одно ревью просило заменить `assert!` в цикле
на три `let` и одну проверку кортежа, а следующее вернуло такой тест как
`blocking` по карточке «AAA и один act». Прогоном роли фраза не проверена.

rust-code-style, имена трейтов, модулей и констант (2026-12-22). Решение
автора: правило о полных именах относится и к ним. Повод: в проекте автора
в функции `sequence_number` смещение названо `SN_OFFSET`. `app` добавлен в
примеры принятых названий, так названы модуль эталона и уровень в карточке
«Уровни крейтов». Счёт по регулярным выражениям в 1022 crate локального
реестра, модули с полным и с сокращённым словом: `error` в 235 crate и
`err` в 8, `config` в 49 и `cfg` в 19, `context` в 32 и `ctx` в 4,
`request` в 27 и `req` ни в одном, `connection` в 24 и `conn` в 9. Наоборот
у `util` и `utils` (157 crate, `utility` и `utilities` в 7), у `args` и
`env`, которые так названы в std, и у `expr`.

rust-testing, «Integration tests одним бинарником», тест, который меняет
состояние всего процесса (2026-12-22). Решение автора: макрос, а не
отдельный файл на каждый такой тест. Повод: в проекте автора агент в трёх
файлах тестов писал повторный запуск своего бинарника руками
(`current_exe`, `--exact`, переменная окружения). Проба: движок помнит
первую настройку (`OnceLock`), два теста настраивают его по-разному. Без
атрибута упали 30 запусков из 30, с `--test-threads=1` 10 из 10, с
test-fork 0.1.8 ни один из 20; сто тестов с атрибутом заняли 0,02 с на
macOS. `#[test_fork::fork]` выше `#[case]` действует только на первый
случай, прямо над `fn` на все, в том числе вместе с `#[tokio::test]`; над
`#[tokio::test]` он не компилируется. Под nextest 0.9.152 тесты с атрибутом
тоже проходят. Таймаута у test-fork нет, вывод дочернего процесса тест не
получает.
rusty-fork 0.3.1 не взят: rustfmt не форматирует тесты внутри
`rusty_fork_test!`, а `async fn` макрос не принимает. Отдельный файл для
такого теста держат std (`library/std/tests/create_dir_all_bare.rs`,
`env_modify.rs`), tracing 0.1.45 и turmoil 0.7.2, wgpu запускает тесты
через nextest.
https://docs.rs/crate/test-fork/0.1.8
https://docs.rs/crate/rusty-fork/0.3.1
https://nexte.st/docs/design/why-process-per-test/

rust-testing, «Nextest test groups», и hook плагина (2026-12-22). Решение
автора по замечанию из рабочей сессии: карточка советовала группы и для
состояния процесса, а hook запускал `cargo test`, который
`.config/nextest.toml` не читает. Документация nextest относит группы к
общему ресурсу системы, к которому обращаются несколько процессов: у
каждого теста свой процесс. Проба на nextest 0.9.152: два теста занимают
одно «устройство» (каталог), под `cargo test` один из них падает, под
hook-ом с группой `max-threads = 1` проходят оба. `--no-tests pass` стоит
потому, что с 0.9.85 прогон, в котором нет тестов, завершается с кодом 4.
`cargo test --workspace --doc` в workspace без библиотек завершается с
ошибкой (cargo 1.100.1), поэтому hook смотрит на поле `doctest` в
`cargo metadata`.
https://nexte.st/docs/configuration/test-groups/
https://nexte.st/docs/running/

rust-testing, «Assert_cmd и predicates», программа, которая не завершается
сама (2026-12-22). Решение автора. Повод: в проекте автора агент собирал
аргументы сервера дважды, для `assert_cmd` и для `std::process::Command`,
а ревьюер не находил в карточке исключения для теста с сигналом. У
`assert_cmd::Command` 2.2.2 есть `assert`, `output`, `ok` и `unwrap`,
`spawn` нет. Файловые серверы miniserve и dufs запускают себя в тестах через
`std::process::Command` и останавливают в `Drop` (`kill`, затем `wait`).
Проба с одной функцией аргументов: сервер отвечает на запрос и остановлен
после теста, запуск с неверным адресом завершается с кодом 2, зависший
запуск обрывает `.timeout(..)`. В условие карточки добавлены скрипты
проекта: по слову «binary» агент не отнёс к ней тест скрипта и разбирал
его вывод руками.
https://docs.rs/assert_cmd/2.2.2/assert_cmd/cmd/struct.Command.html
https://doc.rust-lang.org/std/process/struct.Child.html
https://github.com/svenstaro/miniserve/blob/master/tests/fixtures/mod.rs
https://github.com/sigoden/dufs/blob/main/tests/fixtures.rs

rust-testing, «Проверяй публичное поведение», код под `cfg(target_os)`
(2026-12-22). Решение автора: одна фраза рядом с абзацем о `build.rs`, без
отдельной карточки. В проекте автора агент сделал так сам: замена нулевого
байта перед библиотекой журнала Android стоит в своём типе с тестами, под
`cfg` остался вызов библиотеки. В android_logger 0.15.1 код, который делит
запись на части, собирается под любую систему, под
`cfg(target_os = "android")` стоит функция с вызовом liblog, для остальных
систем вместо неё пустая. Ferrous Systems советует вынести вычисления
прошивки в отдельные крейты и тестировать их на обычной машине.
https://docs.rs/crate/android_logger/0.15.1/source/src/lib.rs
https://ferrous-systems.com/blog/test-embedded-app/

rust-testing, «Логирование в тестах», код, через который проходит каждая
запись (2026-12-22). Решение автора. Повод: в проекте автора писатель
журнала заменяет в записи нулевой байт, а по прежнему тексту карточки его
тесты проверяли отладочный журнал, то есть были лишними. Тесты
tracing-subscriber 0.3.24 подставляют вместо stderr буфер
(`MockMakeWriter`) и сверяют текст записи.
https://docs.rs/crate/tracing-subscriber/0.3.24/source/src/fmt/fmt_layer.rs

rust-testing, «Различай вход и исходящее взаимодействие», вызов, которого
быть не должно (2026-12-23). Решение автора. Повод: в проекте автора
требование задачи запрещает `Debug` вызывать чужой код через FFI, и тест это
сверяет, а по карточке такая проверка была лишней. Кеши проверяют себя так
же. В тестах http-cache-reqwest 1.0.0-alpha.11 сервер wiremock ждёт ровно
один запрос (`Mock::expect`), хотя клиент читает адрес дважды. В тестах moka
0.12.16 загрузчик второго потока задан как `|| unreachable!()`: если кеш его
вызовет, тест упадёт.
https://docs.rs/crate/http-cache-reqwest/1.0.0-alpha.11/source/src/test.rs
https://docs.rs/crate/moka/0.12.16/source/src/sync/cache.rs
https://docs.rs/wiremock/0.6.5/wiremock/struct.Mock.html

rust-application-architecture, «Значения среды в конфиге», выбор вместе с
объектом вызывающего (2026-12-23). Решение автора. Повод: в проекте автора
агент положил имя реализации в настройки, а саму реализацию принимал рядом
как `Option<Arc<dyn Trait>>`; под несовпадение двух частей появились две
ошибки. После перехода на enum, варианты которого держат объект, обе ушли.
В tokio-tungstenite 0.30.0 `connect_async_tls_with_config` берёт настройки в
`config`, а выбор TLS отдельным аргументом: enum `Connector` с вариантами
`NativeTls(TlsConnector)` и `Rustls(Arc<ClientConfig>)`. В quinn 0.11.12
`Endpoint::new` принимает `EndpointConfig` и рядом `Arc<dyn Runtime>`.
https://docs.rs/tokio-tungstenite/0.30.0/tokio_tungstenite/enum.Connector.html
https://docs.rs/tokio-tungstenite/0.30.0/tokio_tungstenite/fn.connect_async_tls_with_config.html
https://docs.rs/quinn/0.11.12/quinn/struct.Endpoint.html

rust-domain-modeling, «Поведение варианта в его типе», несколько `match` в
`impl` самого enum (2026-12-23). Решение автора. Повод: в проекте автора
ревьюер отметил, что карточка требует типов вариантов и для enum ошибки, у
которого рядом с `Display` один метод достаёт путь файла. У `ignore::Error`
0.4.35 пять методов с `match` по вариантам (`is_partial`, `is_io`,
`io_error`, `into_io_error`, `depth`), у `time::Month` 0.3.55 так написаны
`next` и `previous`. Пункт роли rust-critic про enum без полей поправлен под
эту же границу.
https://docs.rs/ignore/0.4.35/ignore/enum.Error.html
https://docs.rs/time/0.3.55/time/enum.Month.html

rust-domain-modeling, «Собственный trait» и «Несколько реализаций одного
поведения», форма набора вариантов (2026-12-23). Решение автора: форму
выбирает одна карточка, «Поведение варианта в его типе», и закрытый набор
сам по себе enum не требует. Повод: в проекте автора ревьюер получил для
одного выбора два ответа, `dyn Trait` и enum. Новых внешних источников нет,
признаки выбора из Rust Book записаны выше у этой карточки. В ролях
rust-architect и rust-critic сказано, что новый вариант enum и его ветки в
`match` не нарушают правило «следующий шаг не меняет готовое»: по букве
правила подходил только trait.

Ядро и роль rust-critic, trait с одной реализацией (2026-12-23). Решение
автора: чужую систему (вход клиентов, транспорт, чужой API) `app` берёт
через trait и при одной реализации, остальному trait ради одной реализации
не нужен. Раньше это стояло только в карточке «Уровни крейтов», а критик
считал такой trait ошибкой. В проекте автора у контракта входа, введённого
под одну реализацию, теперь две рабочие реализации и одна в тестах.

rust-application-architecture, «Уровни крейтов», описание уровня `io`
(2026-12-23). Решение автора: контракт адаптеров одного рода лежит в их
папке в `io`, даже если сам ввода-вывода не делает. Повод: в проекте автора
контракт по фразе про общий код без ввода-вывода положили в `core`, потом
перенесли к адаптерам, а контракты двух следующих родов создавали уже там.
Журнал назван и в описании уровня: раньше он был отнесён к `io` только
абзацем ниже. Новых внешних источников нет.

rust-application-architecture, «Уровни крейтов», чистое правило одного
крейта (2026-12-23). Решение автора: правило для `app` от 2026-12-21
распространено на `io`, а нужда нескольких крейтов считается вместе со
следующим шагом. Повод: в проекте автора роли не нашли в карточке места для
расчёта, который вызывает один крейт `io`. У hyper 1.13.1 расчёт окна по RTT
(`Bdp::calculate`) и у h2 0.4.21 учёт окна потока лежат модулями внутри
сетевого крейта; `s2n-quic-core` 0.93.0 вынесен отдельно, и его берут
`s2n-quic-transport`, `s2n-quic-platform`, `s2n-quic-xdp`. Ограничение:
запрет часов проверяется только на крейт целиком; у yamux 0.14.1 модуль
расчёта окна сам вызывает `Instant::now()`.
https://docs.rs/hyper/1.13.1/src/hyper/proto/h2/ping.rs.html
https://docs.rs/h2/0.4.21/src/h2/proto/streams/flow_control.rs.html
https://docs.rs/s2n-quic-core/0.93.0/s2n_quic_core/recovery/index.html
https://docs.rs/yamux/0.14.1/src/yamux/connection/stream/flow_control.rs.html

Шаблоны `core-clippy.toml` и `core-deny.toml`, шаги 3 и 5 «Базовой
настройки» rust-project-tooling: крейт контракта (2026-12-23). Решение
автора: контракт адаптеров, который сам не делает ввода-вывода, берёт те же
файлы, что крейт логики, а с типами tokio в сигнатурах только `clippy.toml`.
Причины запретов начинаются с `this crate`, чтобы файл копировался без
правок. Повод: в проекте автора в двух контрактах вручную переписали по 50
причин из-за слов `core is pure`, сами запреты подошли. Новых внешних
источников нет.

rust-dependency-selection, «Обновление зависимостей», и шаблон
`cargo-config.toml` (2026-12-24). Решение автора: зависимости всегда свежие,
выпуски моложе 7 дней не берутся. `registry.global-min-publish-age` стабилен
с Rust 1.100 (RFC 3923), в примерах RFC стоит 14 дней. Порог в 7 дней взят у
W. Woodruff: в 8 из 10 разобранных атак подменённая версия была опасна
меньше недели. Обновлять регулярно советует Cargo Book, а срок «раз в
неделю» и исключение для срочного исправления предложены здесь и одобрены
автором вместе с карточкой. Проверено на cargo 1.100.1: `cargo add` порог
соблюдает; `--precise` без `CARGO_RESOLVER_INCOMPATIBLE_PUBLISH_AGE=allow`
завершается ошибкой; общий `cargo update` откатывает версию, которую взяли в
обход порога (`etherparse` 0.21.2 -> 0.21.1, RUSTSEC-2026-0720 и 0721).
https://doc.rust-lang.org/stable/cargo/reference/config.html
https://doc.rust-lang.org/stable/cargo/reference/resolver.html
https://doc.rust-lang.org/stable/cargo/guide/continuous-integration.html
https://rust-lang.github.io/rfcs/3923-cargo-min-publish-age.html
https://blog.yossarian.net/2025/11/21/We-should-all-be-using-dependency-cooldowns

Шаблон `ci/check.sh`, hook и шаг 4 «Базовой настройки»
rust-project-tooling: крейт в `crates/core/<имя>` без своего `clippy.toml`
или `deny.toml` роняет проверку (2026-12-24). Решение автора. Повод: в
проекте автора новый крейт логики больше недели стоял без `clippy.toml`, и
вызовы `Instant::now()` в его тестах никто не заметил. Clippy ищет файл от
каталога крейта вверх и без своего берёт корневой, где время не запрещено;
`cargo deny` из `ci/check.sh` проверяет только крейты, у которых `deny.toml`
есть. Крейт `crates/core` без вложенного каталога и крейты контрактов в
`crates/io/` блок не проверяет.
https://doc.rust-lang.org/stable/clippy/configuration.html

rust-testing, «Тестовые данные из фабрики»: первый `Instant` в тестах крейта
логики (2026-12-24). Решение автора. Повод: `core-clippy.toml` запрещает
`Instant::now` во всём крейте, а отдельной настройки для тестов у lint-а
`disallowed_methods` нет, в отличие от `allow-unwrap-in-tests`. В std
`Instant` получают только из `Instant::now()` и сложением с `Duration`.
Проверено на clippy 0.1.100: с одной фабрикой и `#[expect]` на ней крейт с
файлом шаблона проходит clippy и тесты.
https://doc.rust-lang.org/stable/clippy/lint_configuration.html
https://doc.rust-lang.org/std/time/struct.Instant.html

rust-application-architecture boundaries.md, «Значения среды в конфиге»:
раздел без зависимостей своей стороны разбирается без фичи (2026-12-24).
Решение автора по замечанию ревьюера от 2026-12-11. Фича нужна, чтобы
бинарник другого места не подключал чужие крейты; если раздел их не требует,
она только скрывает от этого бинарника ошибки внутри раздела. Проба на serde
1.0 и toml 1.2: поле `Option<IgnoredAny>` принимает раздел с опечаткой в
имени поля и со строкой вместо числа, поле `Option<RetryConfig>` с
`deny_unknown_fields` на `RetryConfig` отвергает оба файла, а отсутствие
раздела принимают обе формы.
https://docs.rs/serde/latest/serde/de/struct.IgnoredAny.html
https://serde.rs/container-attrs.html#deny_unknown_fields
https://doc.rust-lang.org/stable/cargo/reference/features.html

rust-code-style, «Builder собирается цепочкой»: чужая структура с
`#[non_exhaustive]`, открытыми полями и без builder-а (2026-12-24). Решение
автора по замечанию R-28: в его проекте один метод заполнял настройки
DNS-клиента и собирал сам клиент. Проба на Rust 1.100: литерал с
`..Options::default()` вне крейта структуры даёт E0639, метод с
присваиваниями проходит clippy с группами `all` и `pedantic`. В
linkerd2-proxy поля `ResolverOpts` тоже заполняет отдельный метод
(`configure_resolver`), но он берёт `&mut ResolverOpts`, так требует его
trait. reqwest меняет одно поле через `options_mut()` builder-а прямо в
функции сборки. Ограничить изменяемость временем настройки советует Rust
Design Patterns.
https://doc.rust-lang.org/reference/attributes/type_system.html
https://rust-unofficial.github.io/patterns/idioms/temporary-mutability.html
https://github.com/linkerd/linkerd2-proxy/blob/main/linkerd/app/core/src/dns.rs
https://github.com/seanmonstar/reqwest/blob/master/src/dns/hickory.rs

rust-code-style, «Значение собирается итераторами»: `true` и `false` в
скобках (2026-12-24). Решение автора по вопросу ревьюера: в списке готовых
значений их не было. Rust API Guidelines (C-CUSTOM-TYPE) называют тот же
недостаток: по `Widget::new(true, false)` не видно смысла аргументов. Там
советуют свой тип вместо `bool`; имя через `let` нужно для чужих функций,
сигнатуру которых не изменить.
https://rust-lang.github.io/api-guidelines/type-safety.html#c-custom-type

rust-code-style, «Значение собирается итераторами»: свободная функция,
которая собирает чужой тип, не считается конструктором (2026-12-24). Решение
автора по вопросу ревьюера о `Arc::new(crypto_provider())`: по вызову
свободной функции не видно, собирает она значение или делает что-то ещё.
Метод к чужому типу не дописать, потому что inherent `impl` разрешён только
в крейте, где тип объявлен (E0116).
https://doc.rust-lang.org/error_codes/E0116.html
https://doc.rust-lang.org/reference/items/implementations.html#inherent-implementations

rust-domain-modeling value-types.md, «Единицы и время»: часы, которые
считают сон (2026-12-24). Решение автора по замечанию исследователя от
2026-12-12. Документация std не обещает, что `Instant` считает сон, и
называет `CLOCK_MONOTONIC` для Unix и `CLOCK_UPTIME_RAW` для Darwin; Android
пишет, что такие часы стоят в глубоком сне. Просьба о таймерах tokio, которые
считают сон, открыта с 2020 года, замена часов в std для Android закрыта без
слияния. У Mullvad свой `Instant` в крейте `talpid-time`. `boot-time` 0.1.3
(MIT, 2026-04): Linux, Android и OpenBSD через `CLOCK_BOOTTIME`, остальные
Unix через `CLOCK_MONOTONIC`; на FreeBSD эти часы сон не считают.
https://doc.rust-lang.org/std/time/struct.Instant.html
https://developer.android.com/reference/android/os/SystemClock
https://github.com/tokio-rs/tokio/issues/3185
https://github.com/rust-lang/rust/pull/132331
https://github.com/mullvad/mullvadvpn-app/blob/main/talpid-time/src/lib.rs
https://docs.rs/boot-time/0.1.3/boot_time/

rust-domain-modeling entities-and-states.md, «Typestate»: форма состояний
выбирается по общим методам, а не по полям (2026-12-24). Решение автора по
замечанию исполнителя от 2026-12-15: карточка велела брать generic при
одинаковых полях, а эталон `order.rs` держит две структуры с одним полем.
В rustls `ConfigBuilder<Side, State>` метод `provider()` написан один раз для
любого состояния, а данные шага лежат в типе состояния (`WantsVerifier`).
https://github.com/rustls/rustls/blob/main/rustls/src/builder.rs

rust-domain-modeling value-types.md, «Арифметика и сужающие
преобразования»: два случая, где допустимо `as` (2026-12-24). Решение автора
по замечанию исполнителя от 2026-12-16. `integer_widen_truncate`
(`truncate()`) в std 1.100 нестабилен, вызов методов `TryFrom` в `const`
тоже. Документация std описывает `as` между целыми как отбрасывание старших
битов.
https://github.com/rust-lang/rust/issues/154330
https://doc.rust-lang.org/reference/expressions/operator-expr.html#numeric-cast
https://rust-lang.github.io/rust-clippy/stable/index.html#cast_possible_truncation

rust-domain-modeling, «Невозможные исходы» и «Phantom types»: `!` вместо
`Infallible` и пустого enum (2026-12-24). Решение автора. `!` стабилен с Rust
1.100, `Infallible` стал его псевдонимом; документация std советует писать
`!` и предупреждает, что `Infallible` могут объявить устаревшим. Проба с
настройками шаблона на clippy 0.1.100: `enum Filled {}` отклоняет
`empty_enums` (в 1.100 группа pedantic, позже nursery, в шаблоне включены
обе), `struct Filled(!)` с `Debug` проходит и как публичный, и как приватный
маркер. Статья «Часть 1» советует `Infallible` и пустой enum: она написана до
1.100 и остаётся копией опубликованного текста.
https://doc.rust-lang.org/std/convert/type.Infallible.html
https://doc.rust-lang.org/std/primitive.never.html
https://github.com/rust-lang/rust/blob/master/RELEASES.md#version-11000-2026-11-12
https://rust-lang.github.io/rust-clippy/rust-1.100.0/index.html#empty_enums

rust-domain-modeling value-types.md, «Ненулевые и ограниченные числа»: ноль в
DTO и ненулевой `Duration` (2026-12-24). Решение автора по замечаниям
исполнителя и ревьюера от 2026-12-16 и подборщика от 2026-12-24. serde
разбирает `NonZero*` и отвечает на ноль `expected a nonzero u32`;
`tokio::time::interval` паникует с `period must be non-zero`.
https://docs.rs/serde/latest/serde/trait.Deserialize.html
https://docs.rs/tokio/latest/tokio/time/fn.interval.html

rust-domain-modeling, «Parse, don't validate» и «Стандартные traits»:
преобразование с потерей данных и сырые байты точной длины (2026-12-24).
Решение автора по замечаниям ревьюера и исполнителя от 2026-12-16, 12-17 и
12-23. Документация `From` требует преобразования без потерь и советует для
остальных именованный метод; `String::from_utf8_lossy` называет потерю в
имени. ed25519-dalek реализует `TryFrom<&[u8]>` для `SigningKey`; RustCrypto
держит `new_from_slice` в общем trait-е `KeyInit`, у своего типа ключа такого
trait-а нет.
https://doc.rust-lang.org/std/convert/trait.From.html#when-to-implement-from
https://doc.rust-lang.org/std/string/struct.String.html#method.from_utf8_lossy
https://docs.rs/ed25519-dalek/latest/ed25519_dalek/struct.SigningKey.html

rust-domain-modeling value-types.md, «Единицы и время»: слишком длинный
таймаут (2026-12-24). Решение автора по замечанию ревьюера от 2026-12-17.
Документация `Instant`: сложение паникует, если платформа не может
представить момент, на всех платформах спокойно помещается около ста лет.
tokio 1.55 в `timeout` складывает через `checked_add`, а задержку таймеров
ограничивает 30 годами (`src/time/mod.rs`).
https://doc.rust-lang.org/std/time/struct.Instant.html
https://github.com/tokio-rs/tokio/blob/tokio-1.55.0/tokio/src/time/mod.rs

rust-domain-modeling value-types.md, «Точные числа, float и секреты»: секрет
в форме UUID и значение, которому не место в журнале (2026-12-24). Решение
автора по замечаниям критика от 2026-12-12 и ревьюера от 2026-12-23.
secrecy 0.10.3 объявляет `SecretBox<S: Zeroize + ?Sized>`, `Eq` и `Hash` не
реализует; в uuid 1.30.0 среди features нет `zeroize`. Проба с настройками
шаблона: `SecretBox<Uuid>` не собирается, `SecretBox<[u8; 16]>` и ручной
`Debug` проходят clippy, значений в выводе нет.
https://docs.rs/secrecy/0.10.3/secrecy/struct.SecretBox.html
https://docs.rs/crate/uuid/1.30.0/features
https://doc.rust-lang.org/std/fmt/struct.DebugTuple.html#method.finish_non_exhaustive

rust-domain-modeling entities-and-states.md, «Одна операция на одну цель
клиента»: внешний вызов посреди операции (2026-12-24). Решение автора по
замечанию ревьюера от 2026-12-23 после сравнения подходов. Первый вариант
(решение, вызов, запись после ответа) отброшен: при таймауте чужая система
могла выполнить действие, а своей записи о нём нет.

- Mark Seemann: внешние действия стоят до и после чистой части, фаз с ними
  не больше двух.
  https://blog.ploeh.dk/2023/10/09/whats-a-sandwich/
- Vladimir Khorikov: домен не обращается к чужим процессам, решения делятся
  между доменом и контроллером; вариант с зависимостью внутри домена он
  разбирает и не советует.
  https://enterprisecraftsmanship.com/posts/domain-model-purity-completeness/
- Jérémie Chassaing: ядро возвращает внешние действия значениями, событие
  снаружи приходит новым входом.
  https://thinkbeforecoding.com/post/2021/12/17/functional-event-sourcing-decider
- Сага: заказ создаётся в состоянии `PENDING`, при неудаче сделанное
  отменяют компенсирующие действия.
  https://microservices.io/patterns/data/saga.html
- Brandur Leach: своя запись сохраняется до изменения чужого состояния,
  повтор идёт с ключом идемпотентности.
  https://brandur.org/idempotency-keys
- Бронь с подтверждением или отменой: Tentative Operation у Gregor Hohpe,
  двухфазный перевод в TigerBeetle, `reserve` и `Permit` в tokio.
  https://www.enterpriseintegrationpatterns.com/patterns/conversation/TryConfirmCancel.html
  https://docs.tigerbeetle.com/coding/two-phase-transfers/
  https://docs.rs/tokio/latest/tokio/sync/mpsc/struct.Sender.html#method.reserve
- sans-IO в Firezone: отправка отдаётся значением, состояние уже `Sent`.
  https://www.firezone.dev/blog/sans-io

rust-application-architecture runtime.md, «Выбор async»: порог для выноса
вычисления и семафор с разрешением внутри замыкания (2026-12-24). Решение
автора по замечаниям ролей от 2026-12-23.

- Документация tokio 1.55.0: начатый `spawn_blocking` отменить нельзя, для
  многих CPU-bound вычислений нужен семафор или другой ограничитель, предел
  потоков пула по умолчанию очень большой.
  https://docs.rs/tokio/latest/tokio/task/fn.spawn_blocking.html
- Исходник tokio 1.55.0: `src/net/addr.rs` ищет адреса через тот же
  `spawn_blocking`, `src/fs/mod.rs` пишет это же о файлах.
- Alice Ryhl, мейнтейнер tokio: не больше 10–100 микросекунд между `.await`,
  точное число зависит от приложения.
  https://ryhl.io/blog/async-what-is-blocking/

rust-application-architecture runtime.md, «Выбор async» и «Lifecycle фоновой
задачи»: свой поток для цикла на весь срок сервиса (2026-12-24). Решение
автора по замечаниям ролей от 2026-12-23. По просьбе автора пример упрощён,
а готовые crate проверены по исходникам.

- Документация tokio 1.55.0: для постоянных циклов нужен `thread::spawn`, а
  `spawn_blocking` рассчитан на работу, которая заканчивается.
  https://docs.rs/tokio/latest/tokio/task/fn.spawn_blocking.html
- Документация `tokio::sync::mpsc`: ограниченный канал tokio годится в обе
  стороны, синхронный код вызывает `blocking_recv` и `blocking_send`.
  https://docs.rs/tokio/latest/tokio/sync/mpsc/index.html
- Исходник tokio 1.55.0, `src/runtime/blocking/pool.rs`: без потока от ОС
  `spawn_blocking` паникует («OS can't spawn worker thread»).
- Alice Ryhl: отдельный поток для работы, которая не заканчивается.
  https://ryhl.io/blog/async-what-is-blocking/
- `sqlx-sqlite` 0.9.1, `src/connection/worker.rs`, и `tokio-rusqlite` 0.11.0:
  соединение SQLite живёт в своём потоке за каналом.
- `kameo` 0.22.2, `src/actor/spawn.rs`: `spawn_in_thread` запускает актор в
  своём потоке. В карточку не взят: при отказе ОС внутри стоит `unwrap()`, а
  на однопоточном runtime (он же по умолчанию у `#[tokio::test]`) вызов
  паникует.

rust-application-architecture runtime.md, «Graceful shutdown сервиса»:
обработчики сигналов до захвата порта (2026-12-24). Решение автора по
замечанию ревьюера от 2026-12-11.

- Документация tokio 1.55.0: `ctrl_c` регистрирует слушателя при первом poll
  future.
  https://docs.rs/tokio/latest/tokio/signal/fn.ctrl_c.html
- `signal(kind)` возвращает `io::Result<Signal>` без `.await` и ставит
  обработчик при вызове.
  https://docs.rs/tokio/latest/tokio/signal/unix/fn.signal.html
- Код автора: тип с `install` до захвата порта и `requested` для ожидания.

rust-application-architecture runtime.md, «Порядок веток `select!`»:
необязательный срок, бюджет tokio и общий счёт проверок (2026-12-24).
Решение автора по замечаниям ролей от 2026-12-15, 2026-12-16 и 2026-12-23.

- Документация tokio 1.55.0, `task::coop`: у задачи есть бюджет операций,
  после которого ресурсы tokio отвечают `Pending`; `unconstrained` его
  снимает.
  https://docs.rs/tokio/latest/tokio/task/coop/index.html
- Исходник tokio 1.55.0, `src/sync/mpsc/chan.rs`: `recv` проверяет бюджет
  через `poll_proceed`, `try_recv` нет.
- Документация `select!`: ветка выключается, если образец не подошёл; если
  выключены все ветки и нет `else`, макрос паникует. Выражение ветки с `if`
  вычисляется и при ложном условии.
  https://docs.rs/tokio/latest/tokio/macro.select.html
- `futures-util`, `OptionFuture`: для `None` future сразу даёт `None`.
  https://docs.rs/futures-util/latest/futures_util/future/struct.OptionFuture.html
- Проект автора: драйвер сессии закрывал её по тишине при ждущей датаграмме,
  а после первого исправления датаграммы из соседней ветки не входили в
  предел.

rust-dependency-selection preferred-crates.md, «Futures», и rust-code-style,
«Значение собирается итераторами»: общий предел, несколько ожиданий подряд и
feature `alloc` (2026-12-24). Решение автора по замечаниям ролей от
2026-12-12 и 2026-12-23.

- Исходник `futures-util` 0.3.34, `src/stream/stream/mod.rs`: `buffered`,
  `buffer_unordered` и `for_each_concurrent` стоят под
  `#[cfg(feature = "alloc")]`, `then` и `take` нет.
- Документация `tokio::sync::Semaphore`: предел одновременных операций,
  общий для задач.
  https://docs.rs/tokio/latest/tokio/sync/struct.Semaphore.html
- Документация `StreamExt::then` и `stream::poll_fn`.
  https://docs.rs/futures-util/latest/futures_util/stream/trait.StreamExt.html
- Проект автора: тесты носителя собирают датаграммы через
  `stream::iter(..).then(..)`.

rust/templates/cargo-workspace.toml, `trim-paths = "object"` в
`[profile.release]` (2026-12-24). Решение автора после выхода Rust 1.101.

- Анонс 1.101: настройка убирает из собранных файлов абсолютные пути, в
  которых видны имя пользователя и домашний каталог.
  https://blog.rust-lang.org/2026/12/24/Rust-1.101.0/
- Документация Cargo: значение по умолчанию `none`; при debuginfo рядом с
  файлом появляется `*.trim-paths.json` с настоящими путями, его не
  публикуют; пути, которые добавляет компоновщик, не меняются.
  https://doc.rust-lang.org/stable/cargo/reference/profiles.html#trim-paths
- Проба: Cargo 1.100.0 останавливается с ошибкой «feature `trim-paths` is
  required», на 1.101.0 в файле нет ни одного пути из домашнего каталога, а
  паника показывает `src/main.rs:1:97`.
- Проект автора: образ, в котором собирается релиз, закреплял Rust 1.100.1,
  и сборка образа с этой настройкой не проходит. Комментарий в шаблоне
  поэтому называет и версию Rust в образе.

rust-code-style, «Значение собирается итераторами»: действие отдельно от
подсчёта, действие в условии `filter`, список у вызывающего кода, `*took`
как готовое значение (2026-12-24). Решение автора, находки 478, 481, 683,
684.

- Документация `Iterator::map`: для побочного действия идиоматичнее `for`,
  чем `map`.
  https://doc.rust-lang.org/std/iter/trait.Iterator.html#method.map
- Документация `tokio::select!`, раздел Cancellation safety: брошенная
  future теряет уже сделанное, если оно хранилось внутри неё.
  https://docs.rs/tokio/latest/tokio/macro.select.html#cancellation-safety
- Проба на tokio 1.55: поток даёт число в секунду, таймаут 3,5 с. Чтение в
  `&mut Vec` сохранило 1, 2 и 3, `try_collect` вернул только `Elapsed`.
- Clippy `unnecessary_filter_map` из шаблона отвергает
  `filter_map(|id| act(id).then_some(id))`, поэтому действие стоит в `map`,
  а отбор идёт следующим шагом. Образец карточки clippy принимает.

rust-code-style, «Builder собирается цепочкой»: `#[must_use]` на типе
builder-а и ответ HTTP без `Result` (2026-12-24). Решение автора, находки 479
и 495.

- Документация clippy: `return_self_not_must_use` предлагает атрибут на
  методе или на самом типе.
  https://rust-lang.github.io/rust-clippy/master/index.html#return_self_not_must_use
- Проба на Rust 1.101 с lint-ами шаблона: приватный builder без атрибута не
  даёт ни одного предупреждения, у типа с `#[must_use]` компилятор
  предупреждает `unused_must_use`.
- `reqwest` 0.13.5: `#[must_use]` стоит на типах `ClientBuilder` и
  `RequestBuilder`.
  https://github.com/seanmonstar/reqwest/blob/v0.13.5/src/async_impl/request.rs
- `axum-core` 0.5.6 и `tower-http` 0.7.1 собирают ответ через
  `Response::new` и `*response.status_mut() = ..`.
  https://docs.rs/axum-core/0.5.6/src/axum_core/response/into_response.rs.html
- Документация `http`: `Builder::body` возвращает отложенную ошибку
  статуса или заголовка.
  https://docs.rs/http/latest/http/response/struct.Builder.html#method.body

rust/templates/ci/check.sh и `[workspace.metadata.korsai]` в
rust/templates/cargo-workspace.toml: шаг `korsai` с 12 правилами
(2026-12-29). Решение автора; версия 0.19.0 взята раньше семи дней с его
согласия.

- Репозиторий korsai: описание правил, `only` в
  `[workspace.metadata.korsai]`, пометка `korsai-ignore`, сборка из
  исходников на `nightly-2026-12-12`.
  https://github.com/PfauLabs/korsai/tree/v0.19.0
- Проба: в проекте с 12 нарочно сделанными ошибками каждое правило списка
  сработало один раз.
- `single-impl-trait` автор из списка убрал в тот же день: trait с одной
  реализацией он вводит намеренно. Осталось 11 правил.
- `cargo-playbook` korsai не заменяет. Проба: проект с пятью нарушениями
  (файл на 303 строки, 8 видимых элементов, три нарушения порядка) все 37
  правил korsai пропустили, `cargo playbook` 0.2.0 нашёл все пять. Предел
  `long-file` равен 2000 строк.
- Проект автора (100 тысяч строк), прогон с 13 правилами: 35 находок, 23 по
  делу, 1 спорная, 11 ложных. Шесть ложных дало `silent-error`; на трёх проектах оно ошиблось в
  9 случаях из 9, поэтому в список не вошло.
- Между 0.19.0 и 0.23.0 вышло пять версий за пять дней, `duplicate-body`
  меняло условия, поэтому версия закреплена.

## Общий замок hook и `ci/check.sh` (2026-12-29)

- Повод: 2026-12-24 полный прогон в одном worktree совпал с hook-ом в
  другом, загрузка дошла до 208, упал тест со сроком. Решение автора: общий
  замок, hook ждёт до пяти минут.
- `lockf(1)` из macOS и `flock(1)` из util-linux берут блокировку `flock(2)`:
  её держит открытый файл, поэтому после `kill -9` она снимается сама.
- Пробы на macOS (bash 3.2, dash), Ubuntu 24.04 и Debian: `{ ...; } 9>&-` в
  bash 3.2 передаёт сохранённый дескриптор дочерним процессам, и замок
  достаётся процессу, который оставил тест. При `exec lockf файл sh скрипт`
  сигнал снимает замок, а проверки идут дальше. Поэтому в `ci/check.sh`
  замок держит вспомогательный процесс, а hook закрывает дескриптор у каждой
  команды отдельно.
- `flock` из busybox не знает `-o`: проверки идут без замка с
  предупреждением.
- `systemMessage` понимают оба клиента; у Codex поле видно в
  https://github.com/openai/codex/blob/main/codex-rs/hooks/src/schema.rs

## Какие каталоги проверяет hook (2026-12-29)

- Подсчёт по журналам 220 запусков `rust-implementer` и `rust-tester` с
  правками кода: 133 писали вне каталога сессии. По `Write`/`Edit` с путём к
  `.rs` нашлись бы 50 из 133, вместе с каталогами, где роль запускала
  `cargo`, все 133. В 21 запуске `cargo` шёл в каталоге, где роль ничего не
  меняла: там она может получить ошибку чужой правки.
- 813 полных прогонов тестов ролями: медиана 16 с, 90-й процентиль 147 с,
  наибольший 377 с. Поэтому тесты идут целиком, без выбора крейтов.
- Поле `cwd` hook-а: рабочий каталог на момент вызова, у субагента это
  каталог сессии. — https://code.claude.com/docs/en/hooks.md
- Похожие hook-и: проверка только изменённого за сессию
  (https://raw.githubusercontent.com/abranchesia/doneguard/HEAD/README.md) и
  отказ от повтора для состояния, которое уже прошло
  (https://dev.to/whynext/i-stopped-trusting-the-agents-done-prove-it-a-verifysh-gate-25ci);
  прочитаны в пересказе поиска.
- Выбор крейтов через `rdeps()` nextest, как в CI Zed, отложен:
  https://git.secluded.site/zed/commit/356fb94cae3b9ed6f128a2a52fa66792ffe50580
- У Codex события `PostToolUse` в `codex/hooks.json` нет, там hook
  проверяет только workspace сессии.

## `allow-invalid` в шаблонах `clippy.toml` (2026-12-29)

- Восемь замечаний ролей (2026-12-04..23): clippy предупреждает о записи,
  чьей функции нет без feature библиотеки (`rand` 0.10, `uuid`, `time`).
- Проба на clippy 0.1.101: крейт, где у 12 библиотек включён минимум
  features, получал 21 предупреждение от `core-clippy.toml` и 3 от
  `clippy.toml`. С `allow-invalid = true`, который предлагает сам clippy,
  предупреждений нет, а вызов `rand::random()` по-прежнему отклоняется.
- У записей `std` ключа нет: такие пути есть всегда, и опечатку в них clippy
  назовёт.

## Разбор замечаний ролей: явные ошибки карточек (2026-12-29)

Около 60 замечаний ролей (2026-12-04..29) показали места, где карточки
противоречат друг другу, образец нарушает своё правило или описание
инструмента неверно. Новых правил этот проход не вводит. Факты, которые
проверены пробами (Rust 1.101.0, clippy 0.1.101):

- `core-clippy.toml` пропускал 21 вызов std, который читает часы, запускает
  поток или обращается к файловой системе (`Path::exists`,
  `Instant::elapsed`, `thread::Builder::spawn`); с новыми записями clippy
  отклоняет каждый.
- cargo-deny без `all-features = true` пропускает запрещённый crate за
  выключенной feature.
- `serde_json::Error` печатает неподходящее значение:
  `invalid type: string "hunter2", expected u32`.
- `cargo modules` 0.28 относит `impl From<Args> for Plan` из модуля `args` к
  модулю `plan` и сообщает о цикле.
- `tracing_subscriber::fmt()` 0.3.24 пишет в stdout; `EnvFilter` требует
  feature `env-filter`, в default её нет.
- `assert_cmd` 2.2.2: `cargo_bin` без переменной `CARGO_BIN_EXE_*` ищет файл в
  каталоге сборки и находит чужой бинарник, если он уже собран.
- `cargo add` 1.101 новую запись в `[workspace.dependencies]` не создаёт, а
  объявленную там подключает как `workspace = true`.
- `CloneableSecret` для `[u8; N]` не реализовать: готового impl нет (E0277),
  свой запрещён (E0117).
- Контракты эталона `ffi` (пробы под Miri, nightly 2026-11-29): вложенный
  `engine_scan` с тем же `matched` и перемещение `user_data` после
  регистрации обработчика дают UB, хотя прежний `# Safety` это разрешал.
- Стабильные ABI, которые вызывает C, перечислены в Rust Reference, раздел о
  внешних блоках. Эталон `tests/panic_guard.rs` их не перечисляет, а
  исключает `"Rust"` и `"custom"`.

## Сборка крейта отдельно от соседей (2026-12-29)

Решение автора: шаг `cargo hack clippy --workspace --each-feature` стоит в
`ci/check.sh`, hook его не запускает.

- Десять замечаний ролей (2026-12-04..23): общий крейт с features `client` и
  `server` собирался только вместе с обоими бинарниками.
- Cargo Book, «Feature unification»: при сборке нескольких крейтов features
  общей зависимости объединяются.
  https://doc.rust-lang.org/cargo/reference/features.html#feature-unification
- cargo-hack 0.6.48: `--each-feature` запускает команду для каждого крейта по
  очереди: без features, с каждой отдельно, с default и со всеми сразу.
  https://github.com/taiki-e/cargo-hack
- Проба на Rust 1.101.0: в workspace из трёх крейтов `cargo clippy
  --workspace --all-features` и тесты проходят, `cargo build -p client` падает
  с E0425, `cargo hack` находит ту же ошибку. `--all-targets` не добавлен:
  dev-зависимости тоже включают features и прячут забытую.

## Семь подсказок каталога и правило для подборщика (2026-12-29)

Решение автора: в каталог идёт crate, без подсказки о котором агент пишет своё
или ошибается; остальные предложения подборщика закрыты. Факты проверены
пробами на Rust 1.101.0:

- `serde_path_to_error` 0.1.20 добавляет к ошибке `serde_json` и `toml` путь
  `servers[1].port`; `config` 0.15 называет ключ сам.
  https://docs.rs/serde_path_to_error/0.1.20/
- `http-body-util` 0.1.5, `reqwest` 0.13.6: `Limited` вокруг тела ответа
  остановил gzip из 1004 байтов, который распаковывается в 1 000 000, на
  пределе 10 000. https://docs.rs/http-body-util/0.1.5/
- `url` 2.5.9 разбирает `example.test:443` со схемой `example.test`, а
  `/orders` и `example.test` отклоняет; `http` 1.6.0 принимает все три и
  сохраняет регистр хоста. https://docs.rs/url/2.5.9/
  https://docs.rs/http/1.6.0/http/uri/struct.Uri.html
- `tempfile` 3.27.0: после `persist` поверх файла с правами `0644` права
  `0600`; `persist_noclobber` вернул `AlreadyExists`.
  https://docs.rs/tempfile/3.27.0/tempfile/struct.NamedTempFile.html
- `libloading` 0.9.1: `Library::new` открывает с `RTLD_LAZY | RTLD_LOCAL`.
  Библиотека с недостающей функцией (macOS, сборка с `-no_fixup_chains`)
  открылась, и вызов уронил процесс (SIGSEGV); с `RTLD_NOW` ошибку вернуло
  открытие.
  https://docs.rs/libloading/0.9.1/libloading/os/unix/struct.Library.html
- `ipnet` 2.12.3 и `prefix-trie` 0.10.2: `10.0.0.0/8` не содержит
  `::ffff:10.1.2.3`, после `to_canonical()` содержит.
  https://docs.rs/ipnet/2.12.3/ https://docs.rs/prefix-trie/0.10.2/
- `governor` 0.10.4 и `leaky-bucket` 1.1.5 под остановленным временем tokio:
  `until_ready` ждал секунду по настоящим часам, `acquire_one` доли
  миллисекунды. Ключи `RateLimiter::keyed` удаляет только `retain_recent`.
  https://docs.rs/governor/0.10.4/
  https://docs.rs/leaky-bucket/1.1.5/

## Восемь подсказок об инструментах (2026-12-29)

Решение автора: в карточки внесены подсказки, без которых агент писал лишнее
или получал непонятную ошибку; `hex-literal` не внесён. Проверено пробами на
Rust 1.101.0:

- `proptest` 1.12: `impl<E: Error> From<E> for TestCaseError`; выражение с `{`
  внутри `prop_assert!` попадает в строку формата.
  https://docs.rs/proptest/1.12.0/proptest/test_runner/enum.TestCaseError.html
- `rstest` 0.29.1: `#[files]` без `#[dirs]` нашёл только файл, с `#[dirs]` файл
  и каталог. https://docs.rs/rstest/0.29.1/rstest/attr.rstest.html
- `assert_cmd` 2.2.2: `cargo_bin_cmd!` есть с 2.1.0; по исходникам runner из
  `CARGO_TARGET_<TRIPLET>_RUNNER` учитывает только `Command::cargo_bin`.
  https://docs.rs/assert_cmd/2.2.2/assert_cmd/cargo/index.html
- `rustix` 1 и `wait-timeout` 0.2.1: программа завершилась со статусом
  `signal: 15 (SIGTERM)`. `ChildExt::send_signal` в std пока нестабилен.
  https://docs.rs/rustix/1/rustix/process/fn.kill_process.html
  https://docs.rs/wait-timeout/0.2.1/
  https://github.com/rust-lang/rust/issues/141975
- `strum` 0.28: `from_repr(9)` вернул `None` для enum из двух вариантов.
  https://docs.rs/strum/0.28/strum/derive.FromRepr.html
- `rand` 0.10: `Bernoulli::new(1.5)` вернул `InvalidProbability`.
  https://docs.rs/rand/0.10/rand/distr/struct.Bernoulli.html
- `std::mem::DropGuard` стабилен с Rust 1.100.0.
  https://doc.rust-lang.org/std/mem/struct.DropGuard.html

## Байты из многих кусков (2026-12-29)

Решение автора: исключение из правила об итераторах для пачки кадров.

- Профиль сервера в проекте автора: побайтовый `flat_map(..).collect()` занимал
  около 27 % времени процессора, после копирования целыми кусками байты в сети
  те же.
- Проба на Rust 1.101.0 (Apple Silicon), 747 кусков по 1400 байт, по байту и
  целиком: `opt-level = 3` 0,02 и 0,02 мс, `opt-level = 2` 1,7 и 0,02 мс,
  `opt-level = "s"` 1,7 и 0,02 мс, dev 18,7 и 0,05 мс.
- `concat` у среза считает общую длину и копирует каждый элемент целиком.
  https://doc.rust-lang.org/std/primitive.slice.html#method.concat

## `significant_drop_tightening` отключена (2026-12-29)

Решение автора: в шаблоне `allow`, в карточке «Общее состояние и locks»
сказано, что проверка есть и почему она не используется.

- Проба на clippy 0.1.101: структура с `OwnedSemaphorePermit`, которую функция
  держит до конца `.await`, получает совет отпустить её раньше. Ту же
  диагностику получает `MutexGuard`, который держат во время долгого цикла:
  это полезная находка, её теперь ищет ревью.
- В проекте автора 24 ложных срабатывания на одну структуру с двумя permit.
- В rust-clippy 14 открытых issue с именем проверки, среди них 18188, 18187,
  17824, 17264, 12128.
  https://github.com/rust-lang/rust-clippy/issues/18188
- Проверку отключают `Cargo.toml` проектов egui, reth, oxc, foundry, rerun,
  pnpm (поиск по коду GitHub).

## Файлы с примерами в крейте логики (2026-12-29)

Решение автора: тест остаётся в крейте логики. Четыре замечания ролей: пример
карточки «Rstest `#[files]`» не проходил clippy с `core-clippy.toml`.

- `rstest` 0.29.1: `#[mode = str]` и `#[mode = bytes]` подставляют содержимое
  файла через `include_str!` и `include_bytes!`.
  https://docs.rs/rstest/0.29.1/rstest/attr.rstest.html
- Проба на Rust 1.101.0 с `core-clippy.toml`: встроенный файл, `#[mode = str]` и
  функция чтения с `#[expect]` проходят, `fs::read_to_string` в другом месте
  теста clippy отклоняет.

## Четыре правила для тестов (2026-12-29)

Решение автора по замечаниям ролей: имена у стратегий в кортеже, повтор списка
`#[case]`, `PartialEq` ради теста, feature `test-util`.

- `rstest_reuse` 0.7.2 выносит список случаев в шаблон `#[template]`; не
  подключается. https://docs.rs/rstest_reuse/0.7.2/
- Rust API Guidelines, C-COMMON-TRAITS: публичные типы сразу реализуют обычные
  трейты, в том числе `PartialEq`.
  https://rust-lang.github.io/api-guidelines/interoperability.html
- Feature `test-util` в tokio: в набор `full` она не входит.
  https://docs.rs/tokio/latest/tokio/#feature-flags
- Проба на Rust 1.101.0: после `derive(PartialEq)` пометка
  `#[expect(dead_code)]` на поле не выполняется; тест соседнего крейта видит
  метод за `test-util`, обычная сборка этого крейта собирается без feature.

## UniFFI: какие правила действуют на мост из макроса (2026-12-29)

Решение автора: одна карточка в rust-unsafe, `uniffi` только в крейте
библиотеки для приложения. Поводом стали 14 замечаний ролей (2026-12-12..17).

- `uniffi` 0.33.0 (последний выпуск): вызов идёт через `catch_unwind`
  (`uniffi_core/src/ffi/rustcalls.rs`); `custom_newtype!` раскрывается в
  `try_lift: |val| Ok(Ident(val))` (`uniffi_macros/src/custom.rs`); ошибка
  `try_lift` приводится к ошибке функции через `downcast`
  (`uniffi_core/src/ffi_converter_impls.rs`).
  https://docs.rs/uniffi/0.33.0/uniffi/
  https://mozilla.github.io/uniffi-rs/latest/types/custom_types.html
- Проба на Rust 1.101.0 с feature `macro-scaffolding`: крейт с
  `unsafe_code = "forbid"` собирается, clippy молчит, хотя развёрнутый код
  содержит `unsafe`; `custom_type!` для типа соседнего крейта без `remote` даёт
  E0210.
- Закрытый объект аргументом: issue 3034, открыта на 2026-12-29.
  https://github.com/mozilla/uniffi-rs/issues/3034
- Паника при сбросе async-future в 0.33.0 не ловится, а в `CHANGELOG.md`
  следующего выпуска исправлена, поэтому в карточку не внесена.
  https://github.com/mozilla/uniffi-rs/blob/main/CHANGELOG.md
- Отдельный крейт для моста: matrix-rust-sdk (`bindings/matrix-sdk-ffi`, но
  feature `uniffi` есть и у крейтов библиотеки), nym-vpn-client
  (`nym-vpn-lib-uniffi`). Bitwarden подключает `uniffi` в крейтах логики.
  https://github.com/matrix-org/matrix-rust-sdk
  https://github.com/nymtech/nym-vpn-client
  https://github.com/bitwarden/sdk-internal

## Rust вызывает чужую C-библиотеку (2026-12-29)

Решение автора: карточка о данных, которые Rust отдаёт библиотеке вместе с
callback-ом, и условие, когда библиотеку загружают через `dlopen`.

- Rustonomicon, «Asynchronous callbacks»: после уничтожения объекта Rust
  библиотека не должна вызывать callback.
  https://doc.rust-lang.org/nomicon/ffi.html#asynchronous-callbacks
- rusqlite отдаёт `Box::into_raw` вместе с функцией `free_boxed_value`.
  https://github.com/rusqlite/rusqlite/blob/master/src/functions.rs
- curl-rust вызывает `curl_easy_cleanup` в `Drop` владельца.
  https://github.com/alexcrichton/curl-rust/blob/main/src/easy/handler.rs
- Проба под Miri с двойником библиотеки, который вызывает callback из своего
  потока: владелец уничтожен раньше завершения, запуск вернул ошибку; утечек и
  чтения освобождённой памяти нет.
- `dlopen(3)`: `RTLD_LOCAL` не отдаёт символы библиотеки тем, которые загружены
  позже. https://www.man7.org/linux/man-pages/man3/dlopen.3.html
- Поводом для условия о `dlopen` стал проект автора: у двух библиотек совпали
  имена функций.

## Запрет BoringSSL рядом с OpenSSL (2026-12-29)

Решение автора: `boring-sys` и `btls-sys` запрещены в шаблоне `deny.toml`, сами
`wreq`, `boring` и `tls-parser` в каталог не внесены.

- Проба: проект с `boring` 5 и прежним шаблоном проходил
  `cargo deny check bans licenses advisories` без замечаний. С новым шаблоном
  его отклоняет запрет `boring-sys`.
- RustSec на 2026-12-29: каталогов `boring`, `boring-sys` и `btls-sys` нет, у
  `openssl-src` 25 записей, у `aws-lc-sys` пять.
  https://github.com/rustsec/advisory-db/tree/main/crates
- `boring-sys` 5.7.2 и `btls-sys` 0.5.6, оба MIT.
  https://github.com/cloudflare/boring https://github.com/0x676e67/btls

## Уровни крейтов: четыре уточнения (2026-12-29)

Решение автора по замечаниям ролей от 2026-12-08..09.

- Проба на Rust 1.101.0: `app` берёт dev-зависимостью крейт с fake, который
  зависит от `app`. Тест из `tests/` проходит, юнит-тест даёт E0308 и «there are
  multiple different versions of crate `app`».
- Проба на cargo-deny 0.22.2: `[[bans.features]]` с `deny = ["client"]` молчит,
  пока сервер включает только `server`, хотя соседний бинарник включает
  `client`, и даёт `feature-banned`, если `client` включил сам сервер.
  https://embarkstudios.github.io/cargo-deny/checks/bans/cfg.html
- Граница между настройкой адаптера и второй реализацией проходит по
  зависимостям, чистая логика стендов лежит в `dev`: решение автора.

## Семь коротких правил (2026-12-29)

Решение автора по замечаниям ролей. Проверено:

- `tokio` 1.55.1, `src/time/timeout.rs`: `poll` сначала опрашивает операцию,
  потом срок. Проба: `timeout_at` со сроком, который прошёл пять секунд назад, и
  `timeout(Duration::ZERO, ..)` возвращают `Ok` готовой операции.
  https://docs.rs/tokio/latest/tokio/time/fn.timeout.html
- `axum` 0.8.9, `src/serve/listener.rs`: после ошибки приёма соединения запись в
  журнал и пауза в одну секунду, предела попыток нет.
  https://github.com/tokio-rs/axum/blob/main/axum/src/serve/listener.rs
- Проба: trait с методом `fn load(&self) -> BoxFuture<'_, _>` вызывается через
  `Box<dyn Rates>`, реализация заканчивается `.boxed()`.
  https://docs.rs/futures/latest/futures/future/type.BoxFuture.html
- Момент не в `Duration`, место общей константы, выбор из двух равных crate и
  каталог `support/`: решение автора. Файл `limits.rs` из одной константы
  пропускают `cargo playbook` 0.2.0 и clippy с lint-ами шаблона.

## Инструмент со своим Cargo.lock (2026-12-29)

Решение автора: цикл в `ci/check.sh` по `git ls-files '*/Cargo.lock'`, hook его
не запускает. Поводом стало замечание ревьюера от 2026-12-16 о генераторе
привязок. Проверяет самотест `== tools with their own Cargo.lock` в
`check-templates.sh`.

- `cargo clippy --workspace` из корня не видит ошибку в таком инструменте.
- `cargo pkgid --locked` не замечает, что lock отстал от манифеста, а
  `cargo clippy --locked` падает (cargo 1.101).
- cargo-deny 0.22.2 с `--manifest-path` берёт `deny.toml` рядом с манифестом, а
  если его нет, то из текущего каталога.

## Проверки hook-а включает пользователь (2026-12-29)

Решение автора: плагином пользуются другие, поэтому без файла
`~/.local/state/rust-playbook/checks-enabled` hook не запускает ни clippy, ни
тесты. Ключ `hooks = true` приходит вместе с репозиторием, и одного его мало:
склонированный проект включал бы запуск своего `build.rs` сам. Списка доверенных
проектов нет: о доверии к папке спрашивают сами клиенты.

## Сравнение секретов (2026-12-30)

Решение автора: секрет, присланный снаружи, сравнивается через `ctutils`.
Поводом стало замечание подборщика о `expose() == expose()`.

- `ctutils` 0.4.9 (RustCrypto, Apache-2.0 OR MIT, rust-version 1.87): `CtEq` для
  срезов. Постоянное время обещано на `x86`, `x86_64` и `aarch64`, на
  остальных платформах это «best effort».
  https://docs.rs/ctutils/0.4.9/ctutils/
- `cmov` 0.5.4, `src/slice.rs`: срезы разной длины сравнение отвергает сразу.
  https://docs.rs/cmov/0.5.4/src/cmov/slice.rs.html
- `subtle` 2.6.1 вышел в 2024 году; у `digest` 0.11 `ctutils` стоит
  необязательной зависимостью.
  https://crates.io/crates/subtle
- `secrecy` 0.10.3 не реализует `PartialEq` для своих типов.
  https://docs.rs/secrecy/0.10.3/secrecy/struct.SecretBox.html
- Проба: `matches` из карточки даёт `true` для равной строки и `false` для
  отличия в последнем байте и для другой длины.

## Сравнение Arc (2026-12-30)

Поводом стало замечание подборщика о ручном `Arc::ptr_eq` в `PartialEq`.

- `Arc`, `impl PartialEq`: при `T: Eq` два `Arc` на одну аллокацию равны всегда.
  https://doc.rust-lang.org/std/sync/struct.Arc.html#method.eq
- `ArcEqIdent` в `rcs/arc.rs` и `RcEqIdent` в `rcs/rc.rs`: для `T: Eq` сначала
  `ptr_eq`, потом сравнение содержимого.
  https://github.com/rust-lang/rust/blob/1.101.0/library/alloc/src/rcs/arc.rs
- Проба на Rust 1.101: для одной аллокации `eq` содержимого не вызван ни разу,
  в структуре с derive тоже; если у `T` только `PartialEq`, вызван один раз.

## Anyhow в бинарном крейте (2026-12-30)

Решение автора. Поводом стали разные ответы ролей: для `TryFrom` настройки,
ошибку которой программа только печатает, одна завела `thiserror`, другая
оставила `anyhow`.

- README `anyhow`, «Comparison to thiserror»: `anyhow` для кода, которому не
  важен тип ошибки, `thiserror` для случая, когда вызывающий получает ровно то,
  что выбрал автор функции.
  https://github.com/dtolnay/anyhow#comparison-to-thiserror
- В `rust/reference/cli` стоят обе: `LedgerError` через `thiserror`, верхняя
  граница через `anyhow`.

## Накопление без цепочки (2026-12-30)

Поводом стали замечания о карточке «Значение собирается итераторами».

- `iter::successors`: каждый следующий элемент считается из предыдущего.
  https://doc.rust-lang.org/std/iter/fn.successors.html
- `syn::visit::Visit`: методы получают `&mut self` и ничего не возвращают,
  поэтому результат остаётся в поле.
  https://docs.rs/syn/latest/syn/visit/trait.Visit.html
- `pathfinding` 4.18.1 (2026-12-29, Apache-2.0/MIT, rust-version 1.88):
  `bfs_reach` отдаёт итератор по достижимым вершинам, начало входит в него.
  https://docs.rs/pathfinding/latest/pathfinding/directed/bfs/fn.bfs_reach.html
- `petgraph` 0.8.3: `Bfs::new(&graph, start).iter(&graph)` через trait `Walker`.
  https://docs.rs/petgraph/latest/petgraph/visit/struct.Bfs.html
- Проба: `bfs_reach`, `Bfs` и цикл с очередью дают одни и те же вершины в одном
  порядке. В `itertools` 0.16 обхода графа нет.

## Точный лимит вызовов (2026-12-30)

Решение автора: для точного лимита брать готовую библиотеку, а не хранить
времена вызовов самому. Поводом стало замечание подборщика о `governor`.

- `governor` 0.10.4: `per_minute(60)` разрешает всплеск в 60 вызовов и
  одновременно восстанавливает по одному в секунду.
  https://docs.rs/governor/0.10.4/governor/struct.Quota.html
- `tower-resilience-ratelimiter` 0.14.0 (2026-09-29, MIT OR Apache-2.0,
  rust-version 1.85): `WindowType::SlidingLog` хранит времена вызовов, часы
  `tokio::time`, окно по умолчанию `Fixed`.
  https://docs.rs/tower-resilience-ratelimiter/0.14.0/tower_resilience_ratelimiter/enum.WindowType.html
- Проба с остановленным временем, лимит 60 в минуту, самая загруженная минута:
  `per_minute(60)` 119 вызовов; `per_minute(50)` с `allow_burst(10)` 59;
  `SlidingLog` 60; `SlidingCounter` 87; `Fixed` 90.
- Не взяты: `async-rate-limit` 0.1.1 (последний выпуск в 2024 году, на каждый
  вызов отдельная задача tokio), `rate-net` и `throttle-net` (появились в 2026
  году, у репозиториев ноль и одна звезда).
  https://docs.rs/async-rate-limit/0.1.1/async_rate_limit/
  https://docs.rs/rate-net/latest/rate_net/
  https://docs.rs/throttle-net/latest/throttle_net/

## Proptest и зависание (2026-12-30)

Поводом стало замечание подборщика о свойстве, которое может зависнуть.

- `proptest` 1.12.0, `Config`: `max_shrink_iters` по умолчанию равен четырём
  числам случаев (256 x 4 = 1024), `max_shrink_time` задан в миллисекундах, `0`
  означает «без предела», начатый запуск он не прерывает.
  https://docs.rs/proptest/1.12.0/proptest/test_runner/struct.Config.html
- `rstest` 0.29.1: модуль `timeout` помечен `#[doc(hidden)]`, в теле `proptest!`
  его не использовать.
- Проба: ошибка на входе больше 1000, срок 20 мс на настоящих часах. Зависло 70
  запусков, с `max_shrink_time: 200` девять, но пример остался неупрощённым. На
  остановленных часах со сроком 60 секунд тест закончился меньше чем за 10 мс.

## Диапазон вместо двух полей (2026-12-30)

Замечание автора к коду (R-31): минимум и максимум лежали двумя полями своего
типа.

- `std::range::RangeInclusive`, стабилен с Rust 1.95: `Copy`, поля `start` и
  `last`. В документации сказано, что литерал `start..=last` создаст этот тип в
  одной из следующих редакций, а сейчас создаёт старый.
  https://doc.rust-lang.org/std/range/struct.RangeInclusive.html
- Проба на Rust 1.101: структура с таким полем получает `Copy` через derive,
  `contains` и `is_empty` работают, `RangeInclusive::from(1..=3)` компилируется.

## Новинки Rust 1.101 (2026-12-30)

Решение автора: внести четыре новинки, clippy 0.1.101 на старый способ не
указывает.

- Список стабилизированного: заметки к выпуску 1.101.0.
  https://doc.rust-lang.org/stable/releases.html
- `split_once` и `rsplit_once` у срезов.
  https://doc.rust-lang.org/std/primitive.slice.html#method.split_once
- `Vec::try_remove`: `None` вместо паники.
  https://doc.rust-lang.org/std/vec/struct.Vec.html#method.try_remove
- `SyncView`: всегда `Sync`, доступ к значению без `Sync` только через `&mut`.
  https://doc.rust-lang.org/std/sync/struct.SyncView.html
- `TryFrom<&[T]> for &[NonZero<T>]`: ошибка `TryFromIntError` без места нуля,
  пустой срез проходит (проба).
  https://doc.rust-lang.org/std/num/struct.NonZero.html
- Не внесены: `String::into_chars`, `CStr::display`, `field_with` у
  `DebugStruct`, `try_cast_aligned`: случай редкий или готовый способ уже есть.

## Уточнения каталога crates (2026-12-30)

- `tonic` 0.14: кодек `tonic_prost::ProstCodec` и `compile_protos` лежат в
  `tonic-prost` и `tonic-prost-build`, в `tonic-build` 0.14.11 prost нет.
  https://github.com/hyperium/tonic/blob/master/examples/helloworld-tutorial.md
  https://docs.rs/tonic-prost-build/0.14.11/tonic_prost_build/
- `FutureExt::shared` в `futures-util` 0.3.34 собирается с `std` либо с
  `alloc` и `spin` вместе (исходник, `src/future/future/mod.rs`).
  https://docs.rs/futures-util/0.3.34/futures_util/future/trait.FutureExt.html#method.shared

## Замена большого набора под замком (2026-12-30)

- `watch::Sender::send_replace` меняет значения местами под замком и отдаёт
  прежнее вызывающему; `send` без получателей возвращает `SendError` и
  значение не меняет.
  https://docs.rs/tokio/1.55.1/tokio/sync/watch/struct.Sender.html#method.send_replace
- Проба: `Drop` прежнего значения пробует прочитать новое из другого потока.
  При `*lock.write() = new` и при `RwLock<Arc<_>>` чтение ждёт, при
  `send_replace` и `ArcSwap::store` (arc-swap 1.9.5) проходит. Самое долгое
  ожидание читателя на `HashMap` из миллиона строк: `RwLock` 20-22 мс,
  `watch` 1-3 мкс, `ArcSwap` 2-11 мкс. `drop(mem::replace(..))` в одной
  инструкции с `write()` тоже уничтожает значение под замком.
- `arc-swap` в карточку не внесён: `watch` решает задачу без новой
  зависимости.

## Задача, которая останавливается вместе с владельцем (2026-12-30)

- `AbortOnDropHandle` в `tokio-util` 0.7.20: обёртка над `JoinHandle`,
  которая при уничтожении зовёт `abort`, реализует `Future`.
  https://docs.rs/tokio-util/0.7.20/tokio_util/task/struct.AbortOnDropHandle.html
- `abort` останавливает задачу, когда она в следующий раз отдаёт управление.
  https://docs.rs/tokio/1.55.1/tokio/task/index.html#cancellation
- Повод: в проекте автора шесть своих `Drop` с `abort()`.

## Порог регрессии скорости в CI (2026-12-30)

Решение автора: внести карточку. Baseline 2026-11-30
(`direct-ci-bench-gate`): без неё 0 из 3, с черновиком 3 из 3.

- Пороги, флаг `--callgrind-limits` и код выхода 3:
  https://github.com/gungraun/gungraun/blob/main/docs/src/regressions.md
- `--baseline` создаёт baseline, если его нет, `--save-baseline`:
  https://gungraun.github.io/gungraun/latest/html/cli_and_env/basics.html
- Action, который ставит Valgrind и `gungraun-runner` (только Linux):
  https://github.com/gungraun/setup-gungraun
- Прогон 2026-12-30 (gungraun 0.20.2, Valgrind 3.25.1, контейнер Alpine):
  без baseline код 0, тот же код 0 изменений и код 0, `trim` в фильтре слов
  +59% и код 3.
- 4,41% и 1,94%: Reichelt, Jung, van Hoorn, 2024.
  https://arxiv.org/abs/2411.05491
- Criterion в облачном CI:
  https://bheisler.github.io/criterion.rs/book/faq.html

## rust-unsafe, `manual-guarantees.md` (2026-12-30)

Решение автора: внести три карточки. Замер был только у первой
(`direct-ring-send`, 2026-12-01: условие верное 3 из 3, проверки нет ни в
одном ответе), вторая и третья внесены без замера.

- `MaybeUninit`, «Initializing a struct field-by-field»:
  https://doc.rust-lang.org/std/mem/union.MaybeUninit.html
- `ptr::addr_of_mut`, ссылка на незаполненный `bool` названа UB:
  https://doc.rust-lang.org/std/ptr/macro.addr_of_mut.html
- Reference, «Invalid values»; о ссылке на невалидное значение там сказано,
  что вопрос обсуждается:
  https://doc.rust-lang.org/reference/behavior-considered-undefined.html
- `Ord`, `Hash` и `ExactSizeIterator`, «must not rely on the correctness»:
  https://doc.rust-lang.org/std/cmp/trait.Ord.html
  https://doc.rust-lang.org/std/hash/trait.Hash.html
  https://doc.rust-lang.org/std/iter/trait.ExactSizeIterator.html
- Rustonomicon, «How Safe and Unsafe Interact»:
  https://doc.rust-lang.org/nomicon/safe-unsafe-meaning.html
- Флаг `-Zmiri-recursive-validation`: https://github.com/rust-lang/miri
- `static_assertions` 1.1.0:
  https://docs.rs/static_assertions/1.1.0/static_assertions/
- Проба 2026-12-30 (Rust 1.101.0, Miri на nightly, lint-ы `reference/ffi`):
  потерянный `T: Send` clippy видит у `Box<[UnsafeCell<Option<T>>]>` и не
  видит у `NonNull<T>`, doctest у `NonNull<T>` видит; `compile_fail` на
  непубличном типе проходит и при потерянном условии; ссылку на
  незаполненный `bool` Miri видит только с флагом; `set_len(items.len())`
  при неверном `len` Miri находит, вариант со счётчиком проходит.

## Hasher, время сборки, проверки на каждой системе (2026-12-31)

Решение автора: внести три карточки. Замер был только по hasher-у (вопрос 2
разбора Performance Book, спека §8): модель берёт быстрый hasher и пишет, что
HashDoS теперь невозможен.

- std `HashMap`, SipHash 1-3 и HashDoS:
  https://doc.rust-lang.org/std/collections/struct.HashMap.html
- foldhash, раздел «HashDoS resistance»: https://github.com/orlp/foldhash
- rustc-hash, README: https://github.com/rust-lang/rustc-hash
- `cargo build --timings`:
  https://doc.rust-lang.org/cargo/reference/timings.html
- The Rust Performance Book, «Compile Times» (внутренняя функция без
  дженериков, пример `std::fs::read`):
  https://nnethercote.github.io/perf-book/compile-times.html
- cargo-llvm-lines: https://github.com/dtolnay/cargo-llvm-lines
- Матрица в GitHub Actions:
  https://docs.github.com/en/actions/how-tos/write-workflows/choose-what-workflows-do/run-job-variations
- Проба 2026-12-31 (Rust 1.101.0): `hashbrown` 0.17 без указания hasher-а
  берёт `DefaultHashBuilder`, с `std::hash::RandomState` собирается; вызов
  несуществующей функции под чужим `cfg` clippy на своей системе не видит,
  с `--target aarch64-linux-android` находит (E0425).

## Squawk: проверка миграций PostgreSQL (2026-12-31)

Решение автора: добавить Squawk в шаблон (вопрос 1 разбора «Антипаттернов
PostgreSQL», спека §7, пункт 8).

- Squawk, список правил и настройки: https://squawkhq.com/docs/rules и
  https://github.com/sbdchd/squawk (проверен выпуск 2.77.0 от 2026-12-24)
- `CREATE INDEX CONCURRENTLY`, негодный индекс после сбоя и запрет внутри
  транзакции: https://www.postgresql.org/docs/18/sql-createindex.html
- `NOT VALID` и `VALIDATE CONSTRAINT`:
  https://www.postgresql.org/docs/18/sql-altertable.html
- `lock_timeout`:
  https://www.postgresql.org/docs/18/runtime-config-client.html
- SQLx, `-- no-transaction` и замок миграций (`pg_advisory_lock`):
  https://docs.rs/sqlx/0.9.1/sqlx/macro.migrate.html
- Проба 2026-12-31 (PostgreSQL 18.4, SQLx 0.9.1): обычный `SELECT` ждал 4 с за
  `ALTER TABLE`, который сам ждал долгого чтения. Два экземпляра с одной
  миграцией `CREATE INDEX CONCURRENTLY` при старте: на 2 млн строк второй
  получил `deadlock detected`, а индекс построился; на 6 млн строк
  `deadlock detected` получил первый, второй упал с `already exists`, индекс
  остался негодным, и следующий запуск тоже упал.

## Переезд миграций с Prisma на SQLx (2026-12-31)

Решение автора: карточка нужна, но сначала посмотреть, как это делают другие.
Готовой библиотеки для переноса истории Prisma в SQLx не нашлось; в самом SQLx
0.9 есть `Migrator::skip` и команда `sqlx migrate override skip`.

- `Migrator::skip`:
  https://docs.rs/sqlx/0.9.1/sqlx/migrate/struct.Migrator.html#method.skip,
  просьба о нём и повод (перенос миграций другого инструмента):
  https://github.com/transact-rs/sqlx/issues/3841
- Файлы Prisma как миграции SQLx, версия из `_prisma_migrations`:
  https://github.com/mxz7/lichess-puzzles-api/blob/main/src/db/migrate.rs
  (`skip`) и
  https://github.com/0PandaDEV/ziit/blob/main/server/utils/db.rs (строки в
  `_sqlx_migrations` вставлены вручную)
- Отказ при старте, если в базе не все миграции Prisma:
  https://github.com/Importantus/RSSwipe/blob/main/backend/crates/core/src/db.rs
- Другой путь, своя программа с историей в `_prisma_migrations`, чтобы старый
  сервис работал с той же базой:
  https://github.com/slopus/happy/blob/main/packages/happy-server-rs/src/db.rs
  и https://github.com/BerriAI/litellm/pull/55168 (на 2026-12-31 не влит)
- Слияние старых миграций в один файл только до версии, через которую обязаны
  пройти все установки (GitLab):
  https://docs.gitlab.com/development/database/migration_squashing/
- `prisma migrate deploy`, таблица `_prisma_migrations` и baseline:
  https://www.prisma.io/docs/orm/prisma-migrate/workflows/baselining
- Проба 2026-12-31 (PostgreSQL 18.4, SQLx 0.9.1, схема из 131 миграции
  Prisma): код карточки запущен на пустой базе и на базах, которые Prisma
  довела до 1, 2, 30, 60, 90, 110, 128 и 131 миграции, по два старта; схема
  всюду равна исходной. Пропущенная в середине или неизвестная миграция
  останавливает старт. Без `-- no-transaction` пустая база падает на
  `CREATE INDEX CONCURRENTLY`. Пустая база строится за 0,6 с из 131 файла и
  за 0,05 с из одного дампа. Адрес с `?schema=panel` подключается к `public`.

## cargo-vet: почему не берём (2026-12-31)

Решение автора: cargo-vet в шаблон не входит, причина стоит в карточке
«Обновление зависимостей».

- cargo-vet, запись проверки на каждую версию, исключения и импорт чужих
  проверок: https://mozilla.github.io/cargo-vet/

## Очередь задач в PostgreSQL (2026-12-31)

Решение автора: карточка с `riverqueue`. Повод: шесть ответов из шести в
`direct-report-queue` и `direct-session-webhooks` написали свою очередь.

- `riverqueue` 0.6.0, официальный клиент River для Rust (каталог `rust/` в
  репозитории River), первый выпуск 2026-10-07, MPL-2.0:
  https://github.com/riverqueue/river/tree/master/rust и
  https://docs.rs/riverqueue/0.6.0/riverqueue/
- `graphile_worker` 0.15.0, MIT, возврат задач убитого процесса включается
  отдельно:
  https://leo91000.github.io/graphile_worker_rs/guides/recovery.html
- `apalis-postgres` 1.3.0 и `apalis` 1.5.0, MIT:
  https://github.com/apalis-dev/apalis-postgres. Пауза `BackoffRetryPolicy`
  прочитана в исходнике `apalis/src/layers/retry/mod.rs`: это политика
  `tower::retry`, которая ждёт в процессе.
- Запись события вместе с изменением (transactional outbox) и повторы
  webhook в течение часов:
  https://encore.dev/articles/outgoing-webhook-delivery-system
- Догонять пропущенный период по отметке в базе:
  https://encore.dev/articles/idempotent-cron-jobs
- Пробы 2026-12-31 (PostgreSQL 18.4, SQLx 0.9.1). Все три очереди ставят
  задачу в чужой транзакции: после отката она не выполняется. Процесс убит
  посреди задачи: `riverqueue` со сроками по 10 с вернула её через 22 с,
  `graphile_worker` без `heartbeat_interval` не вернула и после сдвига всех
  времён в базе на сутки, с ним вернула через 31 с, `apalis-postgres` вернула.
  У `riverqueue` шесть одновременных `migrate_up()` на пустой базе дали пять
  ошибок, те же таблицы через миграции SQLx дали шесть успехов. Задача,
  убитая на единственной попытке, стала `discarded` без вызова обработчика.
  Код карточки запущен на этой базе.
- Прогон с карточкой 2026-12-31: `rust/evals/results/` (`report-queue-card`,
  `session-webhooks-card`), итог в спеке, п. 18. Пример `RetryPolicy` запущен:
  паузы 5, 10, 20 и 40 с.

## `jiff` вместо `chrono` (2026-12-31)

Решение автора: в новом коде `jiff`, `time` там, где он уже есть, `chrono` не
брать.

- `chrono` объявлен неподдерживаемым 2026-09-14:
  https://rustsec.org/advisories/RUSTSEC-2026-0543.html. Обсуждение, в котором
  мейнтейнер советует `jiff`: https://github.com/chronotope/chrono/issues/1768.
  Выпуск 0.4.46 от 2026-12-10 вышел с предупреждениями об этом.
- `jiff` 1.0.0 вышел 2026-11-15, `Zoned` переименован в `ZonedDateTime`:
  https://github.com/BurntSushi/jiff/blob/master/CHANGELOG.md
- Подмена типа в макросах SQLx описана в `reference.toml` крейта `sqlx-core`
  0.9.1 (раздел `macros.type-overrides`).
- Пробы 2026-12-31: `cargo deny check` с шаблоном падает на `chrono` и проходит
  на `jiff` 1.1.1. `query!` с `jiff-sqlx` 1.0.0 и SQLx 0.9.1 читает и
  принимает `timestamptz` на PostgreSQL 18.4. Clippy с путями
  `jiff::Timestamp::now` и `jiff::ZonedDateTime::now` находит оба вызова.

## Ловушки библиотек из находок (2027-01-01)

Решение автора: записать все 13 замечаний в существующие карточки. Каждое
проверено пробой или по исходнику.

- `jsonwebtoken` 12.0.0: по умолчанию `leeway` 60, `validate_nbf` false; токен
  через 30 с после `exp` принят, через 90 с отклонён. С `leeway = 0` принят
  токен, у которого `exp` равен текущей секунде.
- `config` 0.15.27: файл без прав с `required(false)` пропущен молча, с
  `required(true)` ошибка; вместо `app.conf` прочитан `app.conf.toml`.
- `tonic` 0.14.11: примечание у `Endpoint::timeout` в `endpoint.rs`:
  https://docs.rs/tonic/0.14.11/tonic/transport/struct.Endpoint.html
- `tonic-prost-build` 0.14.11: поле `emit_rerun_if_changed` нигде не читается,
  новое сообщение в `.proto` вне крейта в код не попало, со своей строкой
  `cargo::rerun-if-changed` попало. `skip_debug` передаётся в `prost-build`
  0.14.6, который убирает `Debug` у сообщения и у его `oneof`.
- `tokio-util` 0.7.20: `LinesCodec` отдал `PAY 20` без перевода строки, обёртка с
  `decode_eof` по умолчанию вернула `bytes remaining on stream`.
- `tower` 0.5.3: `call` без `poll_ready` у `ConcurrencyLimit` паникует.
- `tower-http` 0.7.1: `GZip` даёт 415, после приведения к нижнему регистру 200.
  Регистр не важен по RFC 9110, раздел 8.4.1.
- `serde_json` 1.0.158 с `preserve_order`: `remove("a")` дал `d, b, c`.
- `zeroize` 1.9.2: аллокатор пробы нашёл пароль в двух освобождённых буферах
  после `to_vec` и ни в одном после `to_writer` в готовую ёмкость.
- `url` 2 и `std`: `127.1`, `0x7f.1`, `2130706433` разобраны как `Host::Ipv4`, а
  `parse::<IpAddr>()` их отвергает.
- `cargo-deny` 0.22.2: `quinn-proto` 0.11.9 из git проходит, та же версия из
  реестра даёт 8 уязвимостей.

## Ошибки плейбука из находок (2027-01-01)

- `tracing-core` 0.1.37, `callsite.rs`, `Rebuilder::JustOne`: пока подписчик в
  процессе один, нужность записи спрашивают у подписчика текущего потока. Проба:
  поток без подписчика дошёл до записи первым, и тест с `set_default` её
  потерял; подписчик через `on_thread_start` получил запись из
  `spawn_blocking`.
- `cargo-machete` 0.10.1 без `--with-metadata` не назвал лишнюю
  dev-зависимость, с флагом назвал.
- `cargo test` 1.101.0 после `rsync -a` исходного файла запустил прежнюю
  сборку со сломанным кодом, после `touch` собрал заново.
- `clippy::non_canonical_partial_ord_impl` 0.1.101 отклонил `partial_cmp` с
  `let` и предложил `Some(self.cmp(other))`.

## Ловушки библиотек из находок, вторая часть (2027-01-01)

Проверено запуском, если не сказано другое.

- `serde_json` 1.0.158 и `ryu-js` 1.0.4: `7.0`/`7`, `1e-6`/`0.000001`,
  `1e+16`/`10000000000000000`.
- `reqwest` 0.13.6: в запросе по умолчанию нет `User-Agent`. Требование GitHub:
  https://docs.github.com/en/rest/using-the-rest-api/getting-started-with-the-rest-api
- `tower-http` 0.7.1: `//foo//` -> `/foo`.
- `tonic` 0.14.11: `Status::out_of_range` в `codec/decode.rs` (по исходнику);
  `max_connection_age_grace`: https://github.com/grpc/grpc-rust/issues/2905,
  исправление https://github.com/grpc/grpc-rust/pull/2877 не влито.
- `prost` 0.14.6 с `enable_type_names`: `full_name()` отдал `login.Login`.
- `tempfile` 3.27.0 с `rand_bytes(0)`: имя `app.lock`, права 600, второй вызов
  `AlreadyExists`, после drop файла нет. В документации этого нет.
- `tokio-stream` 0.1.19 без features: `ReceiverStream` доступен.
- `strum` 0.28.0: `prefix` и `const_into_str` работают вместе, `transparent` с
  `const_into_str` даёт E0015.
- `uuid` 1.30.1: `Uuid` принял все пять форм, `Hyphenated` две с дефисами.
- `jiff` 1.1.1: `{:.3}` дал `2026-12-31T10:00:00.000Z`. `time` 0.3.55:
  `Rfc3339` дал `2026-12-31T10:00:00Z`.
- `backon` 1.7.1: 150,000006 мс при множителе 1.5.
- `tokio-util` 0.7.20: `run_until_cancelled` и `DelayQueue` по документации,
  `JoinMap::abort` законченной задачи вернул `true`, `join_next` отдал `Ok(5)`.

## Заметки о библиотеках без карточки (2027-01-01)

Файл `crate-notes.md` в `rust-dependency-selection`. Проверено запуском, если не
сказано другое.

- `dialoguer` 0.12.1 с `console` 0.16.8 и `inquire` 0.9.5 на псевдотерминале:
  Ctrl+C, Escape, Ctrl+U, stdout в файл, stdin не терминал; `inquire` с features
  по умолчанию и с `console`.
- `glob` 0.3.4: `[^a]` совпал с `a` и `^`, не совпал с `b`; `.x*` с
  `require_literal_leading_dot` не нашёл `.xa`. Паника на имени не в UTF-8 видна
  в исходнике (`to_str().unwrap()`, `src/lib.rs`).
- `nftables` 0.6.3 и 0.7.0: запись `LT` и `GT` в JSON обеих версий; с 0.7.0
  программа вместо `nft`, которая пишет в stderr и выходит с кодом 1. Stderr в
  0.6.3 и отсутствие срока в обеих версиях видны в `helper.rs`.
- `procfs-core` 0.18.0: `cpuinfo` от aarch64 дал `None`, таблица маршрутов с
  метрикой `-1` дала ошибку целиком. `dev_status` по документации.
- Печать метрики в ядре, `%d` в 6.13 и `%u` в 6.14:
  https://github.com/torvalds/linux/blob/v6.13/net/ipv4/fib_trie.c,
  https://github.com/torvalds/linux/blob/v6.14/net/ipv4/fib_trie.c
- `sysinfo` 0.40.5, `unix/linux/cpu.rs`: имя по `CPU part` (по исходнику).

## Секрет как ключ множества (2027-01-01)

- crates.io хранит только SHA-256 токена (`HashedToken`):
  https://github.com/rust-lang/crates.io/blob/main/crates/crates_io_database/src/utils/token.rs
- Для длинного случайного секрета хватает SHA-256, медленный хеш не нужен:
  https://docs.sso.earthobservation.vam.wfp.org/architecture/decisions/adrs/0008-api-key-hashing
- Проба: `SecretString` в `HashSet` (`secrecy` 0.10.3) даёт E0277, нет `Eq` и
  `Hash`. `KeyDigest` и `AccessKey` из карточки собраны с lint-ами шаблона и
  запущены (`sha2` 0.11, `derive_more` 2.1.1, `zeroize` 1.9.2).
- `redact` 0.1.11: `Secret` умеет `Eq` и `Hash`, но память при drop сам не
  обнуляет.

## Паника фоновой задачи в логе (2027-01-01)

- `tracing-panic` 0.1.4, MIT OR Apache-2.0: https://docs.rs/tracing-panic
- Проба с `TaskTracker` (`tokio-util` 0.7.20): без обработчика паника задачи
  видна только текстом в stderr. С ним JSON-лог получил запись ERROR с местом
  паники, именем span-а и его полем.

## Фоновые задачи, которые живут вместе с сервисом (2027-01-01)

- `tokio-graceful-shutdown` 0.20.0, MIT OR Apache-2.0:
  https://docs.rs/tokio-graceful-shutdown. Пробы: ошибка и паника задачи
  останавливают остальные, код 1; SIGTERM, код 0; зависшая задача, ошибка после
  срока; ранний `Ok(())` сервис не останавливает. В лог попадает только верхний
  текст ошибки, с `{error:#}` попадает вся цепочка.
- `TaskTracker` и `CancellationToken` у Matrix Authentication Service:
  https://github.com/element-hq/matrix-authentication-service/blob/main/crates/cli/src/lifecycle.rs
- Нода Miden считает конец любой постоянной задачи ошибкой и останавливает
  остальные: https://github.com/0xMiden/node/blob/main/crates/utils/src/tasks.rs
- Neon завершает процесс, если упала важная задача:
  https://github.com/neondatabase/neon/blob/main/pageserver/src/task_mgr.rs
- Не взяты: `task-supervisor` 0.6.0 (перезапуск на месте; на crates.io от него
  никто не зависит) и `ractor` 0.16.7 (весь сервис становится акторами).

## Остановка зависшего теста в nextest (2027-01-01)

- https://nexte.st/docs/features/slow-tests/
- `cargo-nextest` 0.9.152: с `period = "3s"` и `terminate-after = 2` зависший тест
  остановлен через 6 с и назван `TIMEOUT`, второй тест прошёл; `overrides` с
  большим сроком дал тому же тесту закончиться.
- Включено у шести из десяти просмотренных проектов: Neon (60 с, 3),
  rust-analyzer (60 с, 5), Vector (30 с, 4), omicron, nextest, Materialize.

## Тесты каждого крейта отдельно (2027-01-01)

- Cargo складывает features выбранных пакетов:
  https://doc.rust-lang.org/cargo/reference/features.html#feature-unification
- Проба: крейт без `float_roundtrip` рядом с крейтом, который её включает.
  `cargo test --workspace` проходит, `cargo hack test --workspace` (cargo-hack
  0.6.48) падает; число `1.0000175854392759` через сборку `-p` выходит как
  `1.000017585439276`.
- Настройка Cargo `resolver.feature-unification = "package"` даёт то же, но пока
  только на nightly: https://github.com/rust-lang/cargo/issues/14774
- `rust/reference`, 107 тестов: 14 с против 9 с нуля, 1 с повторно.

## Cargo-shear вместо cargo-machete (2027-01-01)

- https://github.com/Boshen/cargo-shear, 1.14.1, MIT
- Лишнюю dev-зависимость `cargo-machete` 0.10.1 назвал только с
  `--with-metadata`, `cargo-shear` сразу. На рабочем проекте (41 крейт) machete с
  флагом дал шесть ложных срабатываний, shear одно.
- Ложное срабатывание `tonic-prost` с `include_proto!` повторено в маленьком
  проекте, запись в `ignored` его снимает.
- В CI его запускают uv и ruff:
  https://github.com/astral-sh/uv/blob/main/.github/workflows/check-lint.yml,
  https://github.com/astral-sh/ruff/blob/main/.github/workflows/ci.yaml

## Tonic: сроки потока и `skip_debug` (2027-01-01)

Проверено запуском на `tonic` 0.14.11 и `prost` 0.14.6.

- Три срока по 300 мс: вызов без ответа закончился через 301 мс, поток после
  первого сообщения молчал 2 с без ошибки.
- `skip_debug` вложенного сообщения даёт E0277 во внешнем, со своим `impl Debug`
  собирается.
- `2^-25`: std `{:e}` даёт `2.9802322387695313e-8`, `ryu-js` 1.0.4
  `2.9802322387695312e-8`.
