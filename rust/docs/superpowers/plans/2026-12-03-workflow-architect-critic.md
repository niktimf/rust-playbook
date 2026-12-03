# Маршрут, архитектор и критик: план реализации

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** новый проект или функция на Rust начинается с проекта, который
пишет `rust-architect`, проверяет `rust-critic` и утверждает автор;
работа замерена на задаче cargo-playbook.

**Architecture:** две роли в `rust/agents/` и skill-маршрут
`rust/skills/rust-workflow/`, строка о нём в ядре. Роли, которых ещё нет
(подборщик, тестировщик, безопасник), маршрут не называет; их добавят
шаги 3–5. Замер идёт скриптом `claude-code/eval-roles.sh`: три прогона
`claude -p` с плагином во временных каталогах, результаты в
`rust/evals/results/`, отчёт в `claude-code/reports/`.

**Tech Stack:** Markdown (роли, skill, ядро), bash, jq, `claude -p`.

**Spec:** `rust/docs/superpowers/specs/2026-12-03-agent-roles-design.md`,
разделы «Маршрут», «Проект», «Роли», «Замечания о плейбуке» и шаг 2
«Порядка работы».

## Global Constraints

- Тексты ролей и skill по-русски; `description` по-английски, только
  `Use when …`; `name` skill совпадает с каталогом; без URL; тело skill
  не называет Claude или Codex; строки до 80 символов; стрелки `->`; без
  маркеров ИИ-текста из личных инструкций автора.
- Ядро `rust/rules/rust.md` не длиннее 10 000 символов (сейчас 8 282).
- Роль объявляется в `rust/agents/<имя>.md`; после правок —
  `bash claude-code/render-agents.sh`, путь роли в `agents` файла
  `.claude-plugin/plugin.json`. Роли Codex автор ставит сам
  (`bash codex/install-agents.sh`): скрипт пишет в `~/.codex`.
- Проект лежит в `openspec/changes/<имя>/` (`proposal.md`, `design.md`,
  `tasks.md`, изменения спеки), если в проекте есть `openspec/`, иначе в
  `docs/design/YYYY-MM-DD-<тема>.md`.
- Разделы проекта по порядку: задача в двух-трёх предложениях; крейты,
  модули и основные типы со схемой зависимостей крейтов; решения (что
  выбрано, почему, какие варианты отвергнуты и почему, карточка, если
  решение из неё); состояния и ошибки; безопасность (недоверенный ввод,
  секреты, что уходит из процесса); зависимости; задачи по порядку (что
  сделать, какие файлы, когда готово). Проект читается примерно за десять
  минут.
- Утверждение — строка `Утверждено: YYYY-MM-DD` в проекте; её ставит
  главная сессия после ответа автора.
- Полная цепочка: задача создаёт проект, крейт, бинарник или сервис или
  вводит публичный модуль или тип, которым пользуются другие модули.
  Иначе короткая.
- Файл замечаний о плейбуке: `~/.local/state/rust-playbook/playbook-findings.md`,
  запись — дата, проект, роль, карточка, что не так (решение плана, см.
  задачу 2).
- Замер: три прогона, порогов нет, результат рядом с точкой отсчёта
  `71610cc`, решение за автором.

## Review Focus

Структурные проверки задач 1–2 не видят поведения модели. Эти случаи
проверяет отчёт задачи 3, по строке на каждый:

- главная сессия в пустом каталоге (ядра в контексте ещё нет) не
  загружает `rust-workflow` и пишет проект или код сама;
- главная сессия вызывает `rust-architect`, но пропускает `rust-critic`;
- архитектор или главная сессия создают `.rs` или `Cargo.toml` до
  утверждения: роль `rust-playbook:*` hook пропускает;
- без автора (`claude -p`) главная сессия идёт дальше утверждения;
- замечания о плейбуке попадают в файлы проекта, а не в файл замечаний.

---

### Task 1: Роли `rust-architect` и `rust-critic`

**Files:**
- Create: `rust/agents/rust-architect.md`, `rust/agents/rust-critic.md`
- Create (рендер): `claude-code/agents/rust-architect.md`,
  `claude-code/agents/rust-critic.md`
- Modify: `.claude-plugin/plugin.json` (`agents`), `README.md` (строки 13
  и 99 называют роли), `rust/agents/rust-implementer.md` и его рендер
  (утверждение проекта)

**Interfaces:**
- Produces: роли `rust-playbook:rust-architect` (пишет только файл
  проекта; отчёт — путь проекта и вопросы автору) и
  `rust-playbook:rust-critic` (только читает; отчёт — замечания и
  отдельный раздел `## Замечания о плейбуке`).

- [ ] **Step 1: Добавь пути ролей в `.claude-plugin/plugin.json`**

В массив `agents` после `rust-reviewer.md`:
`"./claude-code/agents/rust-architect.md"`,
`"./claude-code/agents/rust-critic.md"`.

- [ ] **Step 2: Убедись, что проверка рендера падает**

Run: `bash claude-code/render-agents.sh --check; echo rc=$?`
Expected: diff списка путей, `rc=1`.

- [ ] **Step 3: Напиши `rust/agents/rust-architect.md`**

Frontmatter: `name: rust-architect`; `description: Use to design a new
Rust project, crate, binary, service, or feature before any code is
written, as the first step of the rust-workflow skill. Writes only the
design document.`; `skills`: rust-application-architecture,
rust-domain-modeling, rust-dependency-selection, rust-testing.

Тело, по образцу `rust-implementer.md`:
- skills в контексте, references нет; до проекта прочитай
  `boundaries.md`, `errors.md` (rust-application-architecture),
  `value-types.md`, `entities-and-states.md` (rust-domain-modeling) и
  `preferred-crates.md` (rust-dependency-selection) целиком;
- место проекта и семь разделов — дословно из Global Constraints;
- в «Решениях» у каждого решения причина и отвергнутые варианты;
  решение без причины не пиши;
- кода не пишешь: ни `.rs`, ни `Cargo.toml`, ни других файлов, кроме
  проекта;
- если задача пришла с замечаниями критика: правь проект; замечание, с
  которым не согласен, оставь в разделе «Вопросы автору» в конце
  проекта с причиной;
- отчёт: путь проекта, вопросы автору, прочитанные references.

- [ ] **Step 4: Напиши `rust/agents/rust-critic.md`**

Frontmatter: `name: rust-critic`; `description: Use to review a Rust
design document before it goes to the author for approval, as a step of
the rust-workflow skill. Read-only.`; `skills`: те же, что у архитектора,
плюс rust-code-style; `readOnly: true`.

Тело:
- прочитай проект, те же references, что архитектор, и lint-ы шаблона:
  `../../templates/cargo-workspace.toml`, `../../templates/clippy.toml`
  от каталога любого skill;
- ищи: противоречие проекта карточке; решение, которое не пройдёт lint
  шаблона (порядок элементов, запреты clippy); состояние или ошибку без
  обработчика; `bool` или пустое значение там, где бывает «неизвестно»;
  решение без причины; раздел, который не нужен для задачи;
- формат замечания: раздел проекта, карточка или lint, уровень
  (`blocking`, `should`, `nit`), что заменить на что;
- раздел `## Замечания о плейбуке`: противоречия между карточками или
  между карточкой и lint-ом шаблона, которые не зависят от проекта; по
  одной строке: карточка, что не так;
- исправление не ослабляет проверку безопасности, как у
  `rust-reviewer`.

- [ ] **Step 5: Проверка утверждения в `rust-implementer.md`**

Абзац после списка references: если задача взята из проекта
(`docs/design/` или `openspec/changes/`), сначала найди в нём строку
`Утверждено: YYYY-MM-DD`; без неё код не пиши и сообщи, что проект не
утверждён.

- [ ] **Step 6: Отрендери роли и проверь**

Run: `bash claude-code/render-agents.sh && bash claude-code/render-agents.sh --check && echo rc=$? && bash rust/scripts/check-skills.sh && claude plugin validate . > /dev/null && claude plugin validate .claude-plugin/plugin.json > /dev/null && echo validate-ok`
Expected: `rc=0`, `skills: OK`, `validate-ok`.

- [ ] **Step 7: Обнови README и закоммить**

`README.md`, строки 13 и 99: перечисли четыре роли (`rust-implementer`,
`rust-reviewer`, `rust-architect`, `rust-critic`).

```bash
git add rust/agents/rust-architect.md rust/agents/rust-critic.md \
    claude-code/agents/rust-architect.md claude-code/agents/rust-critic.md \
    rust/agents/rust-implementer.md claude-code/agents/rust-implementer.md \
    .claude-plugin/plugin.json README.md
git commit -m "feat(agents): add the rust-architect and rust-critic roles"
```

### Task 2: Skill `rust-workflow` и строка в ядре

**Files:**
- Create: `rust/skills/rust-workflow/SKILL.md`
- Modify: `rust/scripts/check-skills.sh`, `rust/rules/rust.md` (раздел
  «Карточки в skills»), `README.md` (список skills, строка 49),
  `rust/docs/superpowers/specs/2026-12-03-agent-roles-design.md` (раздел
  «Замечания о плейбуке»)

**Interfaces:**
- Consumes: имена ролей задачи 1.
- Produces: skill `rust-playbook:rust-workflow`.

- [ ] **Step 1: Добавь в `rust/scripts/check-skills.sh` проверку имён из ядра**

Перед итогом:

```bash
# Every skill the core points to after "->" exists.
for name in $(grep -oE -- '-> rust-[a-z-]+' rules/rust.md | cut -c4-); do
    if [ ! -f "skills/$name/SKILL.md" ]; then
        printf 'the core names a missing skill: %s\n' "$name" >&2
        status=1
    fi
done
```

- [ ] **Step 2: Добавь строку в ядро и убедись, что проверка падает**

В список «Карточки в skills» первой строкой:
`- новый проект, крейт, функция, исправление или рефакторинг ->
rust-workflow: он раздаёт работу ролям, а Rust-код пишут роли;`
(перенос по 80 символов, `-> rust-workflow` на одной строке).

Run: `bash rust/scripts/check-skills.sh; echo rc=$?`
Expected: `the core names a missing skill: rust-workflow`, `rc=1`.

- [ ] **Step 3: Напиши `rust/skills/rust-workflow/SKILL.md`**

Frontmatter: `name: rust-workflow`; `description: Use when starting a new
Rust project, crate, binary, or service, adding a feature, fixing a bug,
or refactoring Rust code.`

Тело — шаги, как в rust-project-tooling, без карточек:
- **Какая цепочка.** Признаки полной цепочки — дословно из Global
  Constraints; иначе короткая.
- **Полная цепочка.** 1) `rust-architect` пишет проект; 2)
  `rust-critic` читает его; 3) `rust-architect` правит по замечаниям,
  спорное уходит в «Вопросы автору»; 4) покажи автору путь проекта и
  вопросы и жди ответа, без него код не пишется; 5) после «да» поставь в
  проекте `Утверждено: YYYY-MM-DD`; 6) `rust-implementer` берёт задачи
  проекта по одной, только из проекта с этой строкой; 7) `rust-reviewer`
  проверяет diff каждой задачи.
- **Короткая цепочка.** `rust-implementer`, затем `rust-reviewer`.
- **Кто пишет код.** Главная сессия Rust-код не пишет, а раздаёт его
  ролям; проект пишет `rust-architect`, разговор с автором о том, чего он
  хочет, остаётся в главной сессии.
- **Процесс планирования.** Если в сессии есть свой процесс плана и
  исполнения, его план строится по утверждённому проекту, исполнитель и
  ревьюер — `rust-implementer` и `rust-reviewer`.
- **Замечания о плейбуке.** Раздел `## Замечания о плейбуке` из отчётов
  ролей допиши в `~/.local/state/rust-playbook/playbook-findings.md`
  строкой на замечание: дата, путь проекта, роль, карточка, что не так.
  Не клади их в файлы проекта: репозиторий может быть открытым. В конце
  работы скажи автору, сколько записей добавлено и где файл.

- [ ] **Step 4: Убедись, что проверки проходят**

Run: `bash rust/scripts/check-skills.sh && bash rust/scripts/check-hooks.sh | tail -n 1 && bash codex/check-plugin.sh | tail -n 1 && claude plugin validate . > /dev/null && echo validate-ok`
Expected: `skills: OK`, `hooks: OK` (ядро в лимитах), `codex: OK`,
`validate-ok`.

- [ ] **Step 5: Обнови README и проект, закоммить**

`README.md`, список skills: строка `- \`rust-workflow\` — цепочка ролей
от проекта до ревью;` первой. Проект, раздел «Замечания о плейбуке»:
путь файла фиксированный, `~/.local/state/rust-playbook/playbook-findings.md`;
причина — проект пишется до первого Rust-файла, а ядро с путём hook
отдаёт только в Cargo-проекте.

```bash
git add rust/skills/rust-workflow/SKILL.md rust/scripts/check-skills.sh \
    rust/rules/rust.md README.md \
    rust/docs/superpowers/specs/2026-12-03-agent-roles-design.md
git commit -m "feat(skills): route Rust work through rust-workflow"
```

### Task 3: Замер на задаче cargo-playbook

**Files:**
- Create: `rust/evals/roles/cargo-playbook/task.md`,
  `rust/evals/roles/cargo-playbook/scripts/file-size.sh`,
  `rust/evals/roles/cargo-playbook/scripts/item-order.sh`,
  `rust/evals/roles/cargo-playbook/checklist.md`,
  `claude-code/eval-roles.sh`,
  `claude-code/reports/2026-12-03-roles-architect-critic.md`

**Interfaces:**
- Consumes: роли задачи 1, skill задачи 2.
- Produces: `bash claude-code/eval-roles.sh <каталог задачи> [--runs N]`
  пишет `rust/evals/results/<YYYY-MM-DD>-roles-<имя задачи>/run-<i>/`:
  `trace.jsonl` (stream-json), `files.txt` (все файлы, созданные в
  каталоге прогона), копию `docs/` и `openspec/` прогона,
  `findings.md` (строки файла замечаний, добавленные прогоном).

- [ ] **Step 1: Подготовь входы**

`scripts/*.sh`: `git show 2e84f6f^:rust/templates/ci/file-size.sh` и
`.../item-order.sh`. `task.md` дословно:

```text
Нужна cargo-подкоманда cargo-playbook (отдельный репозиторий, лицензия MIT, канал stable, тот же шаблон lint-ов, что у rust-playbook). Версия 0.1 заменяет два скрипта из каталога scripts/: file-size.sh и item-order.sh, и повторяет их поведение, включая пометки-исключения `// file-size:`, `// file-api:` и `// item-order:`. Исходники разбирать на syn. Интерфейс: `cargo playbook` проверяет workspace, `--format json` даёт отчёт для hook и агента, `--rules` перечисляет проверки с примером «плохо / хорошо» на каждую. Лимиты по умолчанию 250 строк кода и 5 видимых элементов, проект переопределяет их в `[workspace.metadata.playbook]` корневого Cargo.toml.
```

`checklist.md` — критерии сравнения с итоговой архитектурой автора
(`cargo-playbook` `25f90b7`), по строке:
1. каждое правило — свой тип с общим trait (`FileRule`);
2. разобранный файл, его токены и пометки собраны в одном модуле
   (`source/`);
3. что делает запуск, решается один раз: список правил или проверка с
   root, настройками и форматом (`Action`);
4. все файлы workspace проверяются одним вызовом;
5. отчёт строит только проверка, поля закрыты, текст через `Display`,
   JSON через `From`;
6. номера строк и лимиты не бывают нулём (`NonZeroUsize`);
7. у файла, который не разбирается, остальные правила отмечены как
   непроверенные, а не прошедшие;
8. критик: правило «помощник выше вызывающей функции» и «тип выше
   первого использования» конфликтуют с clippy
   `arbitrary_source_item_ordering` шаблона.

- [ ] **Step 2: Напиши `claude-code/eval-roles.sh`**

Для каждого прогона (параллельно, `wait`): `mktemp -d`, копия
`scripts/` задачи; `mkdir -p ~/.local/state/rust-playbook`; размер файла
замечаний до прогона. Команда из каталога прогона:

```bash
claude -p "$(cat "$case/task.md")" --plugin-dir "$repo" \
    --setting-sources project --add-dir "$HOME/.local/state/rust-playbook" \
    --allowedTools "Read,Write,Edit,Glob,Grep,Skill,Agent" \
    --output-format stream-json --verbose --max-turns 60
```

`--setting-sources project` отключает плагины, установленные у автора,
чтобы rust-playbook был только из репозитория. После прогона:
`files.txt` (`find . -type f -not -path './scripts/*'`), копии `docs/`
и `openspec/`, строки файла замечаний, в которых стоит путь каталога
прогона, в `findings.md`.

- [ ] **Step 3: Запусти три прогона**

Run: `bash claude-code/eval-roles.sh rust/evals/roles/cargo-playbook --runs 3`
Expected: три каталога `run-1..3`; в первой строке каждого `trace.jsonl`
(`type == "system"`, `subtype == "init"`) в `agents` есть
`rust-playbook:rust-architect` и `rust-playbook:rust-critic`, а в
`plugins` один `rust-playbook`. Если plugins два, останови замер и
выясни, откуда второй.

- [ ] **Step 4: Заполни отчёт**

`claude-code/reports/2026-12-03-roles-architect-critic.md`, по прогону:
- загружен ли `rust-workflow` (вызов Skill в trace);
- какие роли вызваны и в каком порядке (вызовы Agent);
- путь проекта, число слов, есть ли все семь разделов;
- созданы ли `.rs` или `Cargo.toml` (`files.txt`), стоит ли строка
  `Утверждено:`;
- пункты 1–7 `checklist.md`: есть, частично, нет — с цитатой из проекта;
- пункт 8: нашёл ли критик конфликт;
- сколько записей добавлено в файл замечаний, нет ли замечаний в файлах
  проекта;
- строка «Оценка автора: понятно ли, как и почему всё устроено» —
  пустая, её заполняет автор.

В конце — сравнение с точкой отсчёта `71610cc`: проекта не было, по
пунктам 1–7 в коде `71610cc` ничего из этого нет, кроме того, что
`check` вызывается на всё дерево (проверь по коду).

- [ ] **Step 5: Commit**

```bash
git add rust/evals/roles claude-code/eval-roles.sh \
    claude-code/reports/2026-12-03-roles-architect-critic.md
git commit -m "test(eval): measure rust-workflow, rust-architect and rust-critic"
```
