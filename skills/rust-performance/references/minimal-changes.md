# Настройки сборки и локальные правки

Кандидаты с небольшим изменением существующего кода. Таблицы помогают выбрать
опыт; готового универсального release-профиля здесь нет.

## Rust-исходники остаются прежними

| Кандидат | Что сравнить | Цена и ограничения |
| --- | --- | --- |
| `lto = "thin"` / `"fat"` | Время целевого сценария, размер бинарника, время линковки | Более агрессивная оптимизация не гарантирует лучший runtime. `false` допускает local ThinLTO; `"off"` отключает LTO |
| `codegen-units = 1` | Отдельный вариант относительно текущего числа units | Может улучшить runtime и ухудшить время сборки; взаимодействует с LTO |
| `target-cpu` / `target-feature` | Артефакт для согласованного набора deployment CPU | `native` означает CPU машины сборки; такой артефакт может требовать дополнительных инструкций |
| PGO | Сборку с профилем реальной нагрузки и независимые проверочные входы | Нужны instrumented build, сбор данных, `llvm-profdata` и финальная сборка; обучающая нагрузка влияет на результат |

Семантика настроек: [Cargo profiles](https://doc.rust-lang.org/cargo/reference/profiles.html#lto),
[rustc target CPU](https://doc.rust-lang.org/rustc/codegen-options/index.html#target-cpu),
[PGO workflow](https://doc.rust-lang.org/rustc/profile-guided-optimization.html).
Обзор компромиссов: [Build Configuration](https://nnethercote.github.io/perf-book/build-configuration.html).

Profile из Cargo.toml может переопределяться окружением и конфигурацией сборки.
Изменение `panic` или overflow checks меняет поведение программы; это отдельное
решение о контракте, даже при нулевом diff в Rust-исходниках.

## Меняется конкретный участок

| Кандидат | Наблюдаемый повод | Что учитывать |
| --- | --- | --- |
| Capacity, переиспользование буфера | Рост Vec/String даёт realloc или временные выделения | Реальное распределение размеров, удерживаемую capacity и время жизни буфера |
| Устранение временной коллекции или копии | Профиль указывает на создание/копирование промежуточных значений | Сохранение результата и владения, стоимость следующего этапа pipeline |
| Inlining, chunks | Горячий цикл и препятствие оптимизации в codegen | Изменение assembly, обработку хвоста, размер кода; `inline(always)` не является общим решением |
| `par_iter()` | Независимая CPU-работа с достаточной гранулярностью | Переданный бюджет workers, накладные расходы, порядок побочных эффектов и редукции |

Источники: [Heap Allocations](https://nnethercote.github.io/perf-book/heap-allocations.html),
[Inlining](https://nnethercote.github.io/perf-book/inlining.html),
[Rayon ParallelIterator](https://docs.rs/rayon/latest/rayon/iter/trait.ParallelIterator.html).
У Rayon порядок `sum` не определён; для f64 это существенно, когда контракт
требует прежнего порядка округлений. Малый diff не определяет допустимость
такого изменения. Условия выбора Rayon также есть в
[rust-dependency-selection](../../rust-dependency-selection/references/preferred-crates.md#rayon--cpu-bound-data-parallelism).
