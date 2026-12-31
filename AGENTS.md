# rust-playbook — как работать в этом репозитории

Это проверенные Rust-практики и личные конвенции автора, упакованные как общий
плагин Claude Code и Codex. Полный контекст решений, дорожная карта и открытые
вопросы — в
`rust/docs/superpowers/specs/2026-09-17-rust-playbook-design.md`. Прочитай спеку
перед любой содержательной работой.

## Главное

- **Практики подтверждать источниками.** Для новых тем сначала ищи актуальные
  первичные источники в интернете: официальную документацию, материалы авторов
  инструментов, исследования и код открытых репозиториев. Статьи и проекты
  автора — дополнительные источники примеров; наличие практики в них не
  является условием её добавления. Фиксируй источник, применимость и
  ограничения; не выдавай внешнюю рекомендацию за личное решение автора и не
  выдумывай гарантии или пороги. Неизвестное личное предпочтение уточняй.
  `chIP` как источник конвенций не использовать: он ещё сырой.
- **Skill самодостаточен.** Текст в `rust/skills/`, `rust/rules/` и `rust/agents/` читается
  без сети и не содержит URL и указаний на приватные репозитории. В карточке
  остаётся вывод и нужный фрагмент кода, адрес источника записывается в
  `rust/notes/skill-sources.md`. Статьи в `references/articles/` — копии
  опубликованных текстов, их ссылки остаются.
- **Замечание об инструменте сверяй с последним выпуском.** Прежде чем
  править плейбук по замечанию о поведении инструмента (`cargo-playbook`,
  clippy, cargo-modules), сравни установленную версию, закреплённую в
  `rust/templates/ci/check.sh` и CI и последний выпуск. Если плейбук
  отстал, предлагай перевод на новую версию, а не обход в тексте. Для
  `cargo-playbook` расхождение ловит `rust/scripts/check-templates.sh`.
- **Проверяемое машиной — не прозой.** Если правило может проверить линтер или
  тест, оно идёт в `rust/templates/`, а не в rules/skills.
- **Сначала baseline, потом правило.** Перед новым правилом или skill — прогон
  без него (`superpowers:writing-skills`, `claude plugin eval --ablation
  with-without`). Модель и так соблюдает проверяемое решение — правило не
  писать.

## Что куда

- `rust/templates/` — эталонные конфиги тулчейна: lints, `clippy.toml`, `deny.toml`,
  CI.
- `rust/rules/rust.md` — always-on ядро, только отклонения от дефолта. Hook
  отдаёт его целиком, пока текст не длиннее 10 000 символов (Claude Code) и
  16 000 байт (Codex, `additionalContextLimit = 4000`); это проверяет
  `rust/scripts/check-hooks.sh`.
- `rust/skills/<имя>/` — общий для Claude Code и Codex `SKILL.md` с карточками;
  статьи целиком — в `references/`.
- `rust/reference/` — эталонный Cargo-workspace; обязан собираться и проходить
  тесты. Крейт на роль: `domain/`, `cli/`, `ffi/`; `performance/` —
  пример замера. `rust/reference/ffi` — единственный крейт с `unsafe`, его тесты
  идут ещё и под Miri. Какой skill что читает — `rust/reference/README.md`.
- `rust/tests/templates/` — фикстура для `rust/scripts/check-templates.sh`: каждая
  ожидаемая диагностика clippy помечена в исходнике.
- `rust/agents/`, `rust/hooks/` — общие декларации ролей и общие hooks. Каждый
  `.md` в `rust/agents/` считается определением роли, README туда не класть.
  О сборе замечаний о плейбуке роли и skills не говорят ничего: текст лежит в
  `rust/hooks/findings/`, и `findings-hook.sh` отдаёт его, только если есть файл
  `~/.local/state/rust-playbook/playbook-findings.md`.
- `claude-code/` и `codex/` — конфигурации hooks, интеграция агентов,
  инструменты eval и списки файлов для сборки пакетов.
- `rust/examples/` — автономные примеры для карточек.
- `rust/evals/` — общие кейсы в `shared/` и локальные результаты в `results/`.
- `rust/notes/` — общие исследования, источники карточек и конспекты.
  Отчёты о прогонах лежат в `reports/` соответствующего клиента.

## Формат карточки

`Когда` (наблюдаемый триггер) -> `Делай` -> `Не делай, когда` (обязателен) ->
`Почему` (1–2 предложения) -> `Эталон` (файл в `rust/reference/`). Пример — §5.2
спеки.

- Исключение — отдельное условие с наблюдаемым признаком. Никаких «если не
  нужно».
- Frontmatter каждого skill обязательно содержит `name` и `description`.
  `name` совпадает с именем каталога; `description` — только `Use when …`,
  по-английски, без пересказа содержимого.
- Тело skill не должно называть Claude или Codex, если инструкция не относится
  только к одному из них.
- Один отличный пример из реального кода вместо нескольких средних.

## Язык и коммиты

Рабочие документы (спеки, заметки, тело карточек) — по-русски. `description` у
skills, код, комментарии в коде и сообщения коммитов — по-английски. Коммиты —
Conventional Commits.

## Проверка

```sh
# перед каждым коммитом; обе команды должны завершиться с кодом 0
claude plugin validate .
claude plugin validate .claude-plugin/plugin.json

# после правок rust/templates/ или rust/reference/
bash rust/scripts/check-templates.sh
# после правок rust/reference/ffi: заголовок совпадает с исходниками; при
# расхождении перегенерировать с --output ffi/include/engine.h
(cd rust/reference && h=$(mktemp) && cbindgen --config ffi/cbindgen.toml \
    --crate rust-playbook-reference-ffi --output "$h" \
    && diff -u ffi/include/engine.h "$h")
# после правок rust/hooks/, rust/rules/ или claude-code/skill-gate.sh
bash rust/scripts/check-hooks.sh
# после правок rust/skills/, rust/rules/ или rust/agents/: в тексте нет URL и указаний на
# приватные репозитории
bash rust/scripts/check-skills.sh
# после правок rust/agents/ обнови файлы, которые загружает Claude Code
bash claude-code/render-agents.sh
# после правок claude-code/eval-roles.sh
bash claude-code/check-eval-roles.sh

# манифест, hooks и skills со стороны Codex
bash codex/check-plugin.sh

claude --plugin-dir .   # локальный запуск; после правок — /reload-plugins
```

Eval Claude Code (кейсы в `claude-code/evals/` и `rust/evals/shared/`; один
кейс с `--runs 3` стоит от $2 до $8, а кейсов больше сотни, поэтому запускай
нужные через `--case`):

```sh
bash claude-code/eval.sh --case <имя> --runs 3 --ablation with-without \
  --scaffold --no-publish --trust-plugin --allow-tools Bash Write Edit \
  --judge-model sonnet
```

Запуски идут на подписке и расходуют её 5-часовой лимит. Для проверки одной
правки хватает одного кейса: `--case <имя> --runs 3 --ablation none -j 1`;
ветка без плагина нужна один раз, при первом замере. Если лимит кончился
посреди прогона, грейдеры с `grader threw` в `explanation` записаны как
проваленные: такой запуск оценивается вручную по `tracePath` (с
`--keep-temp`) или повторяется. Главной сессии и субагентам доступны только
инструменты из `allowed_tools` кейса, включая `Skill`; `git` в песочнице
запуска недоступен.

Скрипт собирает временный пакет, добавляет в него оба набора кейсов и
пишет отчёты в `rust/evals/results/`. Передай `--output-dir`, чтобы выбрать другой
каталог. Файлы сборки из `target/` в этот пакет не входят.

Ответы кейса со скрытыми пробами (`probes/` рядом с промптом) проверяются под
Miri; eval для этого запускается ещё с `--keep-temp --output-dir <dir>
--json <dir>/result.json`:

```sh
bash claude-code/check-eval-probes.sh <case> <dir>
```

Судья по умолчанию (haiku) проваливает верные русские ответы ревьюера, поэтому
`--judge-model sonnet`. Scaffold-скрипты ставят симлинки на настоящие
`~/.rustup` и `~/.cargo`: прогон получает изолированный `HOME`.
Агент внутри прогона cargo запустить не может (песочница не читает
`~/.rustup`, сеть закрыта): eval меряет форму кода, а не то, что он
собирается. Правила, которым нужна сборка или новая зависимость, так не
проверить (спека, §7).

Роли меряются отдельно, `claude-code/eval-roles.sh`: `claude plugin
eval` не запускает cargo, а ролям нужна обычная сессия. Каталог задачи
содержит `task.md` и по желанию `scripts/`, `repo` (`<путь> <коммит>`
репозитория, который копируется в каталог прогона) и `allowed-tools`.
Прогоны идут параллельно в `claude -p` с собранным пакетом плагина,
результаты пишутся в `rust/evals/results/<дата>-roles-<задача>[-<метка>]/`.
Задачи на закрытых проектах автора лежат в `rust/evals/roles/local/`:
каталог исключён через `.git/info/exclude`, в git его не добавлять.

Для unsafe-кейсов есть отдельный запуск на Codex:

```sh
python3 codex/eval-unsafe.py --arm baseline
# Repair seeded defects in Drain, native callbacks, and a guarded byte buffer.
python3 codex/eval-unsafe.py --arm baseline --suite review
# After adding a rule, rerun with an explicit rust-unsafe snapshot.
python3 codex/eval-unsafe.py --arm skill
# Check saved answers in temporary copies, including probes not shown to models.
python3 codex/check-unsafe-results.py <results-dir> --miri
```

По умолчанию — пять повторов, `gpt-6.1-sol`, reasoning `medium`; параметры можно
задать флагами. Это проверка реализации в свежих сессиях без плагина, а не
делегирования или автоматического выбора skill. Ветка `skill` добавляет снимок
каталога `rust-unsafe/` (`SKILL.md` и references), а не весь плагин. Код,
промпты, команды и логи сохраняются в `rust/evals/results/`; оценка по критериям
выполняется отдельно. По умолчанию запускается набор `implementation`; для
повторного прогона с правилом укажи тот же `--suite` или `--case`, что в
baseline. Отчёты лежат в `codex/reports/unsafe-baseline.md` и
`codex/reports/unsafe-review-baseline.md`. Проверка callbacks через Miri
использует Rust-дубль C-протокола, а не настоящую C-библиотеку.

Два предупреждения валидатора ожидаемы: «No version specified» (версия — SHA
коммита, см. §3 спеки) и «CLAUDE.md at the plugin root…» (этот файл и не должен
поставляться с плагином). `--strict` поэтому не используем.
