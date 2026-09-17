# rust-playbook

Личные Rust-конвенции для Claude Code: моделирование через типы, functional core / imperative shell,
ФП-стиль, фиксированный стек тестирования. Репозиторий одновременно плагин и marketplace.

Статус: скелет. Дизайн, дорожная карта и открытые вопросы —
[docs/superpowers/specs/2026-09-17-rust-playbook-design.md](docs/superpowers/specs/2026-09-17-rust-playbook-design.md).

## Структура

```
.claude-plugin/   манифесты плагина и marketplace
templates/        эталонные конфиги тулчейна (lints, clippy.toml, deny.toml, CI)
rules/            always-on ядро → симлинк в ~/.claude/rules/
skills/           приёмы и решения; статьи целиком — в references/ внутри skill
reference/        эталонный Cargo-крейт с каноническими примерами
agents/ hooks/    ревьюер и автоматические проверки
notes/            заметки для человека
```

## Установка

```
/plugin marketplace add niktimf/rust-playbook
/plugin install rust-playbook@niktimf
```

Ставить на уровне пользователя. Обновление — вручную: `/plugin marketplace update niktimf`.

## Разработка

```sh
claude plugin validate .                            # манифест marketplace
claude plugin validate .claude-plugin/plugin.json   # манифест и содержимое плагина
claude --plugin-dir .                               # запуск с локальной копией; после правок — /reload-plugins
```

Правила работы над содержимым — в [CLAUDE.md](CLAUDE.md).
