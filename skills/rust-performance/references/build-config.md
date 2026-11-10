# Настройки сборки

Кандидаты без изменения Rust-исходников: меняются профиль сборки и флаги
компилятора. Список помогает выбрать опыт; готового универсального
release-профиля здесь нет.

- **`lto = "thin"` / `"fat"`.** Что сравнить: время целевого сценария,
  размер бинарника, время линковки. Цена и ограничения: более агрессивная
  оптимизация не гарантирует лучший runtime; `false` допускает local
  ThinLTO, `"off"` отключает LTO.
- **`codegen-units = 1`.** Что сравнить: отдельный вариант относительно
  текущего числа units. Цена и ограничения: может улучшить runtime и
  ухудшить время сборки; взаимодействует с LTO.
- **`target-cpu` / `target-feature`.** Что сравнить: артефакт для
  согласованного набора deployment CPU. Цена и ограничения: `native`
  означает CPU машины сборки; такой артефакт может требовать
  дополнительных инструкций.
- **PGO.** Что сравнить: сборку с профилем реальной нагрузки и независимые
  проверочные входы. Цена и ограничения: нужны instrumented build, сбор
  данных, `llvm-profdata` и финальная сборка; обучающая нагрузка влияет на
  результат.

Семантика настроек: [Cargo profiles](https://doc.rust-lang.org/cargo/reference/profiles.html#lto),
[rustc target CPU](https://doc.rust-lang.org/rustc/codegen-options/index.html#target-cpu),
[PGO workflow](https://doc.rust-lang.org/rustc/profile-guided-optimization.html).
Обзор компромиссов: [Build Configuration](https://nnethercote.github.io/perf-book/build-configuration.html).

Profile из Cargo.toml может переопределяться окружением и конфигурацией сборки.
Изменение `panic` или overflow checks меняет поведение программы; это отдельное
решение о контракте, даже при нулевом diff в Rust-исходниках.
