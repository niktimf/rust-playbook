# Hook, который не даёт писать Rust без skill: план реализации

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** в Claude Code запись `.rs` в Cargo-проекте отклоняется, пока в
главной сессии или в субагенте не загружен тематический skill
rust-playbook.

**Architecture:** отдельный скрипт `claude-code/skill-gate.sh` на событиях
PreToolUse (Write, Edit, Skill) и UserPromptExpansion. Вызов Skill и
skill, набранный автором через `/`, оставляют отметку в каталоге `stamps`
hook-а, отдельную для сессии и для каждого субагента. Write или Edit файла
`.rs` внутри Cargo-проекта без отметки получает `deny` с причиной; роли
`rust-playbook:*` проходят без отметки, потому что skills им загружаются
при старте. Скрипт не вызывает cargo и не выполняет код проекта.

**Tech Stack:** bash 3.2+ (`/bin/bash` macOS), jq, hooks Claude Code.

**Spec:** `rust/docs/superpowers/specs/2026-12-03-agent-roles-design.md`,
раздел «Hook для `.rs`» и шаг 1 «Порядка работы».

## Global Constraints

- Тематический skill: каталог `rust/skills/<имя>/SKILL.md` плагина с
  именем `rust-*`, кроме `rust-workflow`. Имя приходит как
  `rust-playbook:<имя>` или `<имя>`.
- Блокировка действует в любом Cargo-проекте, независимо от
  `hooks = true`; выключателя нет.
- Главная сессия после загрузки тематического skill писать может.
- Запись `.rs` через shell hook не видит; это известный пропуск.
- В Codex блокировки нет: его PreToolUse не передаёт тип роли, и
  загрузку skill не видно ни в одном событии (документация hooks Codex,
  проверено 2026-12-03). `codex/hooks.json` не меняется.
- Нет jq или каталога данных — hook ничего не блокирует, как и
  `rust-hook.sh`.
- Новый текст: строки до 80 символов, стрелки только `->`; комментарии в
  коде и сообщения коммитов по-английски, Conventional Commits.
- Перед коммитом: `claude plugin validate .` и
  `claude plugin validate .claude-plugin/plugin.json` завершаются с кодом
  0; `bash rust/scripts/check-hooks.sh` печатает `hooks: OK`.

## Review Focus

- Skill загружен автором через `/rust-playbook:rust-testing`, а не
  вызовом Skill: запись должна пройти (тест в задаче 1).
- Новый файл в каталоге, которого ещё нет, и путь с пробелом: Cargo-проект
  находится по существующему предку (тест в задаче 1).
- Вызов Skill с именем, которого нет в плагине (`rust-playbook:rust-foo`),
  или skill другого плагина не открывает запись (тест в задаче 1).
- Отметка главной сессии не открывает запись субагенту
  `general-purpose`: у него карточек в контексте нет (тест в задаче 1).
- Сама команда hook-а из `claude-code/hooks.json` с переменными Claude
  Code отклоняет запись: опечатка в пути или matcher ломает всё молча
  (тест в задаче 2).

---

### Task 1: Скрипт `claude-code/skill-gate.sh` и его тесты

**Files:**
- Create: `claude-code/skill-gate.sh`
- Modify: `rust/scripts/check-hooks.sh` (новый блок перед итогом
  `if [ "$failures" -eq 0 ]`)

**Interfaces:**
- Produces:
  - вход: JSON hook-а на stdin. Поля: `hook_event_name`, `session_id`,
    `agent_id`, `agent_type`, `tool_name`, `tool_input.file_path`,
    `tool_input.skill`, `command_name`;
  - отметка: файл `$stamps/<session>.skill.<agent>`, где `stamps` —
    `${RUST_PLAYBOOK_HOOK_DATA:-${XDG_STATE_HOME:-$HOME/.local/state}/rust-playbook}/stamps`,
    `<session>` и `<agent>` очищены как в `rust-hook.sh`
    (`tr -c 'A-Za-z0-9_.-' '_'`), без `agent_id` — `main`, без
    `session_id` — `none`;
  - отказ: на stdout с кодом 0
    `{"hookSpecificOutput": {"hookEventName": "PreToolUse",
    "permissionDecision": "deny", "permissionDecisionReason": REASON}}`;
  - во всех остальных случаях stdout пуст, код 0.

- [ ] **Step 1: Добавь тесты в `rust/scripts/check-hooks.sh`**

Перед итоговым `if [ "$failures" -eq 0 ]`:

```bash
# The skill gate of Claude Code: a .rs write in a Cargo project waits for
# a topic skill of rust-playbook in the same context.
gate="$repo/claude-code/skill-gate.sh"

# gate_payload SESSION TOOL INPUT_JSON [AGENT_ID] [AGENT_TYPE]
gate_payload() {
    jq -n --arg session "$1" --arg tool "$2" --argjson input "$3" \
        --arg agent "${4:-}" --arg type "${5:-}" '
        {hook_event_name: "PreToolUse", cwd: "/", session_id: $session,
         tool_name: $tool, tool_input: $input}
        + (if $agent == "" then {} else {agent_id: $agent} end)
        + (if $type == "" then {} else {agent_type: $type} end)'
}
write_of() {
    jq -n --arg path "$1" '{file_path: $path, content: "pub fn f() {}"}'
}
skill_of() {
    jq -n --arg skill "$1" '{skill: $skill}'
}
run_gate() {
    out=$(printf '%s' "$1" | bash "$gate" 2> "$work/err")
    rc=$?
    err=$(cat "$work/err")
}
denied() {
    [ "$rc" -eq 0 ] && jq -e '.hookSpecificOutput
        | .hookEventName == "PreToolUse"
            and .permissionDecision == "deny"
            and (.permissionDecisionReason
                 | contains("rust-playbook:rust-implementer"))' \
        <<< "$out" > /dev/null
}
allowed() {
    [ "$rc" -eq 0 ] && [ -z "$out" ]
}

run_gate "$(gate_payload gate-1 Write "$(write_of "$crate/src/lib.rs")")"
check "the gate denies a .rs write in a Cargo project before any skill" denied

run_gate "$(gate_payload gate-1 Edit "$(write_of "$crate/src/lib.rs")")"
check "the gate denies an Edit of a .rs file the same way" denied

run_gate "$(gate_payload gate-1 Write "$(write_of "$crate/README.md")")"
check "the gate lets a file that is not Rust through" allowed

run_gate "$(gate_payload gate-1 Write "$(write_of "$plain/scratch.rs")")"
check "the gate lets a .rs file outside a Cargo project through" allowed

run_gate "$(gate_payload gate-1 Write \
    "$(write_of "$crate/src/new dir/deep/mod.rs")")"
check "a .rs file in a missing directory of a Cargo project is denied" denied

for skill in rust-playbook:rust-workflow rust-playbook:rust-foo \
    superpowers:brainstorming; do
    run_gate "$(gate_payload gate-1 Skill "$(skill_of "$skill")")"
    check "the gate lets the Skill call $skill through" allowed
    run_gate "$(gate_payload gate-1 Write "$(write_of "$crate/src/lib.rs")")"
    check "$skill does not unlock writing Rust" denied
done

run_gate "$(gate_payload gate-1 Skill "$(skill_of rust-playbook:rust-code-style)")"
check "the gate lets the Skill call of a topic skill through" allowed
run_gate "$(gate_payload gate-1 Write "$(write_of "$crate/src/lib.rs")")"
check "a topic skill unlocks writing Rust in the same context" allowed

run_gate "$(gate_payload gate-2 Skill "$(skill_of rust-testing)")"
run_gate "$(gate_payload gate-2 Write "$(write_of "$crate/src/lib.rs")")"
check "a topic skill named without the plugin prefix also counts" allowed

run_gate "$(gate_payload gate-1 Write "$(write_of "$crate/src/lib.rs")" \
    helper general-purpose)"
check "a skill of the main session does not unlock a subagent" denied

run_gate "$(gate_payload gate-1 Write "$(write_of "$crate/src/lib.rs")" \
    impl rust-playbook:rust-implementer)"
check "a rust-playbook role writes Rust without loading a skill" allowed

run_gate "$(gate_payload gate-3 Write "$(write_of "$crate/src/lib.rs")")"
check "a skill of one session does not unlock another" denied

run_gate "$(jq -n '{hook_event_name: "UserPromptExpansion",
    session_id: "gate-3", expansion_type: "slash_command",
    command_name: "rust-playbook:rust-testing", command_source: "plugin",
    prompt: "/rust-playbook:rust-testing"}')"
check "UserPromptExpansion prints nothing" allowed
run_gate "$(gate_payload gate-3 Write "$(write_of "$crate/src/lib.rs")")"
check "a skill typed as a slash command unlocks writing Rust" allowed
```

- [ ] **Step 2: Запусти тесты, убедись, что они падают**

Run: `bash rust/scripts/check-hooks.sh | tail -n 1`
Expected: `hooks: 19 failed`. Скрипта ещё нет, `bash` выходит с кодом
127, поэтому падают все 19 новых проверок, а старые проходят.

- [ ] **Step 3: Напиши `claude-code/skill-gate.sh`**

Шапка-комментарий по-английски: что делает скрипт, на каких событиях,
почему роли `rust-playbook:*` проходят, что запись через shell не видна,
почему его нет в Codex. `set -uo pipefail`; `command -v jq || exit 0`;
`mkdir -p "$stamps" || exit 0`.

Две функции:

- `topic_skill NAME` — код 0, если `NAME` без префикса `rust-playbook:`
  совпадает с `^rust-[a-z0-9-]+$`, не равен `rust-workflow` и
  `$plugin_root/rust/skills/<имя>/SKILL.md` существует. `plugin_root` —
  каталог выше `claude-code/`.
- `in_cargo_project PATH` — код 0, если в каталоге файла или в одном из
  его предков есть `Cargo.toml`. Подъём идёт через `dirname` до `/`;
  каталогов, которых ещё нет, существовать не нужно, проверяется только
  `[ -f "$dir/Cargo.toml" ]`.

Разбор:

- `UserPromptExpansion`: если `topic_skill "$command_name"`, создай
  отметку; выход 0 без вывода.
- `PreToolUse` с `tool_name == "Skill"`: если `topic_skill
  "$tool_input.skill"`, создай отметку; выход 0 без вывода.
- `PreToolUse` с `Write` или `Edit`: пропусти (выход 0 без вывода), если
  путь не кончается на `.rs`, если `agent_type` начинается с
  `rust-playbook:`, если отметка есть или если `in_cargo_project` не
  нашёл `Cargo.toml`. Иначе напечатай отказ через `jq -n --arg reason`.
- Любое другое событие: выход 0.

REASON дословно:

```text
rust-playbook: no topic skill of rust-playbook is loaded in this context, so the cards for this Rust code are missing. Load the skill for the task before writing: rust-domain-modeling for types and states, rust-code-style for function bodies, constants and comments, rust-testing for tests, rust-application-architecture for crate boundaries, I/O, async and errors, rust-unsafe for unsafe and FFI. Or hand the change to the rust-playbook:rust-implementer agent. Then write the file again.
```

- [ ] **Step 4: Запусти тесты, убедись, что они проходят**

Run: `bash rust/scripts/check-hooks.sh`
Expected: все строки `ok`, последняя `hooks: OK`.

- [ ] **Step 5: Commit**

```bash
git add claude-code/skill-gate.sh rust/scripts/check-hooks.sh
git commit -m "feat(hooks): refuse Rust writes until a topic skill is loaded"
```

### Task 2: Подключение в Claude Code и документация

**Files:**
- Modify: `claude-code/hooks.json`
- Modify: `claude-code/package-files`
- Modify: `rust/scripts/check-hooks.sh` (после блока задачи 1)
- Modify: `README.md` (раздел «Hooks»)
- Modify: `AGENTS.md` (раздел «Проверка»)
- Modify: `rust/docs/superpowers/specs/2026-12-03-agent-roles-design.md`
  (раздел «Hook для `.rs`»)

**Interfaces:**
- Consumes: `claude-code/skill-gate.sh` и формат отказа из задачи 1.

- [ ] **Step 1: Добавь тест подключения в `rust/scripts/check-hooks.sh`**

```bash
check_claude_gate() {
    local config="$repo/claude-code/hooks.json" command result
    jq -e '.hooks.PreToolUse[]
        | select(.matcher == "Write|Edit|Skill")' "$config" > /dev/null \
        || return 1
    jq -e '.hooks.UserPromptExpansion | length > 0' "$config" > /dev/null \
        || return 1
    command=$(jq -er '.hooks.PreToolUse[]
        | select(.matcher == "Write|Edit|Skill") | .hooks[0].command' \
        "$config") || return 1
    result=$(gate_payload gate-4 Write "$(write_of "$crate/src/lib.rs")" \
        | env -u RUST_PLAYBOOK_HOOK_DATA CLAUDE_PLUGIN_ROOT="$repo" \
            CLAUDE_PLUGIN_DATA="$work/claude-gate" bash -c "$command") \
        || return 1
    out=$result rc=0 denied && [ -d "$work/claude-gate/stamps" ]
}
check "Claude Code sends Write, Edit and Skill through the skill gate" \
    check_claude_gate
check "the skill gate ships in the Claude Code package" \
    grep -qxF claude-code/skill-gate.sh "$repo/claude-code/package-files"
```

- [ ] **Step 2: Запусти тесты, убедись, что новые падают**

Run: `bash rust/scripts/check-hooks.sh 2>&1 | tail -n 6`
Expected: `FAIL Claude Code sends Write, Edit and Skill through the skill
gate`, `FAIL the skill gate ships in the Claude Code package`,
`hooks: 2 failed`.

- [ ] **Step 3: Подключи скрипт**

В `claude-code/hooks.json` добавь событие `PreToolUse` с matcher
`Write|Edit|Skill` и событие `UserPromptExpansion` без matcher. Команда
у обоих:

```text
RUST_PLAYBOOK_HOOK_DATA=\"${CLAUDE_PLUGIN_DATA}\" bash \"${CLAUDE_PLUGIN_ROOT}/claude-code/skill-gate.sh\"
```

`timeout` — 10. В `claude-code/package-files` добавь строку
`claude-code/skill-gate.sh`.

- [ ] **Step 4: Запусти тесты и валидатор**

Run: `bash rust/scripts/check-hooks.sh && claude plugin validate . && claude plugin validate .claude-plugin/plugin.json`
Expected: `hooks: OK`, оба валидатора `Validation passed` с кодом 0. Если
валидатор не знает `UserPromptExpansion`, остановись и сообщи: без этого
события skill, набранный через `/`, запись не откроет.

- [ ] **Step 5: Проверь в живой сессии**

Во временном крейте (`cargo new --lib --vcs none`) запусти:

```bash
claude --plugin-dir /Users/nikita/RustroverProjects/rust-playbook -p \
  --allowedTools Write,Read,Skill \
  "Add a function add(a: u32, b: u32) -> u32 to src/lib.rs."
```

Expected: в выводе или в журнале сессии видны отказ записи с текстом
REASON, затем вызов Skill с `rust-playbook:rust-*` и успешная запись
`src/lib.rs`. Если отказа нет, проверь в журнале `agent_type` и
`tool_input`, а не правь тесты.

- [ ] **Step 6: Обнови документацию**

`README.md`, раздел «Hooks», новый абзац перед «Шаблон
`rust/templates/cargo-workspace.toml`…»:

```markdown
В Claude Code отдельный hook не даёт записать `.rs` в Cargo-проекте, пока
в главной сессии или в субагенте не загружен тематический skill
rust-playbook: любой `rust-*`, кроме `rust-workflow`. Подходит и вызов
Skill, и skill, набранный через `/`. Роли `rust-playbook:*` загружают
skills при старте и пишут сразу. Этот hook не выполняет код проекта и
поэтому действует в любом Cargo-проекте, без `hooks = true`. Запись через
shell он не видит. В Codex такого hook-а нет: его PreToolUse не передаёт
тип роли, и загрузку skill не видно ни в одном событии.
```

`AGENTS.md`, блок «Проверка»: строку
`# после правок rust/hooks/ или rust/rules/` замени на
`# после правок rust/hooks/, rust/rules/ или claude-code/skill-gate.sh`.

Проект `2026-12-03-agent-roles-design.md`, раздел «Hook для `.rs`»:
допиши, что Cargo-проект определяется по `Cargo.toml` в каталоге файла
или выше, без cargo, и что в Codex блокировки нет по причине из Global
Constraints. Пункт про Codex в «Оставлено исполнителю» удали.

- [ ] **Step 7: Финальная проверка и commit**

Run: `bash rust/scripts/check-hooks.sh && bash codex/check-plugin.sh && claude plugin validate . && claude plugin validate .claude-plugin/plugin.json`
Expected: `hooks: OK`, проверка Codex без ошибок, оба валидатора с кодом
0.

```bash
git add claude-code/hooks.json claude-code/package-files \
    rust/scripts/check-hooks.sh README.md AGENTS.md \
    rust/docs/superpowers/specs/2026-12-03-agent-roles-design.md
git commit -m "feat(claude-code): wire the skill gate into the plugin hooks"
```
