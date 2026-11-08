# Выбор измерения

Справочник инструментов и границ применимости; самостоятельный поиск
неизвестного bottleneck ещё не проверен сравнительным прогоном этого skill.

| Наблюдение | Что исследовать | Подходящие инструменты и источник |
| --- | --- | --- |
| Дорога работа на CPU | Горячие стеки, вызываемые функции, долю исследуемого участка | [perf, samply, flamegraph](https://nnethercote.github.io/perf-book/profiling.html) |
| Высокая задержка при небольшом CPU time | Ожидание I/O, locks, очередей и планировщика; связь с запросом | [Off-CPU Analysis, Brendan Gregg](https://www.brendangregg.com/offcpuanalysis.html) |
| Горячие malloc/free или частые копирования | Места выделений, число alloc/realloc, объём и время жизни памяти | [DHAT, heaptrack и другие heap profilers](https://nnethercote.github.io/perf-book/profiling.html) |
| Нужно сравнить время готовой команды | Полный сценарий CLI, одинаковые аргументы и режим cache | [hyperfine](https://github.com/sharkdp/hyperfine) |
| Нужно сравнить функцию | Повторяемая работа и подготовка входа относительно таймера | [Criterion и benchmarking](https://nnethercote.github.io/perf-book/benchmarking.html) |

CPU-профиль показывает выполнявшуюся работу. Off-CPU-профиль дополняет его
временем блокировки потока. В async-приложении это измерение потока, а не
времени отдельной задачи. Суммарное время процесса само по себе не объясняет
задержку конкретного запроса.

## Подготовка профиля

Для оптимизированной сборки с плохо различимыми исходными строками доступны
`debug = "line-tables-only"` в Cargo profile; для некоторых способов сбора
стеков полезен `-C force-frame-pointers=yes`. Выбор зависит от profiler.
Диагностическая сборка и измеряемый production-артефакт должны быть явно
различимы: инструментация тоже может менять затраты.
Источники: [Profiling](https://nnethercote.github.io/perf-book/profiling.html),
[Cargo debug info](https://doc.rust-lang.org/cargo/reference/profiles.html#debug).

Установленный инструмент предпочтительнее установки нескольких profiler
ради одного опыта. Когда получить нужный профиль в этой среде нельзя,
в отчёте остаются доступные измерения и конкретный недостающий сигнал.

Примеры команд для уже установленных инструментов; имена приложения
и входного файла заменяются на реальные. Сборка выполняется вне замера:

```sh
CARGO_PROFILE_RELEASE_DEBUG=true cargo build --release --locked
samply record ./target/release/my_app input.dat
```

Альтернативный сбор стека на Linux через perf:

```sh
perf record --call-graph dwarf ./target/release/my_app input.dat
perf report
```

Источники команд: [samply](https://github.com/mstange/samply),
[Linux perf Examples](https://www.brendangregg.com/perf.html).
Для пары сохранённых артефактов с одинаковым входом:

```sh
hyperfine './baseline input.dat' './candidate input.dat'
```

Повторы и прогрев настраиваются под исследуемый сценарий:
[hyperfine usage](https://github.com/sharkdp/hyperfine#usage).

## Граница benchmark

- Подготовка входа, построение пула и прогрев входят в таймер только тогда,
  когда являются частью исследуемой пользовательской операции.
- Мутирующей функции нужен эквивалентный исходный вход на каждом повторе:
  например, повторная сортировка уже отсортированного массива — другая работа.
- Счётчик alloc/realloc, выделенные байты, peak/live memory и RSS — разные
  метрики. Уменьшение одного значения не доказывает улучшения остальных.
- Для throughput полезны разные размеры и распределения данных; для latency
  важны выбранные квантили и конкурирующая нагрузка. Один sample не задаёт
  стабильный процент ускорения.

Основание: [The Rust Performance Book — Benchmarking](https://nnethercote.github.io/perf-book/benchmarking.html).
Общие требования к profile/baseline уже описаны в карточке
[«Производительность»](../../rust-application-architecture/references/production-code.md#производительность),
а роли benchmark и coverage-инструментов — в
[rust-testing](../../rust-testing/references/tooling.md#criterion-cargo-llvm-cov-и-cargo-mutants--качество-suite).

Книги для углубления: [The Rust Performance Book](https://nnethercote.github.io/perf-book/)
и [Systems Performance, Brendan Gregg](https://www.brendangregg.com/systems-performance-2nd-edition-book.html).
