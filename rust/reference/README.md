# Эталонный код

Cargo-workspace с крейтом на роль. Карточки skills ссылаются на эти файлы в
поле «Эталон». Один пример может служить нескольким skills: приложение
использует доменные типы, тесты проверяют и домен, и приложение.

- `domain/` — доменные типы и их тесты.
  - rust-domain-modeling: `src/value_types/`, `src/entities/`,
    `src/contracts.rs`, `src/delivery/` (поведение варианта в его типе),
    `src/advanced/` (`id.rs`, `checks/`, `events/`), `src/transaction.rs`,
    `src/stock.rs`, `src/sku.rs`. Модули-каталоги
    реэкспортируют элементы в `mod.rs`; каждый файл внутри отдаёт не больше
    5 элементов (`cargo playbook`).
  - rust-testing: integration tests одним бинарником
    `tests/integration_tests/main.rs`, модули `account.rs`, `stock.rs`,
    `credits.rs`, `delivery.rs`, `orders.rs`, `proofs.rs`, `tags.rs`,
    `errors.rs` в том же каталоге (параметризованные случаи на rstest).
  - rust-dependency-selection: `src/transaction.rs` (strum), ошибки через
    thiserror во всех модулях `src/`, `Price` над `rust_decimal::Decimal` в
    `src/value_types/price.rs`.
  - rust-application-architecture: `src/credits.rs` (решение `decide`),
    `clippy.toml` и `deny.toml` (карточки «Границы крейтов» и
    «Архитектурные ограничения»).
  - rust-code-style: `src/stock.rs` (`Order::check`), константы в
    `src/transaction.rs`, rustdoc в `src/value_types/percentage.rs`.
- `cli/` — бинарник `credits`, imperative shell над `domain`: `main.rs`
  только вызывает `app::run()`; `app.rs` включает `tracing` (`telemetry.rs`),
  ведёт прогон и выбирает код выхода, `cli.rs` разбирает аргументы,
  `ledger.rs` читает и пишет файл баланса.
  - rust-application-architecture: `src/`.
  - rust-testing: `tests/cli.rs` (black-box тест бинарника).
- `ffi/` — C ABI над набором правил, единственный крейт с `unsafe`; его тесты
  идут ещё и под Miri. `abi/exports.rs`, `abi/test_support.rs`,
  `status.rs` и `guard.rs` отдают больше 5 элементов и помечены
  `// cargo-playbook(file-api):` с причиной.
  - rust-unsafe: `src/`, `tests/panic_guard.rs`, `include/engine.h`,
    `cbindgen.toml`.
  - rust-testing: `src/abi/` (тесты и помощники в своих файлах),
    `src/rules.rs` (помощник над тестами).
- `performance/` — пример замера, не крейт.
  - rust-performance: `labels.md`.

Конфиги в корне (`Cargo.toml` с таблицами lint-ов, `clippy.toml`,
`deny.toml`, `rustfmt.toml`, `.cargo/config.toml`) — эталон
rust-project-tooling;
`scripts/check-templates.sh` сверяет их с `templates/`. Корневой
`clippy.toml` действует на крейты без своего: clippy ищет его и в
родительских каталогах. У `domain/`, functional core, свои `clippy.toml` и
`deny.toml` из шаблонов `core-clippy.toml` и `core-deny.toml`: первый
запрещает вызовы API эффектов, второй — инфраструктурные зависимости.
