---
name: rust-application-architecture
description: Use when starting a new Rust application, command-line tool, or service, or creating or changing crate boundaries, application orchestration, external I/O, async work, error flow, or observability.
---

# Rust application architecture

Держи бизнес-решения в functional core, а получение данных и применение
эффектов — в imperative shell. Граница должна быть видна в зависимостях,
типах входа и тестах, а не только в названиях модулей.

Правила записаны карточками в `references/`: у каждой есть условие, действие
и исключение. Этот файл задаёт порядок работы и говорит, какой reference
открыть.

## Как работать

1. До первой строки кода прочитай references из раздела «Что читать»:
   каждый файл, условие которого совпало с задачей.
2. Раздели код задачи на доменные решения, координацию и внешние эффекты.
3. Выбери раскладку по карточке «Границы крейтов»: если в задаче есть
   решение, проверка входа с отказом или вычисление, логика уходит в
   отдельный крейт, а его `clippy.toml` и `deny.toml` кладутся по
   rust-project-tooling. Других крейтов, trait-ов и adapter-ов без реальной
   границы не создавай.
4. Доменные типы, конструкторы и решения пиши по skill rust-domain-modeling:
   загрузи его до первого типа в крейте логики.
5. Crates для shell (разбор аргументов, ошибки, логи, I/O) выбирай по skill
   rust-dependency-selection.
6. Тесты пиши по skill rust-testing: загрузи его до первого теста.

## Что читать

- При создании workspace, разделении крейтов, добавлении handler/repository,
  внешнего API, адаптера или trait-а на границе прочитай
  [references/boundaries.md](references/boundaries.md).
- При работе с async, задачами, потоками, каналами, `select!`, locks,
  timeout, retry и shutdown, а также со структурой в памяти на гигабайты
  прочитай [references/runtime.md](references/runtime.md).
- При изменении ошибок, паник и пометок `#[expect]` у lint-ов паник
  прочитай [references/errors.md](references/errors.md).
- Когда Rust-сервис принимает базу PostgreSQL от сервиса с Prisma, а также
  для очереди задач, webhook или письма после изменения данных и работы по
  расписанию прочитай [references/postgres.md](references/postgres.md).
- При добавлении или изменении логов и tracing прочитай
  [references/observability.md](references/observability.md).
