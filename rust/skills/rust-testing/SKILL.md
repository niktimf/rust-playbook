---
name: rust-testing
description: Use when writing, changing, or reviewing Rust unit tests, test doubles, integration tests, or production code structured for testability.
---

# Rust testing

Тестируй наблюдаемое поведение и бизнес-правила, а не внутреннюю структуру кода
и не процент покрытия.

Правила записаны карточками в `references/`: у каждой есть условие, действие
и исключение. Этот файл говорит, какой reference открыть. До первого теста
прочитай каждый файл из списка ниже, условие которого совпало с задачей.

## Что читать

- Перед написанием или изменением юнит-теста (выбор теста, AAA, имена,
  assertions, fixtures, параметризация) прочитай
  [references/unit-tests.md](references/unit-tests.md).
- Перед добавлением mock/stub, тестового trait-а или адаптера прочитай
  [references/test-doubles.md](references/test-doubles.md).
- Для integration tests в `tests/`, БД, HTTP, контроллеров и end-to-end
  сценариев прочитай
  [references/integration-tests.md](references/integration-tests.md).
- Перед выбором тестовой библиотеки прочитай
  [references/tooling.md](references/tooling.md): там зафиксированы роли
  параметризации, property/fuzz/snapshot/CLI/HTTP/infrastructure tests и
  test groups nextest.

Сначала выдели единицу поведения и наблюдаемый результат. Если важная логика
требует множества моков, перенеси решение в чистый core, а не маскируй
архитектурную проблему тестовыми дублями.
