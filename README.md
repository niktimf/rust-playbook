# rust-playbook

Личные Rust-конвенции для Claude Code и Codex: моделирование через типы(type driven development),
functional core / imperative shell, ФП-стиль, фиксированный стек тестирования.
Оба клиента используют общие `skills/`, `rules/`, `templates/` и `reference/`.
Их интеграции лежат в `vendors/`. Из репозитория можно установить плагин
через marketplace или собрать самостоятельный пакет для выбранного клиента.

Статус: упаковка подключается в Claude Code и Codex; добавлены семь skills
и черновик `rust-performance`,
always-on правила, toolchain templates с самопроверкой, hooks с проверками
перед завершением работы агента и компилируемый reference-крейт.
Агенты `rust-implementer` и `rust-reviewer` и eval-наборы в `vendors/`
проверяют, что правила доходят до субагентов. Дизайн,
дорожная карта и открытые вопросы — в
[спеке](docs/superpowers/specs/2026-09-17-rust-playbook-design.md).

## Структура

```
.claude-plugin/   манифесты Claude Code и общий marketplace
.codex-plugin/    манифест Codex: skills, hooks, метаданные интерфейса
AGENTS.md          общие инструкции репозитория для Claude Code и Codex
CLAUDE.md          импорт AGENTS.md для Claude Code
templates/        эталонные конфиги тулчейна: lints, clippy, rustfmt,
                  toolchain, cargo-deny, CI
rules/            always-on ядро, его отдаёт hook
skills/           общие skills; статьи целиком — в references/ внутри skill
reference/        эталонный Cargo-workspace с каноническими примерами,
                  крейт на роль: domain/, application/, ffi/ (C ABI и
                  unsafe); performance/ — пример замера
examples/         автономные примеры с собственным Cargo.toml
agents/           общие декларации ролей субагентов
hooks/            общая реализация проверок и загрузки правил
vendors/          hooks, упаковка, инструменты и eval-наборы по клиентам
evals/            общие кейсы в shared/ и локальные результаты в results/
notes/            заметки для человека
scripts/          установка интеграций, самопроверка шаблонов и hooks
tests/templates/  фикстура самопроверки шаблонов
```

Очередь материалов и готовые конспекты — в
[notes/materials/](notes/materials/README.md).

Содержательные точки входа:

- `rust-domain-modeling` — доменные значения, состояния и type-level contracts;
- `rust-code-style` — сбор значений, константы, комментарии и rustdoc;
- `rust-application-architecture` — core/shell, I/O, async, ошибки и логи;
- `rust-testing` — unit, test doubles и integration tests;
- `rust-dependency-selection` — выбор и обновление crates;
- `rust-project-tooling` — lints, форматирование, политика зависимостей и
  CI.
- `rust-unsafe` — `unsafe`, FFI и библиотека под C ABI.
- [rust-performance](skills/rust-performance/SKILL.md) — черновик: исходная
  реализация в сравнении, стоимость операций выбранного типа и справочник
  оптимизаций; сравнительный прогон с этим skill ещё не выполнен.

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
изменения `vendors/codex/hooks.json` его нужно подтвердить заново.

Skills из общего каталога `skills/` автоматически доступны обоим клиентам.

Always-on ядро `rules/rust.md` оба клиента получают через hook
`SessionStart`/`SubagentStart` в любом Cargo-проекте: и главная сессия, и
каждый субагент. Симлинк `~/.claude/rules/rust-playbook.md` из прошлых версий
больше не нужен: правило с `paths` грузится только при Read подходящего
файла, а субагенты часто читают код через shell. С симлинком ядро в главной
сессии может попасть в контекст дважды, поэтому его лучше удалить:
`rm ~/.claude/rules/rust-playbook.md`.

Декларации `rust-implementer` и `rust-reviewer` находятся в `agents/`.
После изменения деклараций обнови формы агентов Claude Code и роли Codex.

```sh
bash vendors/claude-code/render-agents.sh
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

Самостоятельные пакеты собираются из `vendors/common-files` и списка файлов
выбранной интеграции. Для сборки нужны Bash, `rsync` и GNU `mv`.
Eval-наборы лежат рядом с драйверами в `vendors/<имя>/evals/`. Кейсы из
`evals/shared/` использует оба клиента. Полный набор Claude Code запускается
через `bash vendors/claude-code/eval.sh` с флагами `claude plugin eval`.
Скрипт собирает временный пакет для прогона, результаты сохраняются в
`evals/results/`. Установочные пакеты включают автономный пример измерений,
на который ссылается карточка `rust-performance`.

```sh
packages=$(mktemp -d)
bash scripts/package-plugin.sh claude-code "$packages/claude-code"
bash scripts/package-plugin.sh codex "$packages/codex"
```

Для нового клиента добавь `vendors/<имя>/package-files` со списком его файлов
от корня репозитория и проверку собранного пакета. Ссылки из skills на
`reference/` и `templates/` работают в обоих пакетах.

```sh
# манифест marketplace
claude plugin validate .
# манифест и содержимое плагина
claude plugin validate .claude-plugin/plugin.json
# манифест, hooks и skills со стороны Codex
bash scripts/check-codex.sh
# шаблоны тулчейна и их синхронизация с reference/
bash scripts/check-templates.sh
# hook на полезных нагрузках Claude Code и Codex
bash scripts/check-hooks.sh
# эталонный workspace; крейт с unsafe ещё и под Miri
cargo clippy --manifest-path reference/Cargo.toml --workspace --all-targets --all-features -- -D warnings
cargo test --manifest-path reference/Cargo.toml --workspace
cargo +nightly miri test --manifest-path reference/Cargo.toml --package rust-playbook-reference-ffi
# C-заголовок reference/ffi совпадает с исходниками (нужен cbindgen 0.29.4)
(cd reference && h=$(mktemp) && cbindgen --config ffi/cbindgen.toml \
    --crate rust-playbook-reference-ffi --output "$h" \
    && diff -u ffi/include/engine.h "$h")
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

Правила работы над содержимым — в [AGENTS.md](AGENTS.md). Codex читает его
напрямую, Claude Code загружает через импорт `@AGENTS.md` в
[CLAUDE.md](CLAUDE.md). Общие инструкции редактируются в одном месте —
`AGENTS.md`.
