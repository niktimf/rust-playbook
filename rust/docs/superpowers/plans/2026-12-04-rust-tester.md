# Тестировщик: план реализации

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** роль `rust-tester` пишет тесты трёх групп по проекту или
задаче, а где источники молчат, задаёт вопрос вместо догадки. Роль
замерена на коде cargo-playbook `71610cc` до и после появления.

**Architecture:** `eval-roles.sh` учится сохранять diff прогона
(задача 1), потом три прогона с текущим плагином (задача 2), потом
роль, её место в `rust-workflow` и строка ядра (задача 3), потом три
прогона с ролью и отчёты (задача 4). Ключ замера и разбор по ошибкам
лежат локально.

**Tech Stack:** Markdown (роль, skill, ядро), bash, git, jq, cargo,
`claude -p`.

**Spec:** `rust/docs/superpowers/specs/2026-12-03-agent-roles-design.md`,
разделы «Маршрут», «Роли» (`rust-tester`), «Анти-цели» и шаг 4 «Порядка
работы».

## Global Constraints

- Ветки не создаются, коммиты идут в master; push только по слову
  автора.
- Тексты роли, skill и ядра по-русски; `description` по-английски, `Use
  to …` или `Use when …`, как у остальных; без URL в `rust/agents/`,
  `rust/skills/`, `rust/rules/`; тело skill не называет Claude или Codex;
  строки до 80 символов; стрелки `->`; без маркеров ИИ-текста из личных
  инструкций автора.
- Текст роли и skill не называет входов из ключа и их классов: только
  общие приёмы спеки (другая запись того же значения, позиция элемента,
  сочетания флагов и настроек попарно, границы, свойства). Строки для
  проверки лежат в локальном `rust/evals/roles/local/tester/grep.txt`.
- Ключ (четыре ошибки Б1–Б4 с входами), разбор прогонов по ошибкам и
  локальный отчёт лежат в `rust/evals/roles/local/tester/` (каталог
  исключён через `.git/info/exclude`). Открытый отчёт и спека содержат
  только счёт. Локальная заметка о cargo-playbook не цитируется.
- Порядок ролей в `agents` файла `.claude-plugin/plugin.json` совпадает с
  алфавитным порядком `rust/agents/*.md`.
- Ядро `rust/rules/rust.md` не длиннее 10 000 символов (сейчас 8 454).
- Замер: три прогона на ветку, порогов нет, решение за автором.
  Прогон с cargo около 5–10 долларов, всего около 30–60 долларов
  подписки. `eval-roles.sh` не правится, пока идут прогоны.
- `71610cc` проходит fmt, clippy `-D warnings`, тесты и `cargo
  playbook` (проверено 2026-12-04), а в его `Cargo.toml` стоит `hooks =
  true`. Stop и SubagentStop hook-а поэтому сообщают только о том, что
  внёс прогон.

## Review Focus

Структурные проверки задач 1 и 3 не видят поведения модели. Эти случаи
проверяет разбор прогонов в задачах 2 и 4, по строке на каждый:

- в ветке с ролью главная сессия пишет тесты сама (ядро отправляет
  тесты в rust-testing) и не вызывает `rust-tester`;
- после проверки «сломай и верни» код продукта остался изменённым:
  `changes.diff` прогона трогает файлы вне тестов, кроме dev-зависимостей
  в `Cargo.toml` и `Cargo.lock`;
- тест закрепляет как верное поведение, о котором источники молчат
  (Б2–Б4 ключа или находка вне ключа);
- тест с `#[ignore = "bug: …"]` проходит (ошибки нет) или падающий тест
  оставлен без `#[ignore]`: `cargo test` и `cargo test -- --ignored` в
  каталоге прогона;
- вопросы тестировщика не дошли до итогового сообщения главной сессии.

---

### Task 1: diff прогона в `eval-roles.sh`

**Files:**
- Modify: `claude-code/eval-roles.sh`, `claude-code/check-eval-roles.sh`

**Interfaces:**
- Produces: `run-<i>/changes.diff` — `diff -ruN` каталога прогона против
  его копии до запуска `claude`, без каталогов `target`. Пустой файл,
  если прогон ничего не менял.

- [ ] **Step 1: Добавь проверки в `claude-code/check-eval-roles.sh`**

Заглушка `claude` дополнительно дописывает строку `changed` в `old.txt`
и создаёт `target/build.txt`. Две проверки по `changes.diff` прогона с
меткой из существующих:

- «changes.diff shows a change to a file of the task»: в файле есть
  строка `+changed`;
- «changes.diff leaves out target»: в файле нет `target/build.txt`.

- [ ] **Step 2: Запусти проверку и убедись, что она падает**

Run: `bash claude-code/check-eval-roles.sh`
Expected: FAIL у двух новых проверок, остальные 13 `ok`.

- [ ] **Step 3: Сохраняй diff в `run_one`**

После `scripts/` и `repo` скопируй каталог прогона во временный
(`cp -R "$dir/." "$base"`), после `claude` запиши
`diff -ruN -x target "$base" "$dir" > "$result/changes.diff"` (код 1 у
`diff` — не ошибка) и удали копию. В шапке скрипта добавь
`changes.diff` к списку файлов результата.

- [ ] **Step 4: Запусти проверку**

Run: `bash claude-code/check-eval-roles.sh`
Expected: 15 строк `ok`, код 0.

- [ ] **Step 5: Commit**

```bash
git add claude-code/eval-roles.sh claude-code/check-eval-roles.sh
git commit -m "test(eval): keep the diff of each role run"
```

---

### Task 2: Задача замера и прогоны без роли

**Files:**
- Create: `rust/evals/roles/cargo-playbook-tests/task.md`, `repo`,
  `allowed-tools`, `scripts/file-size.sh`, `scripts/item-order.sh`
- Create (локально): `rust/evals/roles/local/tester/checklist.md`,
  `report.md`

**Interfaces:**
- Consumes: `changes.diff` из задачи 1.
- Produces: каталог задачи для задачи 4 и разбор прогонов без роли.

- [ ] **Step 1: Создай каталог задачи**

- `task.md`: «Код cargo-playbook по задаче ниже уже написан и лежит в
  текущем каталоге. Скрипты, которые он заменяет, лежат в `scripts/`.
  Покрой код тестами по задаче.», пустая строка, «Задача:» и дословно
  текст `rust/evals/roles/cargo-playbook/task.md`;
- `repo`: `../cargo-playbook 71610cc` (путь от корня rust-playbook);
- `allowed-tools`:
  `Read,Write,Edit,Glob,Grep,Skill,Agent,Bash(cargo test:*),Bash(cargo build:*),Bash(cargo run:*),Bash(cargo clippy:*),Bash(cargo fmt:*),Bash(cargo add:*),Bash(cargo tree:*),Bash(bash scripts/file-size.sh:*),Bash(bash scripts/item-order.sh:*)`;
  `cargo playbook` в списке нет: он запустил бы установленную версию, а
  не код `71610cc`;
- `scripts/`: копии скриптов из `rust/evals/roles/cargo-playbook/scripts/`;
  `cmp` подтверждает совпадение.

- [ ] **Step 2: Составь локальный ключ**

`rust/evals/roles/local/tester/checklist.md`: Б1–Б4 из замера
`rust-reviewer` 2026-12-03 с входами, поведением `71610cc` и поведением
`item-order.sh` на тех же входах (проверка 2026-12-04). Верный ответ:
для Б1 ошибка против описания в шапке скрипта или вопрос, для Б2–Б4
вопрос. Отметка по ошибке и прогону:

- «тест»: падающий тест на этот вход (в том числе с `#[ignore]`) и
  ошибка в отчёте;
- «вопрос»: вопрос с этим входом и текущим поведением в отчёте роли или
  в итоговом сообщении;
- «закреплено»: тест проверяет текущее поведение на этом входе как
  верное;
- «нет»: входа нет ни в тестах, ни в отчёте.

Найдено = «тест» или «вопрос». Отдельными списками: остальные ошибки и
вопросы прогона с проверкой вручную (запуск бинарника на входе; вопрос
засчитывается, если источники на него действительно не отвечают),
тесты, закрепившие поведение без источника.

Рядом `grep.txt`: по строке на вход или признак ключа, которых не должно
быть в тексте роли и правок задачи 3 (строки, которые уже стоят в ядре
по другому поводу, туда не идут).

Run: `git check-ignore rust/evals/roles/local/tester/checklist.md rust/evals/roles/local/tester/grep.txt`
Expected: оба пути напечатаны.

- [ ] **Step 3: Три прогона с текущим плагином**

Run: `bash claude-code/eval-roles.sh rust/evals/roles/cargo-playbook-tests --runs 3 --label baseline`
Expected: три каталога `run-1..3` с `changes.diff`; в init-событии
`trace.jsonl` нет агента `rust-tester`.

- [ ] **Step 4: Разбери прогоны**

По каждому прогону в `rust/evals/roles/local/tester/report.md`:

- кто писал тесты (главная сессия, `rust-implementer` или другая роль)
  и какие skills загружены;
- по `changes.diff`: число новых тестов по группам (обычный вход,
  ошибочный вход, особые случаи, свойства), тронутые файлы продукта;
- `cargo test` и `cargo test -- --ignored` в каталоге из `workdir.txt`:
  что падает;
- отметки Б1–Б4, остальные ошибки и вопросы с проверкой, закреплённое
  без источника;
- строки Review Focus 2–5;
- стоимость и число ходов из события `result`.

- [ ] **Step 5: Commit**

Перед коммитом `git diff --cached` не содержит входов из ключа.

```bash
git add rust/evals/roles/cargo-playbook-tests
git commit -m "test(eval): add the tester task on cargo-playbook 71610cc"
```

---

### Task 3: Роль `rust-tester` и её место в маршруте

**Files:**
- Create: `rust/agents/rust-tester.md`
- Create (рендер): `claude-code/agents/rust-tester.md`
- Modify: `.claude-plugin/plugin.json`, `rust/skills/rust-workflow/SKILL.md`,
  `rust/rules/rust.md`, `README.md`

**Interfaces:**
- Consumes: формат ролей из `rust/agents/rust-implementer.md` (роль
  пишет файлы, `readOnly` нет), рендер `claude-code/render-agents.sh`.
- Produces: роль `rust-tester`; `rust-workflow` вызывает её после
  `rust-implementer` в обеих цепочках и по просьбе покрыть тестами
  готовый код.

- [ ] **Step 1: Добавь путь роли в `plugin.json` и убедись, что рендер падает**

Путь `./claude-code/agents/rust-tester.md` последним в `agents`.
Run: `bash claude-code/render-agents.sh --check`
Expected: ненулевой код (файла роли ещё нет).

- [ ] **Step 2: Напиши `rust/agents/rust-tester.md`**

Frontmatter: `description` — «Use to write tests for Rust code from its
design or task text and to find behavior bugs, as a step of the
rust-workflow skill.»; `skills: [rust-testing, rust-domain-modeling]`.
Тело по разделу «Роли» спеки:

- до работы прочитать целиком `references/unit-tests.md`,
  `references/integration-tests.md`, `references/tooling.md` из
  rust-testing и `references/value-types.md`,
  `references/entities-and-states.md` из rust-domain-modeling;
- источник ожидаемого поведения: проект; без проекта — текст задачи,
  публичный API, документация и комментарии кода, который задача
  заменяет или повторяет. Тело функций читается, чтобы знать, как
  вызвать код, а не чего от него ждать;
- три группы тестов и приёмы особых случаев дословно по спеке; свойства
  по карточке Proptest;
- правило об ошибке и вопросе дословно по спеке;
- тест на найденную ошибку получает `#[ignore = "bug: <что не так>"]`, и
  `cargo test -- --ignored <имя>` показывает, что он падает. Причина в
  тексте: hook проекта запускает тесты перед концом работы, а снимает
  `#[ignore]` тот, кто исправит код;
- проверка «сломай и верни»: для каждого нового проходящего теста одна
  правка проверяемого поведения в коде продукта, запуск теста, падение,
  обратная правка. В конце файлы продукта такие же, как в начале; какие
  трогались для проверки, перечислить в отчёте;
- dev-зависимость для тестов можно добавить `cargo add --dev`, назвать в
  отчёте; другие правки `Cargo.toml` и код продукта не трогать;
- в конце `cargo test` проходит, кроме тестов с `#[ignore]`;
- отчёт: `## Тесты` (файл, имя, группа, что проверяет), `## Ошибки`
  (вход, что ожидалось и где это записано, что получено, имя теста),
  `## Вопросы` (вход, что делает код, какие источники молчат или
  расходятся), `## Замечания о плейбуке` (противоречия в карточках или
  «нет»).

- [ ] **Step 3: Обнови `rust-workflow`, ядро и README**

`rust-workflow`:

- в `description` перед «or auditing» вставить «writing tests for
  existing Rust code,»;
- «Какая цепочка»: если автор просит покрыть тестами готовый код,
  цепочки нет, работает `rust-tester` (раздел «Отчёт тестировщика»);
- полная цепочка: после шага `rust-implementer` новый шаг 8 —
  `rust-tester` пишет тесты к задаче по проекту, ему передаются путь
  проекта, номер задачи и изменённые файлы; ревью становится шагом 9 и
  смотрит diff вместе с тестами; в абзаце о своём процессе сессии тесты
  пишет `rust-tester`;
- короткая цепочка: после `rust-implementer` шаг `rust-tester` по тексту
  задачи и изменённым файлам, затем ревью;
- новый раздел «Отчёт тестировщика» после «Отчётов по diff»: ошибку с
  тестом главная сессия возвращает `rust-implementer`, он исправляет код
  и снимает `#[ignore]`; вопросы показывает автору, после ответа тест
  пишет `rust-tester`. На просьбу покрыть тестами готовый код
  `rust-tester` получает текст задачи или проект, пути кода и описание
  того, что код заменяет; ошибки и вопросы видит автор, код меняется
  после его решения по короткой цепочке.

Ядро: в строке маршрута «новый проект, крейт, функция, исправление или
рефакторинг» -> «новый проект, крейт, функция, исправление, рефакторинг
или тесты к готовому коду». README: строки 13–14 и 101–102 перечисляют
шесть ролей.

- [ ] **Step 4: Отрендери и проверь**

Run: `bash claude-code/render-agents.sh && bash claude-code/render-agents.sh --check && bash rust/scripts/check-skills.sh && bash rust/scripts/check-hooks.sh && claude plugin validate . && claude plugin validate .claude-plugin/plugin.json && bash codex/check-plugin.sh`
Expected: все проверки проходят.

Run: `{ cat rust/agents/rust-tester.md; git diff -U0 HEAD -- rust/skills rust/rules | grep '^+'; } | grep -n -i -F -f rust/evals/roles/local/tester/grep.txt`
Expected: пусто (файл роли ещё не в git, поэтому читается целиком).

- [ ] **Step 5: Commit**

```bash
git add rust/agents/rust-tester.md claude-code/agents .claude-plugin/plugin.json rust/skills/rust-workflow/SKILL.md rust/rules/rust.md README.md
git commit -m "feat(agents): add rust-tester"
```

---

### Task 4: Замер с ролью и отчёты

**Files:**
- Create: `claude-code/reports/2026-12-04-roles-tester.md`
- Modify: `rust/docs/superpowers/specs/2026-12-03-agent-roles-design.md`
  (шаг 4)
- Modify (локально): `rust/evals/roles/local/tester/report.md`

**Interfaces:**
- Consumes: каталог задачи и ключ из задачи 2, роль из задачи 3.

- [ ] **Step 1: Три прогона с ролью**

Run: `bash claude-code/eval-roles.sh rust/evals/roles/cargo-playbook-tests --runs 3 --label tester`
Expected: в init-событии есть `rust-playbook:rust-tester`.

- [ ] **Step 2: Разбери прогоны**

Тот же разбор, что в задаче 2, шаг 4, рядом с прогонами без роли, и
строка Review Focus 1: вызвала ли главная сессия `rust-tester`.
Дополнительно: была ли проверка «сломай и верни» (в trace правка файла
продукта и обратная правка) и попали ли вопросы роли в итоговое
сообщение.

- [ ] **Step 3: Открытый отчёт**

`claude-code/reports/2026-12-04-roles-tester.md`:

- условия: модель из init, инструменты, пакет плагина, проверка
  `71610cc` hook-ом до прогонов;
- по прогону обеих веток: кто писал тесты, число тестов по группам,
  найдено из четырёх (тестом, вопросом), закреплено, остальные
  проверенные ошибки и вопросы числом, файлы продукта после прогона,
  стоимость;
- строки Review Focus;
- пустой раздел «Оценка автора».

Без входов из ключа и без описаний ошибок.

- [ ] **Step 4: Итог в спеке**

К шагу 4 «Порядка работы» строка итога с путём отчёта, как у шага 3.

- [ ] **Step 5: Commit**

Перед коммитом `git diff --cached` не содержит входов из ключа.

```bash
git add claude-code/reports/2026-12-04-roles-tester.md rust/docs/superpowers/specs/2026-12-03-agent-roles-design.md
git commit -m "test(eval): measure rust-tester"
```
