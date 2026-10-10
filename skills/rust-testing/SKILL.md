---
name: rust-testing
description: Use when writing, changing, or reviewing Rust unit tests, test doubles, integration tests, or production code structured for testability.
---

# Rust testing

Тестируй наблюдаемое поведение и бизнес-правила, а не внутреннюю структуру кода
и не процент покрытия.

## Что читать

- Для выбора юнит-тестов, AAA, имён, assertions, fixtures и параметризации
  прочитай [references/unit-tests.md](references/unit-tests.md).
- Перед добавлением mock/stub, тестового trait-а или адаптера прочитай
  [references/test-doubles.md](references/test-doubles.md).
- Для БД, HTTP, контроллеров и end-to-end сценариев прочитай
  [references/integration-tests.md](references/integration-tests.md).
- Перед выбором тестовой библиотеки прочитай
  [references/tooling.md](references/tooling.md): там зафиксированы роли
  параметризации, property/fuzz/snapshot/CLI/HTTP/infrastructure tests и
  test runners.

Сначала выдели единицу поведения и наблюдаемый результат. Если важная логика
требует множества моков, перенеси решение в чистый core, а не маскируй
архитектурную проблему тестовыми дублями.
