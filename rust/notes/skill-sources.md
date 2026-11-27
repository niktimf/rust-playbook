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
