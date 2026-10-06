# rust-playbook

Личные Rust-конвенции для Claude Code и Codex: моделирование через типы(type driven development),
functional core / imperative shell, ФП-стиль, фиксированный стек тестирования(test driven development).
Один каталог `skills/` поставляется обоим клиентам; репозиторий одновременно
плагин и marketplace.

Статус: упаковка подключается в Claude Code и Codex; добавлены пять skills,
always-on правила, базовые toolchain templates и компилируемый reference-крейт.
Карточки ещё должны пройти baseline/eval-прогоны перед стабилизацией. Дизайн,
дорожная карта и открытые вопросы — в
[спеке](docs/superpowers/specs/2026-09-17-rust-playbook-design.md).

## Структура

```
.claude-plugin/   манифесты Claude Code и общий marketplace
.codex-plugin/    метаданные интерфейса Codex (compatibility layer)
plugin.json       portable-манифест Agent Plugins для Codex
AGENTS.md          вход в общие инструкции репозитория для Codex
CLAUDE.md          общие инструкции, напрямую загружаемые Claude Code
templates/        эталонные конфиги тулчейна: lints, clippy, rustfmt,
                  toolchain, cargo-deny, CI
rules/            always-on ядро -> симлинк в ~/.claude/rules/
skills/           общие skills; статьи целиком — в references/ внутри skill
reference/        эталонный Cargo-крейт с каноническими примерами
agents/ hooks/    ревьюер и автоматические проверки
notes/            заметки для человека
scripts/          установка интеграций и самопроверка шаблонов
tests/templates/  фикстура самопроверки шаблонов
```

Содержательные точки входа:

- `rust-domain-modeling` — доменные значения, состояния и type-level contracts;
- `rust-application-architecture` — core/shell, I/O, async и production-код;
- `rust-testing` — unit, test doubles и integration tests;
- `rust-dependency-selection` — выбор и обновление crates;
- `rust-project-tooling` — lints, форматирование, политика зависимостей и
  CI.

## Установка в Claude Code

```
/plugin marketplace add niktimf/rust-playbook
/plugin install rust-playbook@niktimf
```

Ставить на уровне пользователя. Обновление — вручную: `/plugin marketplace
update niktimf`.

## Установка в Codex

```sh
codex plugin marketplace add niktimf/rust-playbook
codex plugin add rust-playbook@niktimf
```

Обновление marketplace и установленного плагина:

```sh
codex plugin marketplace upgrade niktimf
codex plugin remove rust-playbook@niktimf
codex plugin add rust-playbook@niktimf
```

Перед публикацией обновления нужно синхронно поднять `version` в `plugin.json`
и `.codex-plugin/plugin.json`.

Skills из общего каталога `skills/` автоматически доступны обоим клиентам.

Always-on правило Claude Code устанавливается отдельно и не перезаписывает
существующий файл:

```sh
sh scripts/install-claude-rules.sh
```

## Разработка

```sh
# манифест marketplace
claude plugin validate .
# манифест и содержимое плагина
claude plugin validate .claude-plugin/plugin.json
# compatibility-манифест Codex
python3 ~/.codex/skills/.system/plugin-creator/scripts/validate_plugin.py .
# шаблоны тулчейна и их синхронизация с reference/
bash scripts/check-templates.sh
# эталонный крейт
cargo clippy --manifest-path reference/Cargo.toml --all-targets --all-features -- -D warnings
cargo test --manifest-path reference/Cargo.toml
# запуск с локальной копией; после правок — /reload-plugins
claude --plugin-dir .
```

Минимальный общий frontmatter skill:

```markdown
---
name: type-driven-domain
description: Use when designing or changing domain types in a Rust project.
---
```

`name` должен совпадать с именем каталога. В теле skill следует использовать
нейтральные формулировки вроде «модель» или «агент», если шаг не специфичен для
Claude Code или Codex.

Правила работы над содержимым — в [CLAUDE.md](CLAUDE.md). Claude Code читает
его напрямую, Codex приходит в тот же файл через [AGENTS.md](AGENTS.md).
