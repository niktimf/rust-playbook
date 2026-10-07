# rust-playbook

Личные Rust-конвенции для Claude Code и Codex: моделирование через типы(type driven development),
functional core / imperative shell, ФП-стиль, фиксированный стек тестирования(test driven development).
Один каталог `skills/` поставляется обоим клиентам; репозиторий одновременно
плагин и marketplace.

Статус: упаковка подключается в Claude Code и Codex; добавлены пять skills,
always-on правила, toolchain templates с самопроверкой, hooks с проверками
перед завершением работы агента и компилируемый reference-крейт.
Карточки ещё должны пройти baseline/eval-прогоны перед стабилизацией. Дизайн,
дорожная карта и открытые вопросы — в
[спеке](docs/superpowers/specs/2026-09-17-rust-playbook-design.md).

## Структура

```
.claude-plugin/   манифесты Claude Code и общий marketplace
.codex-plugin/    манифест Codex: skills, hooks, метаданные интерфейса
AGENTS.md          вход в общие инструкции репозитория для Codex
CLAUDE.md          общие инструкции, напрямую загружаемые Claude Code
templates/        эталонные конфиги тулчейна: lints, clippy, rustfmt,
                  toolchain, cargo-deny, CI
rules/            always-on ядро -> симлинк в ~/.claude/rules/
skills/           общие skills; статьи целиком — в references/ внутри skill
reference/        эталонный Cargo-крейт с каноническими примерами
agents/           субагенты
hooks/            проверки перед завершением работы агента (оба клиента)
notes/            заметки для человека
scripts/          установка интеграций, самопроверка шаблонов и hooks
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

Обновление установленного плагина:

```sh
# только для git-marketplace; локальный каталог читается напрямую
codex plugin marketplace upgrade niktimf
codex plugin remove rust-playbook@niktimf
codex plugin add rust-playbook@niktimf
```

Перед публикацией обновления нужно поднять `version` в
`.codex-plugin/plugin.json`.

Hooks плагина Codex запускает только после доверия: один раз открой `/hooks`
и подтверди их. Доверие привязано к хешу определения hook-а, поэтому после
изменения `hooks/codex-hooks.json` его нужно подтвердить заново.

Skills из общего каталога `skills/` автоматически доступны обоим клиентам.

Always-on правило Claude Code устанавливается отдельно и не перезаписывает
существующий файл:

```sh
sh scripts/install-claude-rules.sh
```

Codex получает то же ядро через hook `SessionStart`/`SubagentStart` в любом
Cargo-проекте.

Субагенты `rust-implementer` и `rust-reviewer` Claude Code получает из плагина.
Codex читает роли только из своего конфига, поэтому их ставит скрипт; он
повторяется после правок `agents/`:

```sh
bash scripts/install-codex-agents.sh
```

## Hooks

Перед тем как агент или субагент закончит работу, hook запускает
`cargo fmt --all --check`, clippy с `-D warnings` и тесты, если с начала
сессии или с последней успешной проверки менялись `.rs` или Cargo-файлы.
Провал возвращается агенту, и он исправляет код; повторно hook один и тот же
ход не останавливает. Проверки выполняют код проекта (build-скрипты,
процедурные макросы, тесты), поэтому они идут только в workspace, который
включил их в корневом `Cargo.toml`:

```toml
[workspace.metadata.rust-playbook]
hooks = true
```

Шаблон `templates/cargo-workspace.toml` уже содержит эту таблицу.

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
# hook на полезных нагрузках Claude Code и Codex
bash scripts/check-hooks.sh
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
