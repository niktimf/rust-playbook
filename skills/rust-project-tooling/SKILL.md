---
name: rust-project-tooling
description: Use when creating a Rust workspace or configuring its lint, formatting, dependency-policy, and CI checks.
---

# Rust project tooling

Машинно проверяемые соглашения закрепляй конфигурацией и CI, а не дублируй
прозой в проектных инструкциях.

## Базовая настройка

1. Перенеси секции из
   [workspace-lints.toml](../../templates/workspace-lints.toml) в корневой
   `Cargo.toml` и включи наследование lints в member-крейтах.
2. Скопируй [clippy.toml](../../templates/clippy.toml) в корень workspace.
3. Перенеси команды из [ci/check.sh](../../templates/ci/check.sh) в локальную
   проверку и CI после шага установки закреплённого toolchain.
4. Зафиксируй edition, MSRV и toolchain проекта. Не выбирай их за пользователя.
5. Настрой проверку advisories, лицензий, нежелательных crates/sources,
   дубликатов и неиспользуемых зависимостей. Не придумывай license allowlist и
   banlist: это решения конкретного проекта.
6. Добавь проектный тест границ зависимостей, если `core` должен быть свободен
   от network, process, database и runtime crates.

`clippy::cognitive_complexity` использует стандартный порог Clippy. Не задавай
`cognitive-complexity-threshold`, пока реальный код не показал необходимость
другого значения. При превышении сначала разделяй решения и эффекты и упрощай
ветвления; не нарезай функцию на бессмысленные helpers ради метрики.

Для feature-heavy библиотеки проверь значимые сочетания features. Обновление
toolchain, formatter-а или lint-набора делай отдельным изменением.
