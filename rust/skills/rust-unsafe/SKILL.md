---
name: rust-unsafe
description: Use when writing or reviewing unsafe code, FFI, raw pointers, functions with a C ABI, a Rust library called from C or C++, its C header, or the crate that holds unsafe code.
---

# Rust unsafe

`unsafe` проекта лежит только в отдельных крейтах: в обёртке над внешней
библиотекой (по крейту на библиотеку, адаптер уровня `io`,
`crates/io/<род>/<вариант>`) или в крейте, который экспортирует C ABI
для чужой программы. В остальных крейтах его нет, и все правила о нём
собраны в этом skill. Если в задаче или diff есть хоть один `unsafe`,
FFI или функция с C ABI, до первой строки кода или до проверки прочитай
этот файл и все references из раздела «Что читать». Список читается
целиком, без выбора по условиям: проверки указателей и коды ошибок из
`safe-boundary.md` нужны и при правке уже готового экспорта.

## Крейт для `unsafe`

`unsafe_code = "forbid"` действует во всём workspace, и локальный `allow` его
не ослабляет. Когда без `unsafe` не обойтись, выдели отдельный крейт (`ffi`,
`*-sys`):

1. Скопируй в его `[lints.rust]`, `[lints.clippy]` и `[lints.cargo]` все
   таблицы workspace:
   Cargo не позволяет переопределить отдельный lint из `workspace.lints`.
2. Поставь `unsafe_code = "deny"` и разреши `unsafe` только в нужном модуле
   через `#[allow(unsafe_code, reason = "...")]`.
3. Добавь в CI `cargo +nightly miri test --package <crate>`. Miri не
   выполняет вызовы в C-библиотеку: тесты с такими вызовами помечай
   `#[cfg_attr(miri, ignore)]`, а владение указателями и переходы
   состояний вынеси в код без вызовов C и проверяй под Miri на двойнике
   C API на Rust. Двойник берёт типы функций из тех же привязок, что и
   настоящий вызов, а его поведение проверяет один набор контрактных
   тестов: под Miri против двойника, без Miri против настоящей
   библиотеки. Порядок вызовов, который на настоящей библиотеке не
   вызвать (отмена в гонке с успехом), двойник берёт из документации C
   API.
4. Если крейт линкует готовую нативную библиотеку, которую cargo не
   собирает из исходников, её кладёт в каталог из переменной окружения
   скрипт со сверкой SHA-256. CI запускает его до `ci/check.sh`, а
   `build.rs` без библиотеки падает с именем этого скрипта. Из
   `--workspace` и `--all-features` крейт не исключай: иначе его не
   проверят ни clippy, ни тесты.

Lint-ы `undocumented_unsafe_blocks` и `multiple_unsafe_ops_per_block` из
шаблона требуют `// SAFETY:` перед каждым блоком и одну unsafe-операцию на
блок.

## Что читать

Правила записаны карточками: у каждой есть условие, действие и исключение.

- [references/safe-boundary.md](references/safe-boundary.md): когда
  `unsafe` допустим вообще, проверки на FFI-границе до разыменования, коды
  ошибок через FFI и проверка `unsafe` на всех значениях входа (Kani).
- [references/c-abi-panics.md](references/c-abi-panics.md): Rust-функции с
  C ABI и телом (экспорт, callback для хоста, освобождение handle).
  Карточки:
  - «Паника не выходит через C ABI»;
  - «Тест полноты обёрток»;
  - «Handle — общая ссылка и `Mutex`»;
  - «Обёртка с сырым указателем — `unsafe fn`»;
  - «Сбой callback-а без кода возврата».
- [references/c-buffers.md](references/c-buffers.md): экспорт получает от C
  входной и выходной буфер (указатель и длина у каждого).
- [references/c-header.md](references/c-header.md): хост на C или C++
  подключает заголовок крейта (функции, `#[repr(C)]`-типы, константы, типы
  callback-ов).
- [references/c-host-callbacks.md](references/c-host-callbacks.md): экспорт
  сохраняет callback хоста с `user_data` и вызывает его позже.
