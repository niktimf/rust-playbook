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

- При создании workspace, разделении крейтов, добавлении handler/repository или
  внешнего API прочитай [references/boundaries.md](references/boundaries.md).
- При работе с async, задачами, каналами, locks, timeout, retry, shutdown и
  при клиенте внешнего API с пагинацией прочитай [references/runtime.md](references/runtime.md).
- При изменении ошибок, логов, документации, `unsafe` или
  performance-sensitive кода прочитай
  [references/production-code.md](references/production-code.md).

Сначала установи, является ли код доменным решением, координацией или внешним
эффектом. Не создавай отдельный крейт, trait или adapter без реальной границы.
