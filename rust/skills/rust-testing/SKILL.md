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
  assertions, данные тестов, параметризация, раскладка тестов и
  помощников по файлам) прочитай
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

Адреса, домены и почту в тестах и примерах rustdoc бери из значений,
зарезервированных для документации: `example.com`, зона `.test`
(RFC 2606, RFC 6761), IPv4 из `192.0.2.0/24`, `198.51.100.0/24` и
`203.0.113.0/24` (RFC 5737), IPv6 из `2001:db8::/32` (RFC 3849). Не
копируй их из конфигов стенда, журналов и замеров репозитория: по
настоящему адресу видна инфраструктура, а тест может обратиться к ней
по сети. Тест, который проверяет сам конфиг стенда, читает адрес из
этого файла, а не пишет его литералом.
