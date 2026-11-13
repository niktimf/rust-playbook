---
name: rust-unsafe
description: Use when writing or reviewing unsafe code, FFI, raw pointers, functions with a C ABI, a Rust library called from C or C++, or its C header.
---

# Rust unsafe

Когда `unsafe` допустим вообще и что проверять на FFI-границе до
разыменования, описывает
[references/safe-boundary.md](references/safe-boundary.md). Отдельный крейт
для `unsafe`, его таблицу lint-ов и Miri в CI описывает раздел «Unsafe»
skill [rust-project-tooling](../rust-project-tooling/SKILL.md). Остальные
references содержат правила для кода, который уже лежит в таком крейте.

Правила записаны карточками в `references/`: у каждой есть условие, действие
и исключение. Этот файл говорит, какой reference открыть. До того как писать
или проверять код, прочитай каждый файл из списка ниже, условие которого
совпало с задачей.

## Что читать

- Если предлагается `unsafe` или FFI, а кода ещё нет, прочитай
  [references/safe-boundary.md](references/safe-boundary.md).
- Если в крейте есть Rust-функция с C ABI и телом (экспорт, callback для
  хоста, освобождение handle), прочитай
  [references/c-abi-panics.md](references/c-abi-panics.md). Карточки:
  - «Паника не выходит через C ABI»;
  - «Тест полноты обёрток»;
  - «Handle — общая ссылка и `Mutex`»;
  - «Обёртка с сырым указателем — `unsafe fn`»;
  - «Сбой callback-а без кода возврата».
- Если экспорт получает от C входной и выходной буфер (указатель и длина у
  каждого), прочитай [references/c-buffers.md](references/c-buffers.md).
- Если хост на C или C++ подключает заголовок крейта (функции,
  `#[repr(C)]`-типы, константы, типы callback-ов), прочитай
  [references/c-header.md](references/c-header.md).
