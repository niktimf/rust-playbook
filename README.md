# rust-playbook

Личные Rust-конвенции для Claude Code и Codex: моделирование через типы(type driven development),
functional core / imperative shell, ФП-стиль, фиксированный стек тестирования.
Общие материалы лежат в `rust/`, интеграции — в `claude-code/` и `codex/`.
Из репозитория можно установить плагин через marketplace или собрать
самостоятельный пакет для выбранного клиента.

Статус: упаковка подключается в Claude Code и Codex; добавлены семь skills
и черновик `rust-performance`,
always-on правила, toolchain templates с самопроверкой, hooks с проверками
перед завершением работы агента и компилируемый reference-крейт.
Роли `rust-researcher`, `rust-architect`, `rust-critic`,
`rust-dependency-scout`, `rust-implementer`, `rust-tester` и
`rust-reviewer` ведут работу от поиска чужого опыта до ревью, а
eval-наборы обоих клиентов проверяют, что правила доходят до
субагентов. Дизайн, дорожная карта и открытые вопросы — в
[спеке](rust/docs/superpowers/specs/2026-09-17-rust-playbook-design.md).

## Структура

```
rust/
├── skills/          общие skills с карточками и ссылками на эталоны
├── rules/           always-on ядро
├── templates/       конфиги тулчейна и CI
├── reference/       эталонный Cargo-workspace
├── examples/        автономные примеры
├── agents/          общие декларации ролей
├── hooks/           загрузка правил и проверки Cargo
├── evals/           общие кейсы в shared/ и локальные результаты в results/
├── notes/           исследования, источники и конспекты
├── docs/            дизайн и планы
├── scripts/         общие проверки и упаковка
└── tests/           фикстуры самопроверки шаблонов
claude-code/         hooks, агенты, eval-кейсы и отчёты Claude Code
codex/               hooks, установщик агентов, eval-кейсы и отчёты Codex
```

Корневые `.claude-plugin/` и `.codex-plugin/` содержат манифесты клиентов,
а `.github/` — CI репозитория. Очередь материалов и готовые конспекты лежат
в [rust/notes/materials/](rust/notes/materials/README.md).

Содержательные точки входа:

- `rust-workflow` — цепочка ролей от проекта до ревью;
- `rust-domain-modeling` — доменные значения, состояния и type-level contracts;
- `rust-code-style` — сбор значений, константы, комментарии и rustdoc;
- `rust-application-architecture` — core/shell, I/O, async, ошибки и логи;
- `rust-testing` — unit, test doubles и integration tests;
- `rust-dependency-selection` — выбор и обновление crates;
- `rust-project-tooling` — lints, форматирование, политика зависимостей и
  CI.
- `rust-unsafe` — `unsafe`, FFI и библиотека под C ABI.
- [rust-performance](rust/skills/rust-performance/SKILL.md) — черновик: исходная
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
изменения `codex/hooks.json` его нужно подтвердить заново.

Skills из общего каталога `rust/skills/` автоматически доступны обоим клиентам.

Always-on ядро `rust/rules/rust.md` оба клиента получают через hook
`SessionStart`/`SubagentStart` в любом Cargo-проекте: и главная сессия, и
каждый субагент. Симлинк `~/.claude/rules/rust-playbook.md` из прошлых версий
больше не нужен: правило с `paths` грузится только при Read подходящего
файла, а субагенты часто читают код через shell. С симлинком ядро в главной
сессии может попасть в контекст дважды, поэтому его лучше удалить:
`rm ~/.claude/rules/rust-playbook.md`.

Декларации ролей `rust-researcher`, `rust-architect`, `rust-critic`,
`rust-dependency-scout`, `rust-implementer`, `rust-tester` и
`rust-reviewer` находятся в `rust/agents/`.
После изменения деклараций обнови формы агентов Claude Code и роли Codex.
Перегенерируй роли Codex также при переносе каталога skills: в ролях записаны
абсолютные пути.

```sh
bash claude-code/render-agents.sh
bash codex/install-agents.sh
```

Роли могут собирать противоречия, которые нашли в самих карточках. По
умолчанию это выключено, и в ответах о карточках ничего нет. Чтобы включить,
создай файл, в который их записывать:

```sh
mkdir -p ~/.local/state/rust-playbook
touch ~/.local/state/rust-playbook/playbook-findings.md
```

Пока файл есть, `rust/hooks/findings-hook.sh` просит роли добавлять в отчёт
раздел «Замечания о плейбуке», а главную сессию переносить его строки в этот
файл. Чтобы выключить, убери файл. Изменение действует с новой сессии.

`rust-dependency-scout` берёт факты о crate из сети: `cargo info`,
`cargo search`, docs.rs и crates.io. Если эти команды не разрешены
заранее, Claude Code спрашивает подтверждение на каждую, а в `claude -p`
отказывает, и скаут остаётся без проверенных фактов; непроверенную замену
роль не предлагает. Разрешения для `settings.json`:

```json
{
  "permissions": {
    "allow": [
      "Bash(cargo info:*)",
      "Bash(cargo search:*)",
      "WebFetch(domain:docs.rs)",
      "WebFetch(domain:crates.io)"
    ]
  }
}
```

## Hooks

Перед тем как агент или субагент закончит работу, hook запускает
`cargo fmt --all --check`, clippy с `-D warnings`, тесты и `cargo
playbook` (размер файлов и порядок элементов), если он установлен, при
условии что с начала сессии или с последней успешной
проверки менялись `.rs` или Cargo-файлы. Тесты идут через nextest, если он
установлен и в workspace есть `.config/nextest.toml`, иначе через
`cargo test`.
Провал возвращается агенту, и он исправляет код; повторно hook один и тот же
ход не останавливает. У ролей, которые только читают (`rust-reviewer`,
`rust-critic`, `rust-dependency-scout`, `rust-researcher`), проверки не идут.
В Claude Code после роли, которая пишет код, hook проверяет и те workspace,
где она запускала `cargo` или записывала `.rs`: её задача часто лежит в другом
worktree, чем сессия. Файлы, которые не менялись после успешного `ci/check.sh`
или прошлой проверки, второй раз не проверяются.

Проверки выполняют код проекта (build-скрипты, процедурные макросы, тесты) с
правами пользователя и вне песочницы агента. Поэтому после установки плагина они
выключены. Чтобы их включить, один раз создай на своей машине файл:

```sh
mkdir -p ~/.local/state/rust-playbook
touch ~/.local/state/rust-playbook/checks-enabled
```

Чтобы выключить, удали его. С этим файлом проверки идут только в workspace,
который просит о них в корневом `Cargo.toml`:

```toml
[workspace.metadata.rust-playbook]
hooks = true
```

Шаблон `rust/templates/cargo-workspace.toml` уже содержит эту таблицу. Она
приходит вместе с репозиторием, поэтому в чужом проекте сначала посмотри на его
`build.rs` и тесты или удали её: если проверки на машине включены, hook
выполнит этот код.

Hook и `ci/check.sh` из шаблона занимают общий замок репозитория, один на все
его worktree: два полных прогона сразу замедляют друг друга, и тесты со сроком
падают. `ci/check.sh` ждёт, пока замок освободится. Hook ждёт до пяти минут,
потом пропускает проверки и пишет об этом пользователю; пропущенные файлы
проверит следующая остановка. Замок не видит `cargo test`, запущенный вручную.

В Claude Code отдельный hook не даёт записать `.rs` в Cargo-проекте, пока
в главной сессии или в субагенте не загружен тематический skill
rust-playbook: любой `rust-*`, кроме `rust-workflow`. Подходит и вызов
Skill, и skill, набранный через `/`. Hook проверяет главную сессию,
форки и встроенных субагентов `general-purpose` и `claude`; форку
достаточно skill главной сессии, потому что он наследует её контекст.
Роли `rust-playbook:*` загружают skills при старте и пишут сразу. Агенты
пользователя и других плагинов hook не проверяет: он не видит, может ли
такой агент загрузить skill или уже получил его при старте. Этот hook не
выполняет код проекта и поэтому действует в любом Cargo-проекте, без
`hooks = true`. Запись через shell и MCP-инструменты он не видит. В
Codex такого hook-а нет: его PreToolUse не передаёт тип роли, и загрузку
skill не видно ни в одном событии.

## Разработка

Самостоятельные пакеты собираются из `rust/package-files` и списка файлов
выбранной интеграции. Для сборки нужны Bash, `rsync` и `perl`.
Eval-наборы лежат в `evals/` каждого клиента, отчёты — в его `reports/`. Кейсы из
`rust/evals/shared/` использует оба клиента. Полный набор Claude Code запускается
через `bash claude-code/eval.sh` с флагами `claude plugin eval`.
Скрипт собирает временный пакет для прогона, результаты сохраняются в
`rust/evals/results/`. Установочные пакеты включают автономный пример измерений,
на который ссылается карточка `rust-performance`.

```sh
packages=$(mktemp -d)
bash rust/scripts/package-plugin.sh claude-code "$packages/claude-code"
bash rust/scripts/package-plugin.sh codex "$packages/codex"
```

Для нового клиента добавь каталог в корне, `package-files` со списком его
файлов от корня репозитория и проверку собранного пакета. Ссылки из skills на
`rust/reference/` и `rust/templates/` работают в обоих пакетах.

```sh
# манифест marketplace
claude plugin validate .
# манифест и содержимое плагина
claude plugin validate .claude-plugin/plugin.json
# манифест, hooks и skills со стороны Codex
bash codex/check-plugin.sh
# шаблоны тулчейна и их синхронизация с rust/reference/
bash rust/scripts/check-templates.sh
# hook на полезных нагрузках Claude Code и Codex
bash rust/scripts/check-hooks.sh
# эталонный workspace; крейт с unsafe ещё и под Miri
cargo clippy --manifest-path rust/reference/Cargo.toml --workspace --all-targets --all-features -- -D warnings
cargo test --manifest-path rust/reference/Cargo.toml --workspace
cargo +nightly miri test --manifest-path rust/reference/Cargo.toml --package rust-playbook-reference-ffi
# C-заголовок rust/reference/ffi совпадает с исходниками (нужен cbindgen 0.29.4)
(cd rust/reference && h=$(mktemp) && cbindgen --config ffi/cbindgen.toml \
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

## Лицензия

[MIT](LICENSE): правила, шаблоны и код можно брать в свои проекты и менять,
сохраняя текст лицензии с именем автора. Она действует и на статьи в
`rust/skills/rust-domain-modeling/references/articles/`.
