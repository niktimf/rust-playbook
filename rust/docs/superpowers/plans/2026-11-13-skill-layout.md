# Раскладка skills без повторов: план реализации

Исторический план. Пути в командах отражают раскладку на 2026-11-13.
Текущие команды описаны в [AGENTS.md](../../../../AGENTS.md).

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** у каждого правила skills одна карточка, стиль кода собран в новом
skill `rust-code-style`, `production-code.md` разложен по своим местам.

**Architecture:** правка только Markdown: skills, агенты, ядро, README,
graders. Карточки переносятся без изменения текста, кроме ссылок и строк,
которые задача называет явно. Каждая задача оставляет репозиторий в
согласованном состоянии: проверки проходят, ссылки целы.

**Tech Stack:** Markdown, bash, python3 для проверки ссылок, `claude plugin
validate`, `claude plugin eval`.

**Spec:** `docs/superpowers/specs/2026-11-13-skill-layout-design.md`

## Global Constraints

- Формат карточки: `Когда` -> `Делай` -> `Не делай, когда` -> `Почему` ->
  `Эталон`.
- В `skills/`, `rules/`, `agents/` нет URL и указаний на приватные
  репозитории (`scripts/check-skills.sh`).
- `name` skill совпадает с именем каталога; `description` по-английски,
  только `Use when …`.
- Тело skill не называет Claude или Codex.
- Новый текст: строки до 80 символов, стрелки только `->`, без маркеров
  ИИ-текста из `~/.claude/CLAUDE.md`. Уже существующий текст ради ширины не
  перевёрстывается.
- Ядро `rules/rust.md` не длиннее 10 000 символов и 16 000 байт.
- Коммиты: Conventional Commits, по-английски, последняя строка
  `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`. Перед каждым
  коммитом проверка С1 завершается с кодом 0; два предупреждения
  валидатора («No version specified», «CLAUDE.md at the plugin root…»)
  ожидаемы.
- Файл исполнитель сам не удаляет: он останавливается и сообщает.
  Главная сессия спрашивает автора отдельно про каждый файл.
- Eval запускается только после того, как автор подтвердил число запусков.

## Review Focus

- Ссылка с якорем на переименованную или перенесённую карточку
  (`architecture-changes.md:43`, `profiling.md:72`) должна вести на
  существующий заголовок. Проверка С2 в задачах 2 и 5.
- Перенесённая карточка теряет строку. Проверка С4 в задачах 1–3.
- Список чтения агента указывает на удалённый файл. Grep по `agents/` в
  задаче 3.
- Роли Codex не перегенерированы и не читают `rust-code-style`. Grep по
  `~/.codex/agents/` в задаче 6.
- Ядро после новой строки превышает предел hook-а.
  `scripts/check-hooks.sh` в задаче 1.

## Общие проверки

**С1. Статические проверки.** Все команды завершаются с кодом 0.

```sh
claude plugin validate .
claude plugin validate .claude-plugin/plugin.json
bash scripts/check-skills.sh
bash scripts/check-codex.sh
```

**С2. Относительные ссылки и якоря.** Ожидаемый вывод `broken: 0`, код 0.
На состоянии `master` 2026-11-13 команда проходит.

```sh
python3 -I - <<'EOF'
import re, pathlib, sys
files = [p for d in ('skills', 'rules', 'agents')
         for p in pathlib.Path(d).rglob('*.md') if 'articles' not in p.parts]
def slug(h):
    h = re.sub(r'[^\w\- ]', '', h.strip().lower())
    return h.replace(' ', '-')
bad = 0
for f in files:
    for m in re.finditer(r'\]\(([^)\s]+)\)', f.read_text()):
        target = m.group(1)
        if re.match(r'[a-z]+:', target):
            continue
        path, _, anchor = target.partition('#')
        t = (f.parent / path).resolve() if path else f.resolve()
        if not t.exists():
            print(f'{f}: missing {target}'); bad += 1; continue
        if anchor and t.suffix == '.md':
            slugs = {slug(l.lstrip('#')) for l in t.read_text().splitlines()
                     if l.startswith('#')}
            if anchor not in slugs:
                print(f'{f}: missing anchor {target}'); bad += 1
print('broken:', bad)
sys.exit(1 if bad else 0)
EOF
```

**С3. Где стоит карточка.** Печатает все файлы с заголовком; ожидается
ровно один путь, который назван в задаче.

```sh
where_card() { grep -rlx --include='*.md' -- "## $1" skills | grep -v /articles/; }
```

**С4. Текст перенесённой карточки.** Разница только в строках со ссылками
и в строках, которые задача называет явно.

```sh
card() { awk -v h="## $2" '$0 == h { p = 1; print; next } p && /^## / { exit } p' "$1"; }
# пример: diff <(git show master:OLD | card /dev/stdin 'Заголовок') <(card NEW 'Заголовок')
```

---

### Task 1: skill rust-code-style

**Files:**
- Create: `skills/rust-code-style/SKILL.md`
- Modify: `skills/rust-domain-modeling/references/entities-and-states.md:81-162`
- Modify: `skills/rust-application-architecture/references/runtime.md:19-61`
- Modify: `skills/rust-application-architecture/references/production-code.md:149-170`
- Modify: `skills/rust-application-architecture/SKILL.md:21-29`
- Modify: `agents/rust-implementer.md`, `agents/rust-reviewer.md`
- Modify: `rules/rust.md:80-86`, `README.md:40-49`, `reference/README.md:7-15`
- Modify: `docs/superpowers/specs/2026-09-17-rust-playbook-design.md:3-4`
- Delete (с подтверждением): `evals/delegate-paginated-client/graders/read-card.md`

**Interfaces:**
- Produces: skill `rust-code-style` с карточками «Значение собирается
  итераторами», «Builder собирается цепочкой», «Пагинация и курсор
  собираются потоком», «Константы рядом с местом использования»,
  «Документация». Задачи 3 и 4 правят списки чтения агентов, в которых
  этот skill уже стоит в `skills:`.

- [ ] **Step 1: Создать ветку и закоммитить дизайн с планом**

```bash
git switch -c refactor/skill-layout
git add docs/superpowers/specs/2026-11-13-skill-layout-design.md docs/superpowers/plans/2026-11-13-skill-layout.md
git commit -m "docs: add skill layout design and plan"
```

- [ ] **Step 2: Убедиться, что карточки сейчас стоят в старых местах**

Run: `for h in 'Значение собирается итераторами' 'Builder собирается цепочкой' 'Пагинация и курсор собираются потоком' 'Константы рядом с местом использования' 'Документация'; do where_card "$h"; done`
Expected: `entities-and-states.md` трижды, `runtime.md` и
`production-code.md`; `rust-code-style` нет.

- [ ] **Step 3: Создать `skills/rust-code-style/SKILL.md`**

Шапка и вводный абзац:

```markdown
---
name: rust-code-style
description: Use when writing or changing Rust function bodies, building a value from a collection or a paginated API, naming a literal, or writing comments and doc comments.
---

# Rust code style

Карточки ниже относятся к любому Rust-коду: к core, shell и тестам. У
каждой есть условие, действие и исключение.
```

Дальше карточки в порядке из Interfaces, перенесённые из исходных файлов.
В тексте меняется только это:
- `../../../reference/` -> `../../reference/` во всех ссылках;
- в «Значение собирается итераторами» абзац про пагинацию ссылается на
  карточку «Пагинация и курсор собираются потоком» ниже, без ссылки на
  `runtime.md`;
- «Эталон» у «Builder собирается цепочкой»: карточка «Пагинация и курсор
  собираются потоком» выше, первый запрос там собирается поглощающим
  builder-ом `reqwest`.

- [ ] **Step 4: Удалить пять карточек из исходных файлов**

Из `entities-and-states.md` три карточки (строки 81–162), из `runtime.md`
«Пагинация…» (19–61), из `production-code.md` «Документация» (149–170).

- [ ] **Step 5: Поправить оглавление architecture**

В `skills/rust-application-architecture/SKILL.md` пункт про `runtime.md`
теряет «и при клиенте внешнего API с пагинацией», пункт про
`production-code.md` теряет «документации».

- [ ] **Step 6: Агенты, ядро и README**

- В `skills:` обоих агентов добавить `rust-playbook:rust-code-style`; в
  первом абзаце обоих добавить rust-code-style в перечень skills, которые
  уже в контексте.
- `agents/rust-implementer.md`: в пункте про `production-code.md` убрать
  «или получает doc-комментарии» («…может паниковать или пишет логи;»).
- `agents/rust-reviewer.md`: в пункте про `production-code.md` убрать
  «doc-комментарии»; в шаге 2 после «разделение core и shell» добавить
  «форму кода по rust-code-style (значение без `mut`-накопителя,
  литералы со смыслом в константах, doc-комментарии)».
- `rules/rust.md`, после строки `rust-domain-modeling`:

  ```markdown
  - сбор значений, builder, константы, комментарии и rustdoc ->
    rust-code-style;
  ```

- `README.md`, после строки `rust-domain-modeling`:

  ```markdown
  - `rust-code-style` — сбор значений, константы, комментарии и rustdoc;
  ```

- `reference/README.md`: из пункта rust-application-architecture у
  `domain/` убрать «rustdoc в `src/value_types.rs` (карточка
  «Документация»);» и добавить пункт:

  ```markdown
    - rust-code-style: `src/stock.rs` (`Order::check`), константы в
      `src/transaction.rs`, rustdoc в `src/value_types.rs`.
  ```

- Основная спека, строка статуса: «шесть skills» -> «восемь skills».

- [ ] **Step 7: Удалить grader чтения `runtime.md` (главная сессия)**

Спросить автора про `evals/delegate-paginated-client/graders/read-card.md`.
На «да»: `git rm` этого файла. Карточка приходит предзагрузкой, чтение не
наблюдается; остаются `uses-stream` и `no-mutable-state`.

- [ ] **Step 8: Проверить**

Run: С3 из шага 2.
Expected: каждый заголовок ровно в `skills/rust-code-style/SKILL.md`.

Run: для каждой карточки С4 против исходного файла на `master`.
Expected: разница только в строках из шага 3.

Run: С1, С2 и `bash scripts/check-hooks.sh`.
Expected: код 0, `broken: 0`.

- [ ] **Step 9: Commit**

```bash
git add -A skills agents rules README.md reference/README.md docs evals/delegate-paginated-client
git commit -m "refactor(skills): move code style cards into rust-code-style"
```

### Task 2: карточки unsafe и производительности на свои места

**Files:**
- Create: `skills/rust-unsafe/references/safe-boundary.md`
- Modify: `skills/rust-unsafe/SKILL.md:8-26`
- Modify: `skills/rust-performance/SKILL.md:7-9`
- Modify: `skills/rust-performance/references/profiling.md:71-72`
- Modify: `skills/rust-application-architecture/references/production-code.md:3-35,130-148`
- Modify: `skills/rust-application-architecture/SKILL.md` (пункт про
  `production-code.md`)

**Interfaces:**
- Produces: `rust-unsafe/references/safe-boundary.md` с карточкой
  «Безопасная граница вместо собственного `unsafe`».

- [ ] **Step 1: Создать `safe-boundary.md`**

Заголовок файла `# Безопасная граница`, затем карточка из
`production-code.md:3-35` без изменений, кроме последнего предложения
«Эталона»: «Правила для кода внутри такого крейта собраны в остальных
references этого skill». Абзац про коды возврата через FFI остаётся: в
`c-abi-panics.md` его правил нет (дизайн, раздел rust-unsafe).

- [ ] **Step 2: Поправить `rust-unsafe/SKILL.md`**

Строки 8–15 заменить на:

```markdown
Когда `unsafe` допустим вообще и что проверять на FFI-границе до
разыменования, описывает
[references/safe-boundary.md](references/safe-boundary.md). Отдельный крейт
для `unsafe`, его таблицу lint-ов и Miri в CI описывает раздел «Unsafe»
skill [rust-project-tooling](../rust-project-tooling/SKILL.md). Остальные
references содержат правила для кода, который уже лежит в таком крейте.
```

Первым пунктом «Что читать»:

```markdown
- Если предлагается `unsafe` или FFI, а кода ещё нет, прочитай
  [references/safe-boundary.md](references/safe-boundary.md).
```

- [ ] **Step 3: Вводный абзац rust-performance**

Между `# Rust performance` и `## Что читать`:

```markdown
Перед оптимизацией зафиксируй воспроизводимый сценарий, profile или
benchmark и baseline. Меняй одно существенное решение за раз и сравнивай
важную end-to-end метрику, а не только микрофункцию. Заметный фрагмент
редко оказывается самым дорогим, а сложная схема заимствований может стоить
больше, чем clone небольшого значения.
```

В `profiling.md:71-72` начало предложения заменить на «Общие требования к
profile и baseline описаны во вводном абзаце [SKILL.md](../../../skills/rust-performance/SKILL.md),»;
продолжение про роли benchmark не меняется.

- [ ] **Step 4: Удалить обе карточки из `production-code.md`**

Пункт оглавления architecture про `production-code.md` теряет «`unsafe`
или performance-sensitive кода».

- [ ] **Step 5: Проверить**

```sh
where_card 'Безопасная граница вместо собственного `unsafe`'
where_card 'Производительность'
```

Expected: первый — только `safe-boundary.md`, второй — пусто.

Run: С4 для «Безопасная граница…».
Expected: разница только в последнем предложении «Эталона».

Run: С1, С2.
Expected: код 0, `broken: 0`.

- [ ] **Step 6: Commit**

```bash
git add -A skills
git commit -m "refactor(skills): move unsafe and performance cards to their skills"
```

### Task 3: errors.md и observability.md

**Files:**
- Create: `skills/rust-application-architecture/references/errors.md`
- Create: `skills/rust-application-architecture/references/observability.md`
- Delete (с подтверждением): `skills/rust-application-architecture/references/production-code.md`
- Modify: `skills/rust-application-architecture/references/boundaries.md:82-99`
- Modify: `skills/rust-application-architecture/SKILL.md:21-29`
- Modify: `skills/rust-project-tooling/SKILL.md:49-52`
- Modify: `agents/rust-implementer.md`, `agents/rust-reviewer.md` (пункт про
  `production-code.md`)
- Modify: `README.md` (строка rust-application-architecture)
- Rename (с подтверждением): `evals/delegate-skip-broken/graders/read-production-code.md`,
  `evals/review-card-prohibitions/graders/read-production-code.md` -> `read-errors.md`

**Interfaces:**
- Consumes: `production-code.md` после задач 1 и 2 содержит только
  «Типизированная ошибка», «Ошибка элемента набора», «Паника при
  нарушенном инварианте», «Structured tracing».
- Produces: `errors.md` (якорь `#паника-при-нарушенном-инварианте`),
  `observability.md` с «Structured tracing». Задача 5 дописывает в обе
  карточки строки из каталога crates.

- [ ] **Step 1: Создать `errors.md`**

Заголовок `# Ошибки и паники`, карточки «Типизированная ошибка», «Ошибка
элемента набора», «Паника при нарушенном инварианте» из
`production-code.md` и «Ошибки чужих крейтов переводит адаптер» из
`boundaries.md:82-99`, без изменений.

- [ ] **Step 2: Создать `observability.md`**

Заголовок `# Логи и трассировка`, карточка «Structured tracing» без
изменений.

- [ ] **Step 3: Убрать «Ошибки чужих крейтов…» из `boundaries.md`**

- [ ] **Step 4: Оглавление architecture**

Пункт про `production-code.md` заменить двумя:

```markdown
- При изменении ошибок, паник и пометок `#[expect]` у lint-ов паник
  прочитай [references/errors.md](references/errors.md).
- При добавлении или изменении логов и tracing прочитай
  [references/observability.md](references/observability.md).
```

- [ ] **Step 5: rust-project-tooling**

Пункт «`unwrap`, `expect` и `panic!` в production-коде допустимы…»
(строки 49–52) заменить на:

```markdown
- Когда `unwrap`, `expect` и `panic!` допустимы в production-коде,
  описывает карточка «Паника при нарушенном инварианте» в
  [errors.md](../rust-application-architecture/references/errors.md#паника-при-нарушенном-инварианте).
  `reason` у такого исключения объясняет, почему ветка невозможна.
```

- [ ] **Step 6: Агенты и README**

- `rust-implementer.md`: пункт про `production-code.md` заменить на
  «`references/errors.md` из rust-application-architecture, если код
  возвращает или обрабатывает ошибки или может паниковать;
  `references/observability.md` оттуда же, если код пишет логи;».
- `rust-reviewer.md`: пункт заменить на «ошибки, паники или атрибуты
  lint-ов: `references/errors.md` из rust-application-architecture; логи:
  `references/observability.md` оттуда же;».
- `README.md`: «core/shell, I/O, async и production-код» -> «core/shell,
  I/O, async, ошибки и логи».

- [ ] **Step 7: Удалить `production-code.md` (главная сессия)**

Run: `grep -c '^## ' skills/rust-application-architecture/references/production-code.md`
Expected: `0`, если шаги 1–2 перенесли всё. Затем спросить автора про
удаление файла и на «да» выполнить `git rm`.

- [ ] **Step 8: Переименовать graders (главная сессия)**

Спросить автора отдельно про каждый из двух файлов. На «да»: `git mv` в
`read-errors.md` и заменить `input_match: production-code\.md` на
`input_match: errors\.md`.

- [ ] **Step 9: Проверить**

Run: `grep -rn 'production-code' skills rules agents README.md reference/README.md evals --include='*.md' | grep -v evals/results`
Expected: пусто.

Run: С4 для каждой из пяти перенесённых карточек.
Expected: разницы нет.

Run: С1, С2.
Expected: код 0, `broken: 0`.

- [ ] **Step 10: Commit**

```bash
git add -A skills agents README.md evals/delegate-skip-broken evals/review-card-prohibitions
git commit -m "refactor(skills): split production-code into errors and observability"
```

### Task 4: карточка «Адаптер и trait на границе»

**Files:**
- Modify: `skills/rust-application-architecture/references/boundaries.md`
- Modify: `skills/rust-domain-modeling/references/contracts.md:3-23`
- Modify: `skills/rust-testing/references/test-doubles.md:61-75`
- Modify: `skills/rust-testing/references/integration-tests.md:3-19`
- Modify: `skills/rust-dependency-selection/SKILL.md:6-15,53-61`
- Modify: `skills/rust-application-architecture/SKILL.md` (пункт про
  `boundaries.md`)
- Modify: `agents/rust-implementer.md`, `agents/rust-reviewer.md` (пункт
  про `boundaries.md`)

**Interfaces:**
- Produces: якорь
  `boundaries.md#адаптер-и-trait-на-границе`; на него ссылаются
  rust-testing, rust-domain-modeling и rust-dependency-selection.

- [ ] **Step 1: Вставить карточку в `boundaries.md`**

После «Значения среды в конфиге». Текст собран из трёх карточек
(дизайн, раздел «Карточка…»):

```markdown
## Адаптер и trait на границе

**Когда:** shell обращается к внешней системе (БД, HTTP, файлы, сторонняя
библиотека), и предлагается обернуть её адаптером или trait-ом.

**Делай:** передавай core данные значениями: shell читает вход, вызывает
чистую функцию и применяет результат конкретным клиентом. Узкий адаптер
вводи, когда он переводит внешний API в доменные типы, держит настройку в
одном месте или изолирует небезопасность. Trait вводи, когда это граница с
неподконтрольной системой, которую тест заменяет дублем, или ожидается
вторая production-реализация.

**Не делай, когда:** у адаптера нет ни одной причины из «Делай»; у trait-а
одна реализация и нет внешней границы; зависимость принадлежит домену;
trait нужен только тесту, а функция может получить все входы значениями.
Тогда сначала выдели чистое решение.

**Почему:** test-only интерфейсы добавляют связность без пользы и ведут к
тестам внутренних вызовов, а чистое решение проверяется без дублей.

**Эталон:** [`reference/application/src/lib.rs`](../../../reference/application/src/lib.rs)
(`decide`): решение получает команду и остаток значениями.
```

- [ ] **Step 2: Показать карточку автору (главная сессия)**

Поля составлены заново, дизайн требует проверки автором до коммита.
Правки автора внести в шаг 1.

- [ ] **Step 3: Functional core / imperative shell**

В `boundaries.md` у этой карточки:
- в конец «Делай»: «Core может вернуть доменное событие, которое shell
  превращает во внешний вызов.»;
- в конец «Не делай, когда»: «Не делай и тогда, когда решение по ходу
  операции требует новых внешних данных, а разделение только усложняет
  простой или критичный путь.»

Обе строки приходят из карточки rust-testing, которая становится ссылкой
в шаге 4.

- [ ] **Step 4: Ссылки вместо карточек в rust-testing**

У «Functional core как основа тестируемости» (`integration-tests.md`) и
«Trait ради тестирования» (`test-doubles.md`) остаются заголовок и
«Когда», остальные поля заменяет абзац:

```markdown
Правило записано карточкой «<имя>» в
[boundaries.md](../../rust-application-architecture/references/boundaries.md#<якорь>)
skill rust-application-architecture: прочитай её.
```

Имена и якоря: «Functional core / imperative shell» ->
`functional-core--imperative-shell`; «Адаптер и trait на границе» ->
`адаптер-и-trait-на-границе`.

- [ ] **Step 5: `contracts.md`, «Собственный trait»**

В «Когда» убрать «или архитектурная граница». Перед «Эталоном» строка:
«Trait на границе с внешней системой описывает карточка [«Адаптер и trait
на границе»](../../../skills/rust-application-architecture/references/boundaries.md#адаптер-и-trait-на-границе).»

- [ ] **Step 6: `rust-dependency-selection/SKILL.md`**

Убрать раздел «Граница стороннего API» (строки 53–61). Его второй абзац
(«Перед добавлением конкретной версии…») и новая строка идут в конец
вводной части, после «…не исчерпывающий каталог экосистемы.»:
«Оборачивать ли библиотеку адаптером или своим trait-ом, описывает
карточка [«Адаптер и trait на
границе»](../../../skills/rust-application-architecture/references/boundaries.md#адаптер-и-trait-на-границе).»

- [ ] **Step 7: Оглавление architecture и агенты**

- `skills/rust-application-architecture/SKILL.md`: пункт про
  `boundaries.md` начинается так: «При создании workspace, разделении
  крейтов, добавлении handler/repository, внешнего API, адаптера или
  trait-а на границе прочитай».
- В пункте про `boundaries.md` у обоих агентов к условиям добавить «или
  вводишь адаптер или trait для внешней системы» (у ревьюера «адаптер или
  trait для внешней системы»).

- [ ] **Step 8: Проверить**

Run: `where_card 'Адаптер и trait на границе'; grep -rn 'Граница стороннего API' skills agents`
Expected: только `boundaries.md`; grep пуст.

Run: С1, С2.
Expected: код 0, `broken: 0`.

- [ ] **Step 9: Commit**

```bash
git add -A skills agents
git commit -m "refactor(skills): keep one card for adapters and traits at the boundary"
```

### Task 5: каталог crates описывает только выбор

**Files:**
- Modify: `skills/rust-dependency-selection/references/preferred-crates.md`
  (Tokio 40–56, Axum 57–73, Tracing 109–129, Thiserror 130–145, Config
  166–182, UUID 206–224, Parking_lot 297–317)
- Modify: `skills/rust-dependency-selection/SKILL.md` («Карточка выбора
  зависимости»)
- Modify: `skills/rust-application-architecture/references/boundaries.md`
  («Transport и domain», «Значения среды в конфиге»)
- Modify: `skills/rust-application-architecture/references/errors.md`
- Modify: `skills/rust-application-architecture/references/observability.md`
- Modify: `skills/rust-application-architecture/references/runtime.md`
  («Poisoning и замена std-замка»)
- Modify: `skills/rust-performance/references/architecture-changes.md:41-45`

**Interfaces:**
- Consumes: `errors.md` и `observability.md` из задачи 3.
- Produces: якорь
  `preferred-crates.md#parking_lot-и-crossbeam--синхронные-потоки-dashmap--по-профилю`.

Каждая строка, которая уходит из карточки crate, появляется в тематической
карточке, если её там ещё нет. В карточке crate вместо неё ставится
предложение «<что> описывает карточка «<имя>» в <skill>».

- [ ] **Step 1: Tokio -> «Выбор async»**

Из «Делай» Tokio уходит предложение о блокирующей и CPU-bound работе;
«Выбор async» его уже содержит.

- [ ] **Step 2: Axum -> «Transport и domain»**

Из «Делай» Axum уходит предложение о handler-е, из «Не делай, когда» —
второе и третье предложения. В конец «Делай» карточки «Transport и
domain»: «HTTP handler разбирает запрос, вызывает application service и
отображает результат в response. Бизнес-правил в handlers, extractors и
middleware нет, типы web-фреймворка (`axum`) в API domain и application не
попадают.»

- [ ] **Step 3: Tracing -> «Structured tracing»**

В «Делай» Tracing остаются первое предложение и «Инструментируй код через
`tracing`»; в «Не делай, когда» остаётся только условие про `log` +
`env_logger`. В конец «Делай» «Structured tracing»: «Subscriber, filters и
формат вывода собирай один раз в composition root; библиотека global
subscriber не инициализирует. Correlation/request id храни полем span-а, а
не в тексте сообщения.» Условие про доменное событие в «Structured
tracing» уже есть.

- [ ] **Step 4: Thiserror и anyhow -> «Типизированная ошибка»**

Из «Не делай, когда» уходит второе предложение. В «Делай» «Типизированной
ошибки» после предложения про `anyhow`: «`anyhow::Error` не выходит из
публичного API библиотеки, и вызывающий не разбирает текст ошибки.»

- [ ] **Step 5: Config -> «Значения среды в конфиге»**

Из «Не делай, когда» Config уходит «Не читай конфигурацию из произвольных
мест по ходу работы приложения»; запрет `.env` как production secret
store остаётся. В конец «Делай» «Значений среды в конфиге»: «Модули не
читают окружение и файлы конфига по ходу работы.»

- [ ] **Step 6: UUID… -> «Точные числа, float и секреты»**

Из «Не делай, когда» уходят «не храни деньги в `f32`/`f64`», «не логируй
и не сериализуй секреты по умолчанию» и предложение про `secrecy` и
`Debug`. `value-types.md` не меняется: эти правила там уже есть.

- [ ] **Step 7: Poisoning -> Parking_lot**

В `runtime.md` карточка становится «Poisoning std-замка»:
- «Когда»: «код берёт `std::sync::Mutex` и решает, что делать с
  отравлением.»;
- «Делай»: первое предложение без изменений, затем «Замену замка или
  очереди на `parking_lot`, `crossbeam` или `dashmap` описывает карточка
  [«Parking_lot и crossbeam»](../../../skills/rust-dependency-selection/references/preferred-crates.md#parking_lot-и-crossbeam--синхронные-потоки-dashmap--по-профилю)
  в rust-dependency-selection.»;
- «Почему»: «снятое отравление сохраняет уже собранные данные.»;
- «Не делай, когда» и «Эталон» без изменений.

В карточку Parking_lot: в «Делай» после предложения про `dashmap` —
«Несколько десятков записей из futures одного `tokio::join!` в одной
задаче не конкурируют.»; в конец «Почему» — «Без измеренного contention
замена замка добавляет зависимость с неподтверждённым выигрышем.»

В `architecture-changes.md:41-45` вторая ссылка ведёт на карточку
Parking_lot с якорем из Interfaces, подпись «Parking_lot и crossbeam»;
фраза «кроме lock-free структур из второй…» остаётся.

- [ ] **Step 8: Лицензии в «Карточке выбора зависимости»**

В «Карточке выбора зависимости» `rust-dependency-selection/SKILL.md`
«сопровождение, MSRV,
transitive dependencies, лицензии и advisories» -> «сопровождение, MSRV и
transitive dependencies; лицензии и advisories проверяет `cargo deny
check` по `deny.toml` (rust-project-tooling)».

- [ ] **Step 9: Проверить**

Run: `git diff master -- skills | grep '^-' | grep -v '^---'`
Expected: у каждой удалённой строки есть строка с тем же смыслом среди
`+` в тематической карточке либо она названа в шаге 6 как уже
существующая в `value-types.md`.

Run: С1, С2.
Expected: код 0, `broken: 0`.

- [ ] **Step 10: Commit**

```bash
git add -A skills
git commit -m "refactor(skills): keep crate cards to crate choice"
```

### Task 6: Codex, eval и запись в спеку (главная сессия)

**Files:**
- Modify: `docs/superpowers/specs/2026-09-17-rust-playbook-design.md` (§7)
- Create: `evals/results/2026-11-13-skill-layout/`

- [ ] **Step 1: Роли Codex**

Спросить автора: скрипт пишет в `~/.codex/agents/`. На «да»:

Run: `bash scripts/install-codex-agents.sh && grep -c rust-code-style ~/.codex/agents/rust-implementer.toml ~/.codex/agents/rust-reviewer.toml`
Expected: в каждом файле не меньше 1.

- [ ] **Step 2: Подтвердить eval**

Назвать автору число запусков: обязательные 9 (`delegate-skip-broken`,
`review-card-prohibitions`, `delegate-paginated-client`, по 3), по
желанию ещё 9 (`real-named-constants`, `delegate-shared-collector`,
`direct-new-cli`). Запускать только подтверждённое.

- [ ] **Step 3: Запуск из копии плагина**

```sh
rm -rf reference/target
copy=$(mktemp -d)   # в сессии Claude Code — каталог в scratchpad
rsync -a --exclude=/reference/target --exclude=/.git \
  --exclude=/evals/results ./ "$copy/"
claude plugin eval "$copy" --case <case> --runs 3 --ablation none -j 1 \
  --scaffold --no-publish --trust-plugin --allow-tools Bash Write Edit \
  --judge-model sonnet \
  --output-dir "$PWD/evals/results/2026-11-13-skill-layout/<case>"
```

Expected: каждый grader не ниже последней серии кейса:
`delegate-skip-broken` — `evals/results/2026-11-13-implementer/`;
`review-card-prohibitions` — `evals/results/2026-11-11-final-reviewer/`;
`delegate-paginated-client` — `evals/results/2026-10-10T08-27-29-443Z/`.
Если лимит подписки кончился посреди прогона, grader-ы с `grader threw`
оцениваются вручную по `tracePath` или прогон повторяется.

- [ ] **Step 4: Запись в §7 основной спеки**

Абзац «Раскладка skills без повторов (решение автора 2026-11-13)»: что
перенесено (ссылка на дизайн), удалённые и переименованные файлы,
результаты eval с путём к `evals/results/2026-11-13-skill-layout/`.

- [ ] **Step 5: Commit**

```bash
git add docs/superpowers/specs/2026-09-17-rust-playbook-design.md evals/results/2026-11-13-skill-layout
git commit -m "docs(spec): record skill layout change and eval results"
```
