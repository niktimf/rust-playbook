# rust-playbook

Личные Rust-конвенции для Claude Code и Codex: моделирование через типы(type driven development),
functional core / imperative shell, ФП-стиль, фиксированный стек тестирования(test driven development).
Один каталог `skills/` поставляется обоим клиентам; репозиторий одновременно
плагин и marketplace.

Статус: упаковка подключается в Claude Code и Codex, но содержательных skills
пока нет. Дизайн, дорожная карта и открытые вопросы — в
[спеке](docs/superpowers/specs/2026-09-17-rust-playbook-design.md).

## Структура

```
.claude-plugin/   манифесты Claude Code и общий marketplace
.codex-plugin/    метаданные интерфейса Codex (compatibility layer)
plugin.json       portable-манифест Agent Plugins для Codex
templates/        эталонные конфиги тулчейна (lints, clippy.toml, deny.toml, CI)
rules/            always-on ядро -> симлинк в ~/.claude/rules/
skills/           общие skills; статьи целиком — в references/ внутри skill
reference/        эталонный Cargo-крейт с каноническими примерами
agents/ hooks/    ревьюер и автоматические проверки
notes/            заметки для человека
```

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

Пока в `skills/` нет ни одного `SKILL.md`, установка проверяет только упаковку:
вызывать будет нечего. Первый skill добавляется один раз в
`skills/<имя>/SKILL.md` и автоматически попадает в оба плагина.

## Разработка

```sh
# манифест marketplace
claude plugin validate .
# манифест и содержимое плагина
claude plugin validate .claude-plugin/plugin.json
# compatibility-манифест Codex
python3 ~/.codex/skills/.system/plugin-creator/scripts/validate_plugin.py .
# запуск с локальной копией; после правок — /reload-plugins
claude --plugin-dir .
```

Минимальный общий frontmatter для будущего skill:

```markdown
---
name: type-driven-domain
description: Use when designing or changing domain types in a Rust project.
---
```

`name` должен совпадать с именем каталога. В теле skill следует использовать
нейтральные формулировки вроде «модель» или «агент», если шаг не специфичен для
Claude Code или Codex.

Правила работы над содержимым — в [CLAUDE.md](CLAUDE.md).
