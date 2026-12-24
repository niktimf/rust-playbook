---
name: rust-project-tooling
description: Use when starting a new Rust project, crate, or workspace (cargo new, cargo init), or configuring lint, formatting, dependency-policy, and CI checks.
---

# Rust project tooling

Машинно проверяемые соглашения закрепляй конфигурацией и CI, а не дублируй
прозой в проектных инструкциях.

## Базовая настройка

1. Перенеси секции из
   [cargo-workspace.toml](../../templates/cargo-workspace.toml) в корневой
   `Cargo.toml`. Корневой пакет объявляет `[workspace]`: `members = [".",
   "<крейт логики>"]`, если есть крейт логики, и `members = ["."]`, если
   пакет один. Когда нужен крейт логики и как его назвать, описывает
   карточка «Границы крейтов» в rust-application-architecture. Каждый
   крейт пишет `publish.workspace = true` и `[lints] workspace = true`.
2. Скопируй в корень workspace [clippy.toml](../../templates/clippy.toml),
   [rustfmt.toml](../../templates/rustfmt.toml),
   [rust-toolchain.toml](../../templates/rust-toolchain.toml) и
   [deny.toml](../../templates/deny.toml), а
   [cargo-config.toml](../../templates/cargo-config.toml) положи в
   `.cargo/config.toml`: с ним Cargo не берёт выпуски моложе 7 дней.
   Как обновлять зависимости, описывает карточка «Обновление
   зависимостей» в rust-dependency-selection.
3. Положи [core-clippy.toml](../../templates/core-clippy.toml) под именем
   `clippy.toml` в каталог крейта логики, рядом с его `Cargo.toml`. Clippy не
   сливает его с корневым файлом, поэтому в нём повторены все корневые
   настройки и добавлены запреты эффектов: время, окружение, случайность,
   файлы, сеть, процессы, задачи. Тот же файл получает крейт контракта на
   уровне `io` (карточка «Уровни крейтов» rust-application-architecture),
   если сам не делает ввода-вывода.
4. Перенеси команды из [ci/check.sh](../../templates/ci/check.sh) в локальную
   проверку и CI. Им нужны `cargo-deny`, `cargo-machete`, `cargo-playbook`,
   `cargo-modules` и `jq` (команды установки — в шапке `ci/check.sh`).
   `cargo playbook` проверяет файлы в `src/`:
   - файл не длиннее 250 строк кода без тестов и комментариев и отдаёт за
     свои пределы не больше 5 элементов (`pub`, `pub(crate)`,
     `pub(super)`, без методов);
   - тип объявлен выше первого типа, `impl` или функции, которые его
     используют; `const`, `static`, `macro_rules!` и `mod` clippy ставит
     выше типов, и они не в счёт. Свободная функция стоит выше другой
     свободной функции, которая её вызывает, а `impl` стоит сразу за
     своим типом.

   Ошибка и результат метода стоят выше своего типа (правило ядра). Если
   ошибка называет этот тип только в своём `impl` (`impl From<&Library>
   for InsertError`), `cargo playbook` 0.2.0 отмечает `item-order` при
   любом порядке. Тогда оставь ошибку выше и поставь в файле пометку
   `item-order`.

   Лимиты задаются в `[workspace.metadata.playbook]` корневого
   `Cargo.toml` (`max-code-lines`, `max-visible-items`); hook плагина
   запускает ту же команду. Файл, которому нужно нарушить правило, пишет
   причину строкой `// cargo-playbook(<правило>): <причина>`, например
   `// cargo-playbook(file-api): …`; правила и пометки перечисляет
   `cargo playbook --rules`.

   Циклы между модулями проверяет блок `ci/check.sh` после `cargo
   playbook`: `cargo modules dependencies` строит граф `use` между
   модулями каждого lib- и bin-таргета, `tsort` ищет в нём циклы, и при
   цикле блок печатает модули, которые его образуют. Hook плагина
   запускает ту же проверку, если установлен `cargo-modules`.

   Если крейты лежат в `crates/<уровень>/<имя>`, следующий блок сверяет
   по `cargo metadata` уровни обычных зависимостей внутри workspace
   (карточка «Уровни крейтов» rust-application-architecture): `core`
   берёт `core`, `io` ещё `core`, `app` ещё `io`, `bin` ещё `app`, `dev`
   берёт `core`, `io`, `app`, `bin` и `dev`, а на `dev` ссылаются только
   dev-зависимости. Крейт вне известного уровня тоже ошибка. Workspace
   без уровней блок пропускает. Hook плагина запускает ту же проверку.

   Ещё один блок падает, если у крейта в `crates/core/<имя>` нет своего
   `clippy.toml` или `deny.toml` (шаги 3 и 5), и называет шаблон, который
   надо скопировать. Без этих файлов clippy пропустит в крейте логики
   вызов часов, а cargo-deny сетевую зависимость. Hook плагина запускает
   ту же проверку.
5. Положи [core-deny.toml](../../templates/core-deny.toml) под именем
   `deny.toml` в каталог крейта логики. `ci/check.sh` находит `deny.toml`
   рядом с `Cargo.toml` каждого крейта workspace и запускает с ним
   `cargo deny check bans`: cargo-deny проверит граф зависимостей от
   этого крейта, включая транзитивные, и запретит сеть, async runtime, БД
   и процессы. Отдельный тест для этого не нужен. Тот же файл получает
   крейт контракта, если сам не делает ввода-вывода и не использует типы
   tokio: шаблон запрещает tokio целиком.

## Cargo-nextest — запуск тестов

**Когда:** в workspace несколько тестовых бинарников и есть integration tests
с БД, контейнерами или сетью, либо отдельному тесту нужен таймаут или test
group.

**Делай:** запускай тесты командой `cargo nextest run` локально и в CI, а
настройку храни в `.config/nextest.toml` в корне workspace; начни её с
шаблона [nextest.toml](../../templates/nextest.toml).

Шаблон ставит `flaky-result = "fail"` в `[profile.default]` (nextest
0.9.131 и новее): тест, который прошёл только при повторе (`retries`),
роняет прогон и помечен как нестабильный; без этой строки он
засчитывается как прошедший. Не убирай её, когда добавляешь повторы.

**Не делай, когда:** integration tests с внешними ресурсами нет и тесты
собираются в один-два бинарника. Тогда оставь `cargo test` из
[ci/check.sh](../../templates/ci/check.sh).

**Почему:** `cargo test` запускает тестовые бинарники по очереди: следующий
бинарник стартует только после самого медленного теста предыдущего. Nextest
запускает тесты всех бинарников параллельно, каждый в своём процессе, и может
завершить зависший тест по таймауту.

## Проверки перед завершением работы

Hook плагина запускает `cargo fmt --all --check`, clippy с `-D warnings`,
тесты и `cargo playbook`, если он установлен, когда агент заканчивает
работу с изменёнными `.rs` или Cargo-файлами. Если в workspace есть
`.config/nextest.toml` и nextest установлен, тесты запускает
`cargo nextest run`, а примеры из документации `cargo test --doc`.
Проверки выполняют build-скрипты, процедурные макросы и тесты проекта, поэтому
hook работает только в workspace с таблицей
`[workspace.metadata.rust-playbook]` и ключом `hooks = true`. В шаблоне она
уже есть; не удаляй её.

## Исключения из lint-ов

- Исключение ставится на минимальный элемент через
  `#[expect(<lint>, reason = "...")]`. Без `reason` его отклонит
  `allow_attributes_without_reason`.
- Когда `unwrap`, `expect` и `panic!` допустимы в production-коде,
  описывает карточка «Паника при нарушенном инварианте» в
  [errors.md](../rust-application-architecture/references/errors.md#паника-при-нарушенном-инварианте).
  `reason` у такого исключения объясняет, почему ветка невозможна.
- Вспомогательные функции в integration tests (`tests/`) clippy считает
  обычным кодом. Такой файл начинается с
  `#![allow(clippy::unwrap_used, clippy::expect_used, reason = "...")]`.
  `#[expect(dead_code)]` на хелпере, который вызывают только тесты, ломает
  тестовую сборку: там ожидание не выполняется.
- Структура на границе с независимыми флагами, например аргументы CLI,
  получает `#[expect(clippy::struct_excessive_bools, reason = "...")]`.
  Доменное состояние из нескольких `bool` переписывается на enum.
- Модуль, который разбирает недоверенный вход, включает у себя
  `#![warn(clippy::indexing_slicing, clippy::string_slice)]`: там паника на
  индексе означает отказ в обслуживании.

## Unsafe

Крейт для `unsafe`, его таблицу lint-ов и Miri в CI описывает раздел «Крейт
для `unsafe`» skill [rust-unsafe](../rust-unsafe/SKILL.md).

## Зависимости и сборка

- `deny.toml` разрешает лицензии списком, а `OpenSSL`, `MPL-2.0` и `NCSA`
  только конкретным крейтам. Новая лицензия вне списка или новый крейт под
  этими тремя лицензиями требуют отдельного решения.
- TLS идёт через rustls: `openssl-sys` и `native-tls` запрещены. Запрет
  снимается только в `deny.toml` проекта, которому нужен OpenSSL.
- Advisory игнорируется в `[advisories] ignore` только с `reason`.
- Release-бинарник бэкенда собирай командой
  `cargo auditable build --release --locked`: список зависимостей попадает в
  бинарник, и развёрнутый сервис можно проверить на уязвимости.

## Toolchain и обновления

`rust-toolchain.toml` выбирает канал `stable`: проект собирается текущим
стабильным Rust, и API сверяется с документацией этой версии. Когда новый
компилятор (`rustup update`, обновлённый runner CI) приносит предупреждения
clippy или устаревшие API, исправь их отдельным изменением и не клади в него
ничего другого. Edition и MSRV (`rust-version`) выбирает проект.

`clippy::cognitive_complexity` использует стандартный порог Clippy. Не задавай
`cognitive-complexity-threshold`, пока реальный код не показал необходимость
другого значения. Размер функции ограничивают пороги из шаблона `clippy.toml`:
50 строк (`too_many_lines`), 4 аргумента (`too_many_arguments`) и 4 уровня
вложенности (`excessive_nesting`); сложность типа — 125 баллов
(`type_complexity`), обычно это безымянный кортеж, которому нужен тип с
именованными полями. При превышении сначала разделяй решения и эффекты,
собирай параметры одного назначения в структуру и упрощай ветвления; не
нарезай функцию на бессмысленные helpers ради метрики. Пороги размера
значений (ошибка, future, вариант enum) в шаблоне стандартные; как понижать
их под замер, описывает rust-performance.

Для feature-heavy библиотеки проверь значимые сочетания features.
