# Материалы и очередь конспектов

Обновлено: 2026-12-01.

Здесь собираем книги, статьи, доклады, практикумы и другие материалы.
Разбираем по одному в порядке получения; каждый очень короткий конспект
сохраняем отдельным файлом в `notes/materials/` и добавляем ссылку в таблицу.
Перед разбором меняем статус на `in_progress`, после сохранения и проверки
конспекта — на `done`.

Статусы: `todo` — в очереди; `in_progress` — изучение и подготовка конспекта;
`done` — материал разобран, конспект готов; `blocked` — продолжению мешает
конкретная причина, записанная в примечании. Просмотр оглавления или разбор
отдельных разделов не считается готовым конспектом.

Сверку конспекта с карточками плагина (§8, пункт 8 спеки) отмечаем в
примечании, итог сверки записан в спеке.

| № | Материал | Статус | Конспект | Примечание |
| --- | --- | --- | --- | --- |
| 1 | [Happy CPU for Rustaceans](https://github.com/m-javani/happy-cpu-book) | `done` | [happy-cpu-book.md](happy-cpu-book.md) | Прочитан релиз v1.0; конспект готов 2026-11-13. Сверка с карточками завершена 2026-11-22. |
| 2 | [The Cargo Book](https://doc.rust-lang.org/stable/cargo/) | `done` | [cargo-book.md](cargo-book.md) | Прочитана документация stable; конспект готов 2026-11-13. Сверка с карточками завершена 2026-11-22. |
| 3 | [Advanced Rust Testing](https://rust-exercises.com/advanced-testing/) | `done` | [advanced-rust-testing.md](advanced-rust-testing.md) | Практикум и авторские решения прочитаны; конспект готов 2026-11-13. Сверка с карточками завершена 2026-11-25. |
| 4 | [Rust Telemetry Workshop](https://rust-exercises.com/telemetry/) | `done` | [rust-telemetry-workshop.md](rust-telemetry-workshop.md) | Прочитаны все 28 разделов и авторские решения; конспект готов 2026-11-14. Сверка с карточками 2026-11-30: новых карточек нет, пять вопросов автору (тема 4 и другие) записаны в спеке, пункт 8. |
| 5 | [The Rust Performance Book](https://nnethercote.github.io/perf-book/title-page.html) | `done` | [rust-performance-book.md](rust-performance-book.md) | Прочитаны все 19 глав; конспект готов 2026-11-14. Сверка с карточками 2026-11-30: новых карточек нет, черновик карточки и шесть вопросов автору записаны в спеке, пункт 8. |
| 6 | [Rust Design Patterns](https://rust-unofficial.github.io/patterns/) | `done` | [rust-design-patterns.md](rust-design-patterns.md) | Прочитаны все 50 разделов оглавления; конспект готов 2026-11-14. Сверка с карточками 2026-12-01: новых карточек нет, два вопроса автору и пять признаков для пункта 9 записаны в спеке. |
| 7 | [Effective Rust](https://www.lurklurk.org/effective-rust/) | `done` | [effective-rust.md](effective-rust.md) | Прочитаны все 35 рекомендаций; конспект готов 2026-11-14. Сверка с карточками 2026-12-01: новых карточек нет, черновик карточки, восемь вопросов автору и пять признаков для пункта 9 записаны в спеке. |
| 8 | [High Assurance Rust](https://highassurance.rs/) | `done` | [high-assurance-rust.md](high-assurance-rust.md) | Прочитаны все 54 страницы опубликованного черновика и две статьи-превью; конспект готов 2026-11-14. Неопубликованные главы отмечены. Сверка с карточками 2026-12-01: новых карточек нет, пять вопросов автору записаны в спеке, пункт 8. |
| 9 | [Asynchronous Programming in Rust (Async Book)](https://rust-lang.github.io/async-book/index.html) | `done` | [async-book.md](async-book.md) | Конспект готов 2026-11-13. Сверка с карточками начата 2026-12-01: темы сверены, baseline не запускались, четыре вопроса автору в спеке, пункт 8. |
| 10 | [Rust Atomics and Locks — Mara Bos](/home/nikita/Downloads/_OceanofPDF.com_Rust_Atomics_And_Locks_-_Mara_Bos.pdf) | `done` | [rust-atomics-and-locks.md](rust-atomics-and-locks.md) | Прочитаны все 10 глав локального PDF; учтены исправления онлайн-версии. Конспект готов 2026-11-15. Сверка с карточками 2026-12-01: новых карточек нет, три вопроса автору записаны в спеке, пункт 8. |
| 11 | [The Rustonomicon](https://doc.rust-lang.org/nomicon/intro.html) | `done` | [rustonomicon.md](rustonomicon.md) | Прочитаны все 63 опубликованных раздела; неполнота и устаревшие правила FFI отмечены. Конспект готов 2026-11-15. Сверка с карточками 2026-12-01: новых карточек нет, четыре вопроса автору записаны в спеке, пункт 8. |
| 12 | [Разработка эргономичного кода](https://azhidkov.pro/book/ergo/) и [вики Эргономичного подхода](https://ergowiki.azhidkov.pro/docs/about-ea/) | `done` | [ergonomic-approach.md](ergonomic-approach.md) | Алексей Жидков. Разобраны опубликованный черновик, все 102 страницы раздела документации и связанные авторские материалы. Конспект готов 2026-11-18. Сверка с карточками 2026-12-01: новых карточек нет, девять вопросов автору и черновик фразы о UUIDv7 записаны в спеке, пункт 8. |
| 13 | [Антипаттерны PostgreSQL и как их избежать](</home/nikita/Downloads/Telegram Desktop/Антипаттерны_PostgreSQL_Ангелакос_Джимми_2026.pdf>) | `done` | [postgresql-antipatterns.md](postgresql-antipatterns.md) | Джимми Ангелакос, русское издание 2026 года. Разобраны все 11 глав и два приложения. Конспект готов 2026-11-18. Сверка с карточками 2026-12-01: новых карточек нет, четыре вопроса автору и кандидаты для пункта 18 записаны в спеке, пункт 8. |
| 14 | [Full Stack Testing](</home/nikita/Downloads/Telegram Desktop/Full_Stack_Testing_A_Practical_Guide_for_Delivering_High_Quality.pdf>) | `done` | [full-stack-testing.md](full-stack-testing.md) | Гаятри Мохан, английское издание 2022 года. Пересказ всех 13 глав на русском готов 2026-11-19. |

Ранее подготовленный конспект:
[«Принципы юнит-тестирования» — Владимир Хориков](khorikov-unit-testing.md).
