---
name: rust-application-architecture
description: Use when starting a new Rust application, command-line tool, or service, or creating or changing crate boundaries, application orchestration, external I/O, async work, error flow, or observability.
---

# Rust application architecture

Держи бизнес-решения в functional core, а получение данных и применение
эффектов — в imperative shell. Граница должна быть видна в зависимостях,
типах входа и тестах, а не только в названиях модулей.

Правила записаны карточками в `references/`: у каждой есть условие, действие
и исключение. Этот файл говорит, какой reference открыть. До первой строки
кода прочитай каждый файл из списка ниже, условие которого совпало с задачей.

## Что читать

- При создании workspace, разделении крейтов, добавлении handler/repository,
  внешнего API, адаптера или trait-а на границе прочитай
  [references/boundaries.md](references/boundaries.md).
- При работе с async, задачами, каналами, locks, timeout, retry и shutdown
  прочитай [references/runtime.md](references/runtime.md).
- При изменении ошибок, паник и пометок `#[expect]` у lint-ов паник
  прочитай [references/errors.md](references/errors.md).
- При добавлении или изменении логов и tracing прочитай
  [references/observability.md](references/observability.md).

Сначала установи, является ли код доменным решением, координацией или внешним
эффектом. Логику выноси в крейт `domain` по карточке «Границы крейтов»;
других крейтов, trait-ов и adapter-ов без реальной границы не создавай.
