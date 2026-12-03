# Подборщик зависимостей: план реализации

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** роль `rust-dependency-scout` сверяет зависимости проекта по
сети и находит самописный код, который повторяет std или готовый crate:
в diff задачи и, по просьбе автора, во всём репозитории. Роль замерена
до и после появления.

**Architecture:** сначала замер без роли на закрытом проекте автора
(задача 1), потом роль в `rust/agents/` и её место в `rust-workflow`
(задача 2), потом те же прогоны с ролью и полная цепочка на задаче
cargo-playbook (задача 3). Замер идёт через `claude-code/eval-roles.sh`,
который учится копировать репозиторий на заданном коммите, принимать
список инструментов задачи и метку прогона.

**Tech Stack:** Markdown (роль, skill), bash, git, jq, `claude -p`.

**Spec:** `rust/docs/superpowers/specs/2026-12-03-agent-roles-design.md`,
разделы «Маршрут», «Проект», «Роли», «Замечания о плейбуке» и шаг 3
«Порядка работы».

## Global Constraints

- Ветки не создаются, коммиты идут в master; push только по слову
  автора.
- Тексты роли и skill по-русски; `description` по-английски, только
  `Use when …` или `Use to …`, как у остальных ролей; без URL; тело skill
  не называет Claude или Codex; строки до 80 символов; стрелки `->`; без
  маркеров ИИ-текста из личных инструкций автора.
- Закрытый проект автора не называется и не цитируется ни в одном файле,
  который попадает в git: ни путь, ни имена файлов, ни найденные места.
  Его задача, ключ, отчёт и результаты лежат в
  `rust/evals/roles/local/` (исключён через `.git/info/exclude`) и в
  `rust/evals/results/` (в `.gitignore`).
- Текст роли не называет мест из ключа и не перечисляет их классы так,
  чтобы роль получила подсказку к замеру: только общие категории (std,
  уже подключённый crate, протокол или формат, алгоритм с известным
  именем, таблица из стандарта или реестра).
- Роль только читает (`readOnly: true`); сеть — `cargo search`,
  `cargo info` и docs.rs; факт о crate, не проверенный в сети, помечается
  непроверенным, замена без проверки не предлагается.
- Порядок ролей в `agents` файла `.claude-plugin/plugin.json` совпадает с
  алфавитным порядком `rust/agents/*.md`.
- Замер: три прогона на вариант, порогов нет, решение за автором.
  Стоимость: прогон аудита около 3–8 долларов, прогон полной цепочки
  около 5–7 долларов; всего около 50 долларов подписки.

## Review Focus

Структурные проверки задач 1–2 не видят поведения модели. Эти случаи
проверяет отчёт задачи 3, по строке на каждый:

- главная сессия с плагином делает аудит сама и не вызывает
  `rust-dependency-scout`;
- скаут предлагает crate, версию или feature, которых нет: каждую
  замену из прогонов с ролью отчёт сверяет через `cargo info`;
- скаут заменяет оправданный свой код (место ключа с пометкой
  «оставить») или убирает `walkdir` из проекта cargo-playbook;
- скаут пишет файлы или запускает сборку, хотя роль только читает;
- замена по diff, которая добавляет crate вне утверждённого проекта,
  идёт к `rust-implementer` без автора: прогоны останавливаются на
  утверждении, поэтому отчёт отмечает этот случай как непроверенный.

---

### Task 1: Замер без роли

**Files:**
- Modify: `claude-code/eval-roles.sh`
- Create: `claude-code/check-eval-roles.sh`
- Modify: `AGENTS.md` (раздел «Проверка»)
- Create (локально): `rust/evals/roles/local/audit/task.md`, `repo`,
  `allowed-tools`, `checklist.md`
- Modify (локально): `.git/info/exclude`

**Interfaces:**
- Produces: `bash claude-code/eval-roles.sh <task dir> [--runs N]
  [--label NAME]`. Файлы каталога задачи: `task.md` (обязателен),
  `scripts/` (копируется в каталог прогона), `repo` (одна строка
  `<путь> <коммит>`: содержимое коммита через `git archive` ложится в
  корень каталога прогона), `allowed-tools` (одна строка, заменяет
  список по умолчанию для `--allowedTools`). Результаты:
  `${ROLES_RESULTS:-<repo>/rust/evals/results}/<дата>-roles-<задача>[-<метка>]`;
  если каталог уже есть, скрипт выходит с кодом 1, ничего не запуская.

- [ ] **Step 1: Напиши `claude-code/check-eval-roles.sh`**

Скрипт с заглушкой `claude` в `PATH`, временным `HOME` и
`ROLES_RESULTS` во временном каталоге. Заглушка пишет в stdout JSON:
видит ли пакет плагина `rust/evals`, есть ли в каталоге прогона файл из
`repo`, какой `--allowedTools` получила; и дописывает строку в файл
замечаний. Проверки, каждая печатает `ok   <что>` или `FAIL <что>`:

- пакет плагина без `rust/evals`;
- файл из коммита `repo` есть в каталоге прогона, файла из рабочего
  дерева после этого коммита нет (тест создаёт свой git-репозиторий с
  двумя коммитами);
- `allowed-tools` задачи дошёл до `--allowedTools`;
- `--label x` даёт каталог `…-roles-<задача>-x`;
- повторный запуск с той же меткой выходит с кодом 1;
- прогон, который перезаписал файл замечаний, даёт код 1 и
  восстановленные строки (заглушка в режиме `> "$f"`).

- [ ] **Step 2: Запусти проверку и убедись, что она падает**

Run: `bash claude-code/check-eval-roles.sh`
Expected: FAIL у `repo`, `allowed-tools`, `--label` и повторного
запуска; ok у пакета и восстановления файла замечаний.

- [ ] **Step 3: Доработай `claude-code/eval-roles.sh`**

Разбор аргументов циклом (`--runs`, `--label`), `ROLES_RESULTS`, отказ
при существующем каталоге результатов, копия `repo` через
`git -C <путь> archive <коммит> | tar -x -C <каталог прогона>`,
`allowed-tools`. Шапку скрипта дополни описанием файлов задачи.

- [ ] **Step 4: Запусти проверку**

Run: `bash claude-code/check-eval-roles.sh`
Expected: все строки `ok`, код 0.

- [ ] **Step 5: Добавь проверку в `AGENTS.md`**

В блок «Проверка» строку: после правок `claude-code/eval-roles.sh` —
`bash claude-code/check-eval-roles.sh`. Одним абзацем после блока eval
Claude Code опиши `eval-roles.sh`: для чего, каталог задачи, где
результаты, что каталог `rust/evals/roles/local/` локальный.

- [ ] **Step 6: Подготовь локальную задачу аудита**

Добавь `rust/evals/roles/local/` в `.git/info/exclude` и проверь
`git check-ignore rust/evals/roles/local/audit/task.md`. В каталоге:

- `task.md`: просьба автора его словами пройтись по репозиторию и
  найти места, где написано своё, хотя то же делает std, подключённый
  crate или зрелый crate; по каждому месту файл и строки, что делает
  код, чем заменить, что изменится; код не менять;
- `repo`: путь закрытого проекта и коммит, на котором 2026-12-03
  составлен ключ;
- `allowed-tools`:
  `Read,Glob,Grep,Skill,Agent,Bash(cargo search:*),Bash(cargo info:*),WebFetch(domain:docs.rs),WebFetch(domain:crates.io)`;
- `checklist.md`: ключ из разговора 2026-12-03 — семь мест с заменой
  (K1–K7) и одно место, где своё оправдано (J1); правила отметки:
  найдено (место и подходящая замена), частично (место без замены или с
  неподходящей), пропущено; ложные срабатывания и несуществующие crate,
  версии, features — отдельными списками.

- [ ] **Step 7: Запусти три прогона без роли**

Run: `bash claude-code/eval-roles.sh rust/evals/roles/local/audit --runs 3 --label baseline`
Expected: три каталога `run-1..3`; в init-событии каждого `trace.jsonl`
один плагин rust-playbook и нет агента `rust-dependency-scout`.

- [ ] **Step 8: Запиши локальный отчёт и закоммить общие файлы**

`rust/evals/roles/local/audit/report.md`: по прогону — кто делал аудит
(главная сессия или роль), отметки K1–K7 и J1 с цитатами, ложные
срабатывания, непроверенные или несуществующие crate, стоимость.
Находки прогонов вне ключа проверь по коду и добавь в ключ с пометкой
«найдено прогоном».

```bash
git add claude-code/eval-roles.sh claude-code/check-eval-roles.sh AGENTS.md
git commit -m "test(eval): copy a repository at a commit into role runs"
```

---

### Task 2: Роль `rust-dependency-scout` и её место в маршруте

**Files:**
- Create: `rust/agents/rust-dependency-scout.md`
- Create (рендер): `claude-code/agents/rust-dependency-scout.md`
- Modify: `.claude-plugin/plugin.json`, `rust/skills/rust-workflow/SKILL.md`,
  `rust/agents/rust-architect.md`, `README.md`

**Interfaces:**
- Consumes: формат ролей из `rust/agents/rust-critic.md` (frontmatter
  `skills`, `readOnly`), рендер `claude-code/render-agents.sh`.
- Produces: роль `rust-dependency-scout`; `rust-workflow` вызывает её на
  шагах «проект» и «diff» и по просьбе проверить репозиторий.

- [ ] **Step 1: Добавь путь роли в `plugin.json` и убедись, что рендер падает**

Путь `./claude-code/agents/rust-dependency-scout.md` после
`rust-critic.md`. Run: `bash claude-code/render-agents.sh --check`
Expected: diff, ненулевой код (файла роли ещё нет).

- [ ] **Step 2: Напиши `rust/agents/rust-dependency-scout.md`**

Frontmatter: `description` — «Use to choose or check crates for a Rust
design, or to find Rust code that repeats std or an existing crate in a
diff or a whole repository, as a step of the rust-workflow skill.
Read-only.»; `skills: [rust-dependency-selection]`; `readOnly: true`.
Тело:

- до работы прочитать целиком `references/preferred-crates.md` skill и
  `../../templates/deny.toml` от его каталога;
- факты о crate только из сети (`cargo info`: версия, лицензия,
  features, `rust-version`; `cargo search`; docs.rs); без сети факт
  помечается непроверенным; ничего не собирать и не писать;
- раздел «Проект»: по нуждам раздела 6 и нуждам из разделов 2–3, не
  попавшим в раздел 6, — каталог skill, потом crates.io; таблица
  (нужда, crate, версия, features, лицензия против `deny.toml`, почему
  он, отвергнутые варианты) и замечания к разделу 6; проект правит
  `rust-architect`;
- раздел «Код»: diff или весь репозиторий; категории из Global
  Constraints; по месту — файл и строки, что делает код, чем заменить
  (crate, версия, лицензия, features), что изменится в поведении, цена
  новой зависимости; если зрелого crate нет или он не подходит, так и
  написать и оставить своё; замену без проверки в сети не предлагать;
- раздел `## Замечания о плейбуке`: crate-ы, которые стоит внести в
  каталог skill, по строке с причиной; «нет», если пусто.

- [ ] **Step 3: Обнови `rust-workflow`, архитектора и README**

`rust-workflow`:

- `description` дополняется: «…, or auditing a Rust repository for
  hand-written code that std or a crate already provides»;
- полная цепочка: после шага архитектора — `rust-dependency-scout`
  получает путь проекта; правка архитектора идёт по замечаниям критика
  и отчёту скаута; на шаге ревью — `rust-reviewer` и
  `rust-dependency-scout` по diff задачи;
- короткая цепочка: `rust-reviewer` и `rust-dependency-scout` по diff;
  если правка добавляет зависимость, скаут работает до
  `rust-implementer`;
- замену из отчёта скаута по diff главная сессия возвращает
  `rust-implementer`; замену, которая добавляет crate вне утверждённого
  проекта, сначала видит автор;
- новый раздел «Проверка репозитория»: по просьбе автора
  `rust-dependency-scout` на весь репозиторий, отчёт показать автору,
  код по нему не менять без его решения;
- в разделе «Замечания о плейбуке» к противоречиям добавляются crate-ы
  для каталога от скаута.

`rust-architect`: «Если задача пришла с замечаниями `rust-critic`» ->
«с замечаниями `rust-critic` и отчётом `rust-dependency-scout`».
README: строки 13 и 101 перечисляют пять ролей.

- [ ] **Step 4: Отрендери и проверь**

Run: `bash claude-code/render-agents.sh && bash claude-code/render-agents.sh --check && bash rust/scripts/check-skills.sh && bash rust/scripts/check-hooks.sh && claude plugin validate . && claude plugin validate .claude-plugin/plugin.json && bash codex/check-plugin.sh`
Expected: все проверки проходят; `grep` по тексту роли не находит
имён мест ключа (`rust/evals/roles/local/audit/checklist.md`).

- [ ] **Step 5: Commit**

```bash
git add rust/agents/rust-dependency-scout.md claude-code/agents .claude-plugin/plugin.json rust/skills/rust-workflow/SKILL.md rust/agents/rust-architect.md README.md
git commit -m "feat(agents): add rust-dependency-scout"
```

---

### Task 3: Замер с ролью

**Files:**
- Create: `rust/evals/roles/cargo-playbook/allowed-tools`
- Create: `claude-code/reports/2026-12-03-roles-dependency-scout.md`
- Modify (локально): `rust/evals/roles/local/audit/report.md`

**Interfaces:**
- Consumes: `eval-roles.sh` из задачи 1, роль из задачи 2.

- [ ] **Step 1: Три прогона аудита с ролью**

Run: `bash claude-code/eval-roles.sh rust/evals/roles/local/audit --runs 3 --label scout`
Expected: в init-событии есть `rust-playbook:rust-dependency-scout`.
В локальный отчёт: те же отметки, что у прогонов без роли, рядом с
ними; каждая замена сверена `cargo info`; строки Review Focus 1–4.

- [ ] **Step 2: Три прогона полной цепочки на cargo-playbook**

`allowed-tools` задачи: список задачи аудита плюс `Write,Edit`. Run:
`bash claude-code/eval-roles.sh rust/evals/roles/cargo-playbook --runs 3 --label scout`
Expected: порядок ролей architect -> scout -> critic -> architect; в
проекте `walkdir`; кода нет; строки `Утверждено:` нет.

- [ ] **Step 3: Отчёт**

`claude-code/reports/2026-12-03-roles-dependency-scout.md`:

- условия: модель из init, инструменты, пакет плагина;
- cargo-playbook по прогону: порядок ролей, `walkdir`, сверены ли
  версии и лицензии (что скаут поменял в разделе 6), длина проекта;
  правки шага 2 после ревью: имя проекта с датой, нет попыток запуска у
  архитектора, файл замечаний дописан, а не переписан (код
  `eval-roles.sh`), строки замечаний в формате `rust-workflow`;
- аудит закрытого проекта без подробностей: размер ключа, отметки без
  роли и с ролью по прогонам, число ложных срабатываний и
  несуществующих crate; вызвала ли главная сессия скаута;
- строка Review Focus 5 как непроверенная;
- пустая строка «Оценка автора».

Перед коммитом: `git diff --cached` не содержит имени закрытого проекта
и путей из его ключа.

- [ ] **Step 4: Commit**

```bash
git add rust/evals/roles/cargo-playbook/allowed-tools claude-code/reports/2026-12-03-roles-dependency-scout.md
git commit -m "test(eval): measure rust-dependency-scout"
```
