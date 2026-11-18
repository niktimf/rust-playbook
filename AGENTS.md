# rust-playbook — как работать в этом репозитории

Это проверенные Rust-практики и личные конвенции автора, упакованные как общий
плагин Claude Code и Codex. Полный контекст решений, дорожная карта и открытые
вопросы — в
`docs/superpowers/specs/2026-09-17-rust-playbook-design.md`. Прочитай спеку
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
- **Skill самодостаточен.** Текст в `skills/`, `rules/` и `agents/` читается
  без сети и не содержит URL и указаний на приватные репозитории. В карточке
  остаётся вывод и нужный фрагмент кода, адрес источника записывается в
  `notes/skill-sources.md`. Статьи в `references/articles/` — копии
  опубликованных текстов, их ссылки остаются.
- **Проверяемое машиной — не прозой.** Если правило может проверить линтер или
  тест, оно идёт в `templates/`, а не в rules/skills.
- **Сначала baseline, потом правило.** Перед новым правилом или skill — прогон
  без него (`superpowers:writing-skills`, `claude plugin eval --ablation
  with-without`). Модель и так соблюдает проверяемое решение — правило не
  писать.

## Что куда

- `templates/` — эталонные конфиги тулчейна: lints, `clippy.toml`, `deny.toml`,
  CI.
- `rules/rust.md` — always-on ядро, только отклонения от дефолта. Hook
  отдаёт его целиком, пока текст не длиннее 10 000 символов (Claude Code) и
  16 000 байт (Codex, `additionalContextLimit = 4000`); это проверяет
  `scripts/check-hooks.sh`.
- `skills/<имя>/` — общий для Claude Code и Codex `SKILL.md` с карточками;
  статьи целиком — в `references/`.
- `reference/` — эталонный Cargo-workspace; обязан собираться и проходить
  тесты. Крейт на роль: `domain/`, `cli/`, `ffi/`; `performance/` —
  пример замера. `reference/ffi` — единственный крейт с `unsafe`, его тесты
  идут ещё и под Miri. Какой skill что читает — `reference/README.md`.
- `tests/templates/` — фикстура для `scripts/check-templates.sh`: каждая
  ожидаемая диагностика clippy помечена в исходнике.
- `agents/`, `hooks/` — ревьюер и hooks. Каждый `.md` в `agents/` считается
  определением агента, README туда не класть.
- `notes/` — заметки для человека; в контекст не грузятся.

## Формат карточки

`Когда` (наблюдаемый триггер) -> `Делай` -> `Не делай, когда` (обязателен) ->
`Почему` (1–2 предложения) -> `Эталон` (файл в `reference/`). Пример — §5.2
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

# после правок templates/ или reference/
bash scripts/check-templates.sh
# после правок reference/ffi: заголовок совпадает с исходниками; при
# расхождении перегенерировать с --output ffi/include/engine.h
(cd reference && h=$(mktemp) && cbindgen --config ffi/cbindgen.toml \
    --crate rust-playbook-reference-ffi --output "$h" \
    && diff -u ffi/include/engine.h "$h")
# после правок hooks/ или rules/
bash scripts/check-hooks.sh
# после правок skills/, rules/ или agents/: в тексте нет URL и указаний на
# приватные репозитории
bash scripts/check-skills.sh

# манифест, hooks и skills со стороны Codex
bash scripts/check-codex.sh

claude --plugin-dir .   # локальный запуск; после правок — /reload-plugins
```

Eval (`evals/`, около $5 за полный прогон):

```sh
rm -rf reference/target   # жёсткие ссылки cargo eval отвергает
claude plugin eval . --runs 3 --ablation with-without --scaffold --no-publish \
  --trust-plugin --allow-tools Bash Write Edit --judge-model sonnet
```

Запуски идут на подписке и расходуют её 5-часовой лимит. Для проверки одной
правки хватает одного кейса: `--case <имя> --runs 3 --ablation none -j 1`;
ветка без плагина нужна один раз, при первом замере. Если лимит кончился
посреди прогона, грейдеры с `grader threw` в `explanation` записаны как
проваленные: такой запуск оценивается вручную по `tracePath` (с
`--keep-temp`) или повторяется. Главной сессии и субагентам доступны только
инструменты из `allowed_tools` кейса, включая `Skill`; `git` в песочнице
запуска недоступен.

Если на репозитории открыта IDE, rust-analyzer пересобирает
`reference/target` во время прогона, и eval останавливает прогоны с ошибкой
«a file in the plugin has more than one name (a hard link)». Тогда eval
запускается из копии плагина без `target/`, а результаты пишутся в
репозиторий через `--output-dir`:

```sh
copy=$(mktemp -d)
rsync -a --exclude=/reference/target --exclude=/.git \
  --exclude=/evals/results ./ "$copy/"
claude plugin eval "$copy" --output-dir "$PWD/evals/results/<серия>" ...
```

Ответы кейса со скрытыми пробами (`evals/<case>/probes/`) проверяются под
Miri; eval для этого запускается ещё с `--keep-temp --output-dir <dir>
--json <dir>/result.json`:

```sh
bash scripts/check-eval-probes.sh <case> <dir>
```

Судья по умолчанию (haiku) проваливает верные русские ответы ревьюера, поэтому
`--judge-model sonnet`. Scaffold-скрипты ставят симлинки на настоящие
`~/.rustup` и `~/.cargo`: прогон получает изолированный `HOME`.
Агент внутри прогона cargo запустить не может (песочница не читает
`~/.rustup`, сеть закрыта): eval меряет форму кода, а не то, что он
собирается. Правила, которым нужна сборка или новая зависимость, так не
проверить (спека, §7).

Для unsafe-кейсов есть отдельный запуск на Codex:

```sh
python3 scripts/eval-codex-unsafe.py --arm baseline
# Repair seeded defects in Drain, native callbacks, and a guarded byte buffer.
python3 scripts/eval-codex-unsafe.py --arm baseline --suite review
# After adding a rule, rerun with an explicit rust-unsafe snapshot.
python3 scripts/eval-codex-unsafe.py --arm skill
# Check saved answers in temporary copies, including probes not shown to models.
python3 scripts/check-codex-unsafe-results.py <results-dir> --miri
```

По умолчанию — пять повторов, `gpt-6.1-sol`, reasoning `medium`; параметры можно
задать флагами. Это проверка реализации в свежих сессиях без плагина, а не
делегирования или автоматического выбора skill. Ветка `skill` добавляет снимок
каталога `rust-unsafe/` (`SKILL.md` и references), а не весь плагин. Код,
промпты, команды и логи сохраняются в `evals/results/`; оценка по критериям
выполняется отдельно. По умолчанию запускается набор `implementation`; для
повторного прогона с правилом укажи тот же `--suite` или `--case`, что в
baseline. Результаты: `notes/codex-unsafe-baseline.md` и
`notes/codex-unsafe-review-baseline.md`. Проверка callbacks через Miri
использует Rust-дубль C-протокола, а не настоящую C-библиотеку.

Два предупреждения валидатора ожидаемы: «No version specified» (версия — SHA
коммита, см. §3 спеки) и «CLAUDE.md at the plugin root…» (этот файл и не должен
поставляться с плагином). `--strict` поэтому не используем.
