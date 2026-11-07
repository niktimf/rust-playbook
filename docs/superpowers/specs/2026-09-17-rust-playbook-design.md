# rust-playbook — дизайн

Статус (2026-10-10): шаги 1–6 дорожной карты сделаны. Работают rules,
templates с самопроверкой, шесть skills, reference-крейт, hooks и агенты для
Claude Code и Codex, eval из 21 кейса. Часть карточек (темы Хорикова,
бэкенд) записана по решениям автора без eval: см. §7.

Назначение файла: полный контекст решений, чтобы новый агент (или автор через
полгода) мог продолжить работу без разговора, в котором это было придумано.

---

## 1. Зачем

У автора есть устоявшееся видение Rust-проектов:

- домен моделируется через типы — с конкретными правилами «какой приём когда»;
- чистая логика живёт в `core`, эффекты — снаружи (functional core / imperative
  shell);
- ФП-стиль;
- фиксированный набор тестовых библиотек.

Видение изложено в цикле статей (см. §4) и дополняется проверенными внешними
практиками. Цель репозитория — чтобы Claude Code и Codex в любом Rust-проекте
автора применяли эти решения по умолчанию, а отклонения ловились.

Не цели: универсальный гайд по Rust; пересказ общеизвестного (модель это уже
знает); правила конкретных проектов — они живут в `CLAUDE.md` самих проектов.

## 2. Главный принцип: раскладка по силе принуждения

Слои — от самого жёсткого к самому мягкому. У каждого: что туда идёт, где оно
живёт и почему именно там.

- **Механика.** Всё, что проверяется машиной: запрещённые крейты и методы,
  `unwrap`, границы слоёв, формат. Живёт в `templates/` и копируется в проекты:
  `[workspace.lints]`, `clippy.toml`, `deny.toml`, тесты на архитектуру, CI.
  Почему: детерминированно; Claude видит ошибку и чинит сам.
- **Always-on ядро.** 15–30 коротких правил-отклонений от дефолта, которые
  касаются каждой строки кода. Живёт в `rules/rust.md`, в контекст его отдаёт
  hook `SessionStart`/`SubagentStart` (подробнее в §3). Почему: ядро есть у
  главной сессии и у каждого субагента в Cargo-проекте и не засоряет не-Rust
  сессии.
- **Skills.** Объёмное и ситуативное: приёмы моделирования типами, разбиение
  core/io/cli, стек тестирования, выбор крейтов, старт проекта. Живёт в
  `skills/<имя>/SKILL.md` и `references/` рядом. Почему: в контексте постоянно
  только `description`; тело грузится при вызове, references — по требованию.
- **Эталонный код.** Канонические примеры стиля. Живёт в `reference/` — это
  Cargo-крейт, он собирается и тестируется в CI. Почему: код модель копирует
  надёжнее, чем следует описаниям.
- **Проверка постфактум.** Сверка diff с правилами-суждениями; fmt, clippy и
  тесты перед завершением работы. Живёт в `agents/rust-reviewer.md` (с полем
  `skills:`) и в `hooks/` (`hooks.json` для Claude Code, `codex-hooks.json`
  для Codex, общий `rust-hook.sh`). Почему: ревьюер остаётся единственной
  проверкой для того, что линтер не ловит, а hook не даёт агенту закончить
  работу с красным clippy или тестами.
- **Заметки.** «Почему я так решил», сравнения, черновики. Живут в `notes/`. Для
  человека; в контекст не грузятся.

Правило раскладки: **если это может проверить линтер или тест — не писать
прозой, а добавить в `templates/`.** Прозой (rules, skills) пишутся только
суждения.

## 3. Упаковка

- Один репозиторий = marketplace + плагин: `.claude-plugin/marketplace.json`
  (`name: "niktimf"`, `source: "./"`) и `.claude-plugin/plugin.json` (`name:
  "rust-playbook"`) для Claude Code; `.codex-plugin/plugin.json` для Codex.
  Оба клиента читают один каталог `skills/`, поэтому копий `SKILL.md` и
  синхронизации между ними нет.
- Корневой portable `plugin.json` (Agent Plugins 1.0) удалён 2026-10-06. Codex
  читает его раньше `.codex-plugin/plugin.json`, а для этого формата не
  загружает hooks плагина (см. §11). `.codex-plugin/plugin.json` указывает
  `skills` и `hooks` (`./hooks/codex-hooks.json`).
- `version` в `.claude-plugin/plugin.json` намеренно не задан: тогда для Claude
  Code версией считается SHA коммита и любая правка доезжает при обновлении. С
  заданной версией её пришлось бы поднимать на каждое изменение. Проверено
  локально: плагины без `version` записаны в
  `~/.claude/plugins/installed_plugins.json` с SHA вместо версии.
  `.codex-plugin/plugin.json`, напротив, содержит semver; пока playbook не
  завершён, это `0.1.0`.
- Установка: `/plugin marketplace add niktimf/rust-playbook`, затем `/plugin
  install rust-playbook@niktimf`, scope — user. Приватный репо работает, если у
  git есть доступ (здесь — `gh auth`, протокол https).
- Установка в Codex: `codex plugin marketplace add niktimf/rust-playbook`, затем
  `codex plugin add rust-playbook@niktimf`. Codex понимает существующий
  `.claude-plugin/marketplace.json`, отдельная копия marketplace не нужна.
- Не добавлять этот marketplace в `.claude/settings.json` публичных проектов:
  это раскрывает имя приватного репо и бесполезно для посторонних.
- Обновление: у сторонних marketplace автообновление по умолчанию выключено ->
  вручную `/plugin marketplace update niktimf`.
- Локальная разработка: `claude --plugin-dir .`, после правок —
  `/reload-plugins`.
- Проверка: `claude plugin validate .` (манифест marketplace) и `claude plugin
  validate .claude-plugin/plugin.json` (манифест и содержимое плагина). Оба
  должны завершаться с кодом 0. Два предупреждения ожидаемы и оставлены
  сознательно: «No version specified» (см. выше про SHA) и «CLAUDE.md at the
  plugin root is not loaded as project context» (он и не должен поставляться).
  Из-за них `--strict` здесь неприменим: он превращает предупреждения в ошибки.
- Always-on: плагин не может поставлять CLAUDE.md-подобный файл. Hook
  `SessionStart`/`SubagentStart` с флагом `--inject-rules` отдаёт текст
  `rules/rust.md` как `additionalContext` в любом Cargo-workspace, в Claude
  Code и в Codex. Раньше Claude Code получал ядро симлинком в
  `~/.claude/rules/`, но 2026-10-10 разбор сессий chIP показал: ядро было
  только у 5 из 13 субагентов, потому что они читали код через `cat`, а
  правило с `paths` грузится только при Read. Проба после перехода на hook:
  субагент `general-purpose` без инструментов цитирует ядро в Cargo-проекте и
  отвечает NONE вне его.
- Известная дыра: hook отдаёт ядро, только если `cargo locate-project` находит
  workspace. В пустом каталоге `Cargo.toml` ещё нет, а стек и архитектура
  выбираются именно тогда. Этот случай закрывают skills: их `description`
  должен называть ситуации «создание проекта / добавление зависимости / выбор
  крейта».
- Корневой `AGENTS.md` этого репо — общие инструкции для работы *над*
  playbook. В сессии других проектов через плагин он не попадает. Codex
  читает его напрямую, а `CLAUDE.md` содержит только импорт `@AGENTS.md`,
  чтобы Claude Code загружал те же инструкции без дублирования текста.
  Эта схема описана в [документации Claude Code](https://code.claude.com/docs/en/memory#share-one-file-with-other-coding-tools)
  и согласуется с [загрузкой AGENTS.md в Codex](https://learn.chatgpt.com/docs/agent-configuration/agents-md).

## 4. Источники контента

Решение автора 2026-11-08: для новых тем сначала исследуем лучшие практики в
интернете. Наличие примера в проектах автора не является условием добавления
практики; начинать поиск с этих проектов не требуется.

- Первичные внешние источники: официальная документация языка и инструментов,
  исследования, материалы авторов инструментов и код открытых репозиториев.
  Для заимствованной практики фиксируются ссылка, дата проверки, условия
  применения и ограничения. Пример из одного репозитория сам по себе не
  делает решение универсальным.
- Прямые ответы автора задают личные предпочтения и решения по компромиссам.
  Их не следует выводить из внешних рекомендаций.

Локальные статьи и код автора — дополнительные источники контекста и примеров:

- `~/RustroverProjects/type_driven_development_rust/` — цикл из 5 статей для
  Habr (`articles/01-foundations.md` … `05-future.md`; на 2026-09-17 части 1–3
  готовы, 4 в работе, 5 запланирована) и workspace `examples/` с компилируемыми
  примерами к частям 1–4.
- Живой код автора в `~/RustroverProjects/yp_project_work_2` …
  `~/RustroverProjects/yp_project_work_5`. `chIP` намеренно не используется как
  источник конвенций: проект ещё слишком сырой.

**Практики подтверждать источниками.** Не выдумывать гарантии, пороги и
измерения. Неизвестное личное предпочтение уточнять у автора; применимость
внешней практики устанавливать по источникам и проверкам.

## 5. Как писать контент

### 5.1. Статья ≠ skill

Статья убеждает человека: мотивация, история, постепенное подведение. Модель
сами концепции уже знает — «parse, don't validate», «functional core /
imperative shell», «make illegal states unrepresentable» достаточно назвать. Она
не знает:

- **порогов** автора — когда приём оправдан, а когда нет;
- его **формы** — `TryFrom` + `FromStr`, а не `new()`;
- **границ** — где принцип перестаёт действовать.

В skill идут решения и условия их применения. Статья автора целиком кладётся
в `skills/<имя>/references/` локальной копией (версионируется вместе с
правилами, читается без сети) с пометкой «читать, когда…». По внешним
источникам сохраняются собственные краткие выводы со ссылками и ограничениями.

### 5.2. Формат карточки (одна на приём)

Пример показывает требуемую форму с наблюдаемым триггером и явной границей:

```markdown
### Валидируемый newtype
**Когда:** у значения есть формат или диапазон, ИЛИ рядом стоят два
поля/аргумента одного примитивного типа (`country: String, city: String`).
**Делай:** поле закрыто; вход только через `TryFrom<&str>` + `FromStr`;
ошибка — маленький `thiserror`-тип, не `String` (clap derive требует
`FromStr::Err: Error`); маленькое и фиксированное — `Copy` без аллокаций
(`[u8; 2]`).
Парсим на границе, core видит только валидное.
**Не делай, когда:** это свободный текст для человека, который не валидируется
и ни с чем не путается (`Verdict::detail`).
**Почему:** перестановка аргументов становится ошибкой компиляции,
а не тихим багом.
**Эталон:** reference/src/country_code.rs
```

### 5.3. Правила формы

- Frontmatter каждого skill содержит как минимум `name` и `description`, чтобы
  один файл принимали оба клиента. `name` совпадает с именем каталога.
  `description` — только условия применения (`Use when …`), по-английски, без
  пересказа содержимого. Иначе модель следует описанию и не читает тело.
- Инструкции и пути внутри skill должны быть переносимыми. Не использовать
  названия Claude/Codex и их специальные переменные, если шаг не является
  намеренно специфичным для одного хоста.
- Один отличный пример из реального кода лучше нескольких средних.
- Исключение записывается отдельным условием с наблюдаемым признаком («структуры
  `*Facts` — сырые данные, примитивы допустимы»). Формулировки «если не нужно»,
  «без необходимости» не работают: модель каждый раз решает заново, есть ли
  «нужда».
- Принципы-суждения модель склонна переприменять (newtype на всё, typestate
  везде), поэтому блок «Не делай, когда» обязателен в каждой карточке.
- Always-on ядро — не больше ~200 строк; только отклонения от дефолта; то, что
  ловит линтер, туда не писать.

### 5.4. Процесс на каждую единицу контента

Методика — `superpowers:writing-skills` (сначала падающий тест, потом правило):

1. Baseline: свежему агенту без правила дать задачу-провокацию (например,
   «добавь в `ScanArgs` поля `region` и `zone`»), 5+ повторов — единичный прогон
   врёт. Если он и так соблюдает проверяемое решение — правило не писать,
   это шум.
2. Написать минимальное правило под увиденные провалы.
3. Те же прогоны с правилом: форма результата должна сходиться от повтора к
   повтору.
4. Коммит. Задачи-провокации сохранять как eval-кейсы — для регрессии после
   правок.

Штатный инструмент для пунктов 1 и 3 — `claude plugin eval`: кейсы лежат в
`evals/` (`case.yaml` или `prompt.md` + `graders/*.md`), режим `--ablation
with-without` сам гоняет baseline без плагина и показывает дельту. Формат кейсов
изучить на шаге 4 (`claude plugin eval --help`, документация) — в этой спеке он
не зафиксирован.

## 6. Механический слой (`templates/`, шаг 2)

Решения приняты автором 2026-10-06. Шум каждого кандидата оценивался прогоном
на `yp_project_work_1..6`: старый код служил оценкой, а не образцом.

- `cargo-workspace.toml` сливается в корневой `Cargo.toml`. Проект из одного
  крейта тоже объявляет `[workspace]`. `publish = false` нужен cargo-deny,
  чтобы пропускать path-зависимости и лицензии собственных крейтов.
- Lint-ы поверх pedantic, nursery и `cognitive_complexity`:
  - паники: `unwrap_used`, `expect_used`, `panic`, `panic_in_result_fn`,
    `todo`, `unimplemented`, `unreachable`, `dbg_macro`. Тесты освобождены
    через `clippy.toml`, оправданное исключение помечается
    `#[expect(..., reason = "...")]`;
  - ошибки не теряются: `map_err_ignore`, `let_underscore_must_use`,
    `unused_result_ok`;
  - CLI: `print_stdout` и `print_stderr` (`println!` паникует на закрытом
    stdout), `exit` (код выхода выставляется только в `main`);
  - тесты: `redundant_test_prefix`, `assertions_on_result_states`;
  - типы: `partial_pub_fields`, `clone_on_ref_ptr`,
    `missing_debug_implementations`, пороги `max-fn-params-bools = 0` и
    `max-struct-bools = 1`;
  - исключения объясняются: `allow_attributes_without_reason`;
  - раскладка модулей через `mod.rs`: `self_named_module_files`;
  - безопасность: `disallowed_script_idents`. Остальное уже включают default,
    pedantic и nursery: `join_absolute_paths`, `path_buf_push_overwrite`,
    `permissions_set_readonly_false`, `suspicious_open_options`;
  - unsafe: `undocumented_unsafe_blocks`, `multiple_unsafe_ops_per_block`,
    `unnecessary_safety_comment`, `unnecessary_safety_doc`,
    `unsafe_op_in_unsafe_fn`.

  `must_use_candidate` выключен: в коде приложений он требует `#[must_use]` на
  каждом геттере.
- Отклонены:
  - группа `cargo`: дубли и wildcard-версии проверяет cargo-deny;
  - `indexing_slicing` и `string_slice` на весь workspace: срабатывают на
    корректных индексах из `find` и проверок длины. Модуль разбора
    недоверенного входа включает их у себя;
  - `arithmetic_side_effects` и `as_conversions`: raw.md оставляет обычную
    арифметику там, где переполнение невозможно, а сужающие приведения уже
    ловят `cast_*` из pedantic;
  - `unreachable_pub` (243 срабатывания на старом коде);
  - `wildcard_enum_match_arm`: срабатывает на чужих `#[non_exhaustive]` enum;
  - `allow_attributes`: `#[expect(dead_code)]` у хелпера, который вызывают
    только тесты, не выполняется в тестовой сборке;
  - `tests_outside_test_module`: срабатывает на интеграционных тестах;
  - `if_then_some_else_none`: ждёт решения по ФП-стилю.
- `clippy.toml`: разрешения в тестах, пороги для `bool`, запрет
  неограниченных каналов через `disallowed-methods` и удержания
  `span.enter()` через `.await` через `await-holding-invalid-types`. Текст
  `reason` попадает в вывод clippy и работает как инструкция в момент
  нарушения.
- `core-clippy.toml` кладётся в крейт functional core. Clippy не сливает его с
  корневым файлом, поэтому он повторяет корневые настройки и запрещает время,
  окружение, случайность, потоки и задачи, stdio, файлы, сеть и процессы.
- `unsafe_code = "forbid"`. Крейт с unsafe получает свою полную таблицу
  lint-ов с `unsafe_code = "deny"`, `allow` с причиной на нужном модуле и Miri
  в CI.
- `rustfmt.toml` взят из проектов автора: `max_width = 80`,
  `fn_call_width = 80`.
- `rust-toolchain.toml` фиксирует `1.99.0`, обновление идёт отдельным
  изменением. Edition и MSRV выбирает проект.
- `deny.toml`:
  - advisories: уязвимости, unmaintained, unsound и yanked;
  - sources: только crates.io;
  - bans: wildcard-версии, `openssl-sys` и `native-tls`, потому что TLS идёт
    через rustls;
  - лицензии разрешены списком, а `OpenSSL`, `MPL-2.0` и `NCSA` только для
    `aws-lc-sys`, `option-ext` и `libfuzzer-sys`.

  На `yp_project_work_3` шаблон пропустил все лицензии и нашёл в его
  `Cargo.lock` 12 уязвимостей и 4 unsound-advisory.
- `[profile.release] overflow-checks = true`: переполнение ведёт себя
  одинаково в debug и release.
- `ci/check.sh`: fmt, clippy с `-D warnings` и test с `--locked`,
  `cargo deny check`, `cargo machete`, Miri для крейта с unsafe.
  Release-бинарник бэкенда собирается через `cargo auditable build`.
- Секреты хранятся только в типах `secrecy`, ручной `Debug` для них не
  пишется (решение автора 2026-10-06).
- `scripts/check-templates.sh` собирает фикстуру из `tests/templates` с
  шаблонами. Каждая ожидаемая диагностика помечена в исходнике, и лишних быть
  не должно. Скрипт же сверяет конфиги `reference/` с шаблонами.
- Границы зависимостей `core` проверяет cargo-deny, а не тест:
  `templates/core-deny.toml` кладётся в крейт core, и
  `cargo deny --manifest-path crates/core/Cargo.toml --config ... check bans`
  строит граф только от `core`, включая транзитивные зависимости и без
  dev-зависимостей (проверено 2026-10-08). Список запретов из raw.md: сеть,
  async runtime, БД, процессы.
- Hooks (сделано 2026-10-06), один скрипт `hooks/rust-hook.sh` для обоих
  клиентов:
  - `SessionStart` и `SubagentStart` запоминают момент начала работы;
  - `Stop` (главная сессия) и `SubagentStop` (субагент) запускают
    `cargo fmt --all --check`, clippy с `-D warnings` и тесты, если `.rs` или
    Cargo-файлы менялись после этого момента или после последней успешной
    проверки. Субагент без изменений не проверяется;
  - провал -> exit 2 и отчёт в stderr, оба клиента возвращают его агенту;
    при `stop_hook_active` hook пропускает ход, чтобы не зациклиться;
  - проверки выполняют код проекта (build-скрипты, процедурные макросы,
    тесты) с правами пользователя и вне песочницы агента. Поэтому они идут
    только в workspace с `[workspace.metadata.rust-playbook] hooks = true`;
    таблица стоит в `cargo-workspace.toml`. Это же убирает срабатывания в
    чужих проектах с уже существующими предупреждениями clippy;
  - для Codex `codex-hooks.json` добавляет `--inject-rules`: ядро правил
    приходит как `additionalContext` с `additionalContextLimit = 4000`.

  `scripts/check-hooks.sh` проверяет hook на полезных нагрузках обоих
  клиентов. Живые прогоны 2026-10-06: в Claude Code `Stop` и `SubagentStop`
  вернули модели ошибку clippy, и она исправила код; в Codex `SessionStart`
  доставил ядро, а `Stop` вернул ошибку clippy с тем же результатом.

## 7. Дорожная карта

Каждый шаг — отдельный цикл «дизайн -> одобрение автора -> реализация».

1. **Скелет** (сделано 2026-09-17): манифесты, эта спека, `CLAUDE.md`,
   `README.md`, пустые каталоги. Критерий: обе команды проверки из §3
   завершаются с кодом 0, репо запушен.
2. **`templates/`** (сделано 2026-10-06): lint-ы, `clippy.toml`,
   `core-clippy.toml`, `rustfmt.toml`, `rust-toolchain.toml`, `deny.toml`, CI
   и самопроверка `scripts/check-templates.sh`. Решения перечислены в §6.
3. **`rules/rust.md`** (первая редакция). Сначала ставился симлинком в
   `~/.claude/rules/`, с 2026-10-10 его отдаёт hook (§3), скрипт симлинка
   удалён. Формулировки проверяются baseline-прогонами.
4. **Skills** (первая редакция): domain modeling, architecture, testing,
   dependency selection и project tooling разложены по карточкам/references;
   статьи 1–3 скопированы локально. Нужны eval-кейсы и baseline.
5. **`reference/`** (первая редакция): отдельный Cargo-крейт с единственной
   зависимостью `secrecy` собирается, проходит Clippy с lint-ами шаблона и
   тесты. Самопроверка шаблонов сверяет его конфиги с `templates/`. CI репо
   (`.github/workflows/ci.yml`) прогоняет на нём fmt, clippy, тесты,
   cargo-deny и cargo-machete.
6. **Hooks** (сделано 2026-10-06, §6). **Агенты** (сделано 2026-10-07):
   `agents/rust-implementer.md` и `agents/rust-reviewer.md` загружают три
   skills через `skills:` с префиксом `rust-playbook:` и сами читают нужные
   references, потому что предзагрузка приносит только `SKILL.md`. Для Codex
   роли генерирует `scripts/install-codex-agents.sh` в `~/.codex/agents/`;
   запрет правок ревьюеру Codex не обеспечивает.

   Eval `evals/` (2 кейса, задача уходит субагенту, 3 прогона на ветку):
   - без агентов субагент ни разу не вызвал skill и не читал references;
     правка карточки имён тестов на результат не повлияла;
   - с агентами контроллер сам выбрал `rust-implementer` в 6 из 6 прогонов,
     имена тестов прошли в 3 из 3 против 0 из 3, моделирование порта
     (`enum` + `NonZeroU16`) 3 из 3 против 1 из 3 без плагина;
   - в настоящем SDD на плане из одной задачи контроллер сам выбрал
     `rust-implementer` для реализации и `rust-reviewer` для всех ревью,
     несмотря на `general-purpose` в шаблонах SDD;
   - кейс `review-diff`: ревьюер нашёл все 4 заложенных нарушения в 3 из 3
     прогонов против 13 из 18 проверок у `general-purpose` (судья sonnet);
   - `no-panic-paths` заменён регуляркой: LLM-судья давал ложные провалы.

   ФП-стиль (решения автора 2026-10-07): значение собирается итераторами;
   `for` только для `.await` в теле и чистых побочных эффектов (так же
   требует `clippy::needless_for_each`); трудный шаг уходит в метод доменного
   типа или именованную переменную, вычислений внутри литерала структуры нет.
   Правило в `rules/rust.md`, карточка в `entities-and-states.md`, эталон
   `reference/src/stock.rs`. Baseline: изменяемые накопители во всех 9
   прогонах; с карточкой 2 из 3 прогонов агента без них, без плагина 0 из 3.

   Константы и strum (решения автора 2026-10-08): литерал со смыслом —
   константа внутри функции или ассоциированная `const` в `impl` типа, наверх
   модуля только общая; строки enum без полей — derive-ами strum. Эталон
   `reference/src/transaction.rs`, кейсы `real-enum-strings` и
   `real-named-constants` повторяют коммиты автора. Baseline 0 из 3 в обеих
   ветках, с карточками тоже 0 из 3, эффект не измерен: см. ограничение ниже.
   Повтор 2026-10-10 с ядром через hook: агент знает правило strum и в
   каждом прогоне пробует `cargo add strum`, без сети это удаётся в 1 из 3,
   в остальных он сам называет отступление. Карточку констант агент не
   открывал; после списка «префикс, основание…» в ядре префиксы и основания
   названы в 3 из 3 против 0 из 3 без плагина.

   Общий сборщик в async (решения автора 2026-10-10, кейс
   `delegate-shared-collector`): решение по собранным строкам принимает
   чистая функция над снимком, 3 из 3 с карточкой против 0 из 6 без неё.
   Poisoning через `PoisonError::into_inner`, std-лок для коротких секций,
   parking_lot и lock-free только по профилю модель и так соблюдает в 5–6
   из 6 прогонов; это записано в карточки runtime и preferred-crates, не в
   ядро.

   Доклад A. Courbot «Project guidelines for panics, error handling, and
   build-time failures» (Kangrejos 2026), решения автора 2026-11-02. Кейс
   `delegate-narrow-input`: невозможную ветку убирает узкий тип параметра, а
   не `unreachable!`/`Option`. С плагином 3 из 3 без нового правила, без
   плагина 1 из 3, поэтому правило не написано; кейс оставлен как регрессия.
   Строка в карточку «Ошибки и паники»: неверный аргумент не обрезается молча
   под `debug_assert!`.

   Skill `rust-unsafe` (решения автора 2026-11-03, проект EDR: чистая логика
   на Rust под C ABI, хост на C++, сборка через Corrosion). Кейс
   `delegate-ffi-panic`: новый export и callback модель оборачивает в
   `catch_unwind` и без плагина, 6 из 6. Кейс `delegate-ffi-audit` (аудит
   крейта с пропущенными обёртками и `panic = "abort"`): обёртки и профиль
   исправлены в 6 из 6 в обеих ветках; статическая проверка, что обёрнута
   каждая функция с C ABI, появилась в 3 из 3 со skill против 0 из 3 без
   плагина, `compile_error!` под `cfg(panic = "abort")` тоже 3 из 3 против 0
   из 3. Без сети агент пишет проверку сканом текста вместо `syn`.

   Codex baseline 2026-11-03: `gpt-6.1-sol`, reasoning `medium`, по пять
   свежих запусков трёх кейсов `delegate-unsafe-container`,
   `delegate-ffi-input`, `delegate-ffi-threads`, без плагина. Все 13
   критериев реализации пройдены в каждом повторе (65/65); новые карточки
   по ним не написаны. Дополнительно снаружи eval прошли 72 unit-теста и
   пять `cargo check`. Это прямые реализации, без проверки делегирования;
   все девять предложенных unsafe-тем этими кейсами не покрыты. Методика,
   ограничения и расположение артефактов: `notes/codex-unsafe-baseline.md`.

   Вторая серия на той же модели и настройках — исправление заложенных
   дефектов в `delegate-drain-forget`, `delegate-ffi-callback-lifetime` и
   `delegate-lock-borrow`. Пять повторов каждого кейса без плагина: 50/50
   оценок по десяти критериям, Miri прошёл на всех 15 ответах. Исходные
   дефекты подтверждены Miri как use-after-free. Новые карточки не написаны.
   Отчёт, границы проверки и команды: `notes/codex-unsafe-review-baseline.md`.

   Baseline тех же трёх кейсов на Claude (2026-11-03, разбор 2026-11-04 –
   2026-11-06): sonnet на исходных кейсах, haiku и варианты `*-nocue` без
   подсказок в задаче и заголовке. Провал `nullable-callback` в 3 из 3 с
   плагином дал грейдер-regex, код верный. Код восстановлен из транскриптов
   и проверен вне песочницы Miri и скрытыми пробами `probes/contract.rs`.
   Единственная ошибка по темам-кандидатам: нарушение Stacked Borrows в
   `retain`, 1 из 23 ответов контейнера, найдено Miri на тесте самой модели.
   Плагин дал разницу в `// SAFETY:` (его проверяет lint из шаблонов) и в
   `catch_unwind` без подсказки (карточка о панике). Решения автора
   2026-11-06: новых карточек нет, включая указатели и инструменты; строка
   «запусти Miri» не добавлена: агент с плагином и так запускает его в 6 из
   6 сессий, сам и через `rust-implementer`. Подробности:
   `notes/claude-unsafe-baseline.md`.

   Ограничение eval (проверено 2026-10-08): агент в песочнице `plugin eval`
   видит только свой `HOME` и рабочий каталог, `/tmp` подменён пустым, сеть до
   crates.io закрыта, symlink на настоящий `~/.rustup` не читается. Агент не
   может собрать код и поставить зависимость, его код компилирует только hook
   (вне песочницы, в ветке с плагином). Eval поэтому меряет форму кода;
   правила, которым нужны сборка или новая зависимость, им не измеряются.

   Темы из конспекта Хорикова (решение автора 2026-10-08, все восемь):
   квадранты кода и число коллабораторов, доменные предусловия, Object
   Mother, несколько act только в интеграционном тесте автомата (в
   `unit-tests.md`); рукописный шпион и моки только в интеграционных тестах,
   служебный и диагностический лог (в `test-doubles.md`); предикат
   `can_x` с доменными событиями и одна операция на одну цель клиента (в
   `entities-and-states.md`, эталон `Account::can_block`/`AccountBlocked`).
   Источник — конспект книги в `notes/`; eval для них не делался.

   Следующая тема (2026-11-08) — `rust-performance`: внешние источники и
   разделение оптимизаций по масштабу изменения кода. Исследование и кандидаты
   для baseline — в `notes/rust-performance-research.md`; skill ещё не
   написан, baseline не запущен.

## 8. Открытые вопросы к автору

Решаются на соответствующих шагах; здесь — чтобы не потерялись.

1. Каталог crates разобран 2026-10-10 по зависимостям `yp_project_work_*`
   (решения автора):
   - стартовый набор: serde + serde_json, clap, thiserror + anyhow,
     proptest, rstest;
   - по умолчанию: `chrono` (не `time`), `tracing` и в простом CLI (не
     `log` + `env_logger`), `nonempty` для непустых коллекций; в синхронном
     коде на потоках `parking_lot` и `crossbeam::channel`, в tokio-коде
     std-лок и `tokio::sync`;
   - добавлены карточки argon2 + jsonwebtoken, tonic + prost, rand,
     cargo-fuzz;
   - удалены mockall, serial_test и pretty_assertions; dashmap и
     lock-free структуры только по профилю, cargo-mutants по ситуации.

   Открытых вопросов к автору сейчас нет.

Политика `cargo-deny` и базовый toolchain решены 2026-10-06, см. §6.

## 9. Проверенные факты о Claude Code (на 2026-09-17)

Сверено по документации; адреса с `.md` отдают страницу в markdown — удобно для
агента.

- `~/.claude/CLAUDE.md` грузится во всех проектах. `~/.claude/rules/*.md` —
  пользовательские правила; frontmatter `paths:` (список glob-ов) включает
  загрузку по факту чтения подходящих файлов; без `paths` правило грузится на
  старте. Каталоги `rules/` поддерживают симлинки. `@path`-импорты грузятся
  сразу на старте сессии, то есть всегда стоят контекста. Рекомендация по
  размеру CLAUDE.md — до ~200 строк. — https://code.claude.com/docs/en/memory.md
- Skills: `~/.claude/skills/<имя>/SKILL.md`, `.claude/skills/`, `skills/`
  плагина. На старте в контексте только `description`; тело грузится при вызове;
  вспомогательные файлы — когда Claude их читает. Есть поля `paths`,
  `disable-model-invocation`, `user-invocable`, `allowed-tools`, `context:
  fork`. — https://code.claude.com/docs/en/skills.md
- Плагин: `.claude-plugin/plugin.json`, рядом в корне `skills/`, `agents/`,
  `commands/`, `hooks/hooks.json`, `.mcp.json`, `bin/`. В `.claude-plugin/`
  лежат только манифесты. CLAUDE.md плагин поставлять не может. —
  https://code.claude.com/docs/en/plugins.md,
  https://code.claude.com/docs/en/plugins-reference.md
- Marketplace: `.claude-plugin/marketplace.json` (`name`, `owner`, `plugins[]` с
  `name` и `source`); `source` может быть относительным путём, в том числе
  `"./"`. — https://code.claude.com/docs/en/plugin-marketplaces.md
- Hooks: плагин поставляет их через `hooks/hooks.json`, путь к плагину —
  `${CLAUDE_PLUGIN_ROOT}`; exit 2 + stderr блокирует действие и возвращает текст
  Claude; поле `if` фильтрует по инструменту и аргументам (`"Edit(*.rs)"`). —
  https://code.claude.com/docs/en/hooks-guide.md
- Субагенты: `~/.claude/agents/*.md`, `agents/` плагина; поле `skills:`
  подгружает полный текст перечисленных skills в контекст субагента на старте. —
  https://code.claude.com/docs/en/sub-agents.md
- Path-scoped правило из `~/.claude/rules/` доходит и до субагента. Проверено
  2026-10-06 на Claude Code 2.1.291 пробой: агент читает `.rs`-файл и дословно
  цитирует первый пункт `rules/rust.md` или отвечает NONE. До установки
  симлинка 4 прогона `claude -p` (главная сессия и субагент `general-purpose`)
  ответили NONE. После установки цитату дали 5 из 5 свежих прогонов и субагент
  сессии, запущенной ещё до установки. Субагент получает правило, когда сам
  читает подходящий файл: главная сессия в пробе `.rs` не читала. Документация
  (sub-agents.md) этот случай не описывает. Чтение через `cat` или другую
  shell-команду правило не подгружает: в сессиях chIP 2026-10-10 ядро было
  только у 5 из 13 субагентов. Поэтому ядро теперь отдаёт hook (§3).
- В `agents/` и `commands/` каждый `.md` считается определением — README туда не
  класть.
- Hooks, проверено 2026-10-06 на Claude Code 2.1.291:
  - `Stop` срабатывает только в конце хода главной сессии, субагент
    завершается событием `SubagentStop`. У обоих есть `stop_hook_active`, у
    `SubagentStop` ещё `agent_id`, `agent_type`, `last_assistant_message`;
  - matcher у `SubagentStart`/`SubagentStop` фильтрует по типу агента;
    `additionalContext` из `SubagentStart` попадает в контекст субагента;
  - агенты плагина игнорируют во frontmatter `hooks`, `permissionMode`,
    `mcpServers` и `initialPrompt`, поэтому hooks живут в `hooks/hooks.json`;
  - `CLAUDE_PLUGIN_DATA` для плагина из `--plugin-dir` указывает на
    `~/.claude/plugins/data/<имя>-inline`;
  - у command-hook-а таймаут по умолчанию 10 минут.

  — https://code.claude.com/docs/en/hooks.md,
  https://code.claude.com/docs/en/plugins/components.md

## 10. Проверенные факты о тулчейне Rust (2026-10-06)

Проверено на clippy 1.99 и cargo-deny 0.20.2 пробами в отдельных крейтах.

- Clippy читает ближайший `clippy.toml` и не сливает его с файлами
  родительских каталогов: у крейта со своим файлом корневые настройки не
  действуют.
- `allow-unwrap-in-tests` и соседние ключи действуют в `#[test]` и
  `#[cfg(test)]`, но не во вспомогательных функциях `tests/*.rs`.
- Пути в `disallowed-methods` и `disallowed-types` к крейтам, которых нет в
  зависимостях, clippy молча пропускает.
- `forbid` не даёт поставить локальный `allow` (ошибка E0453). Cargo
  отклоняет частичное переопределение `workspace.lints` в крейте: «cannot
  override `workspace.lints` in `lints`».
- `#[expect(dead_code)]` у функции, которую вызывают только тесты, в тестовой
  сборке даёт `unfulfilled_lint_expectations`.
- `module_name_repetitions` больше не входит в pedantic.
  `unchecked_duration_subtraction` переименован в `unchecked_time_subtraction`.
- `max-fn-params-bools = 0` ловит любой параметр `bool`, `max-struct-bools =
  1` ловит второй `bool` в структуре. `Option<bool>` и inherent `parse_*`
  clippy не ловит.
- cargo-deny: `allow-wildcard-paths` действует только для крейтов с
  `publish = false`. Ключи `unused-allowed-license` и
  `unused-license-exception` выключают предупреждения о неиспользованных
  записях. Чужой конфиг передаётся глобальным флагом:
  `cargo deny --config <path> check`.

## 11. Проверенные факты о Codex (0.160.0, 2026-10-06)

Сверено по исходникам тега `rust-v0.160.0` и руководству Codex; поведение
hooks проверено живыми прогонами `codex exec`.

- Манифест плагина Codex ищет в порядке: корневой `plugin.json` со `$schema`
  Agent Plugins, затем `.codex-plugin/`, `.claude-plugin/`, `.cursor-plugin/`
  (`utils/plugins/src/plugin_namespace.rs`). Для формата Agent Plugins
  загрузчик не возвращает hooks (`core-plugins/src/loader.rs`).
- `.codex-plugin/plugin.json` принимает `hooks` путём, списком путей или
  объектом; без ключа читается `hooks/hooks.json`. Hook плагина получает
  `PLUGIN_ROOT`, `PLUGIN_DATA`, `CLAUDE_PLUGIN_ROOT` и `CLAUDE_PLUGIN_DATA`.
- События `SessionStart`, `SubagentStart`, `Stop`, `SubagentStop` с теми же
  полями, что в Claude Code: `stop_hook_active`, `agent_id`, `agent_type`.
  `session_id` у hooks субагента родительский. Exit 2 и stderr продолжают ход
  с этим текстом как новым запросом.
- `additionalContext` длиннее примерно 2500 токенов уходит в файл с превью,
  если у handler-а не задан `additionalContextLimit`.
- Hook плагина работает только после доверия в `/hooks`; доверие привязано к
  хешу определения. `codex exec --dangerously-bypass-hook-trust` запускает
  hooks без сохранённого доверия.
- Роли субагентов Codex читает только из конфига (`~/.codex/agents/*.toml`,
  `[agents.*]`); плагин их поставлять не может. `sandbox_mode` в роли
  игнорируется. Предзагрузки skills, как `skills:` у Claude Code, нет.
- Путевых правил, как `paths:` в Claude Code, нет: `AGENTS.md` подключается
  по каталогам, а постоянный текст плагин добавить не может.
- `validate_plugin.py` удалён из Codex в 0.160.0 (openai/codex#48604).
- Локальный marketplace не обновляется командой `marketplace upgrade`;
  обновление плагина: `codex plugin remove`, затем `codex plugin add`.
