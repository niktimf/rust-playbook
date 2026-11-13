# Advanced Rust Testing — краткий конспект

Luca Palmieri, Mainmatter. [Практикум](https://rust-exercises.com/advanced-testing/)
и [авторские решения](https://github.com/mainmatter/rust-advanced-testing-workshop/tree/f04741d78d01603c28fa7d22081187c5d09bf506).
Прочитаны все главы и финальное задание, разобран код упражнений.
Дата чтения и сверки: 2026-11-13.

Главная мысль: тестируемость зависит от явных зависимостей и изоляции ресурсов.
Подмены упрощают управление сценариями, но могут расходиться с реальной
системой.

- **[Понятные проверки](https://rust-exercises.com/advanced-testing/01_better_assertions/02_googletest.html).** Хорошее сообщение об ошибке сокращает поиск причины.
  `googletest` предоставляет составные matchers для значений, вариантов
  и коллекций. `assert_that!` останавливает тест при ошибке; `expect_that!`
  собирает несколько ошибок при настроенном контексте `#[googletest::gtest]`.
  Собственные matchers полезны для повторяющихся понятий предметной области.
- **[Snapshots](https://rust-exercises.com/advanced-testing/02_snapshots/00_intro.html).** `insta` сравнивает результат с сохранённым образцом:
  небольшим inline или внешним файлом. Изменения просматривают через
  `cargo insta review`. Метки времени и случайные значения нормализуют
  redactions для структурированных данных или regex-фильтрами для строк;
  принятие нового снимка требует проверки смысла изменений.
- **[Моки](https://rust-exercises.com/advanced-testing/03_mocks/00_intro.html).** Trait позволяет передать другую реализацию зависимости;
  `mockall` автоматизирует её создание. Условия, результаты, `times`
  и `Sequence` описывают сценарий, checkpoints отделяют ожидания подготовки
  от проверяемого действия. Количество и порядок вызовов фиксируют,
  когда они составляют проверяемое поведение, например политику повторов.
  Лишние ожидания привязывают тест к реализации.
- **[Файловая система](https://rust-exercises.com/advanced-testing/05_filesystem_isolation/00_intro.html).** Пути и корневой каталог передают явно.
  `NamedTempFile` подходит отдельному файлу, `TempDir` — дереву с нужными
  относительными путями; очистка опирается на `Drop`. Изменение текущего
  каталога затрагивает весь процесс. Выделение чтения через `BufRead`
  упрощает тесты разбора, но обработку ошибок открытия тоже проверяют.
- **[База данных](https://rust-exercises.com/advanced-testing/06_database_isolation/00_intro.html).** Автор рекомендует отдельную логическую PostgreSQL-БД
  на тест внутри общего сервера. `#[sqlx::test]` создаёт БД, применяет
  миграции и передаёт pool. Откат транзакции осложняется несколькими
  соединениями и собственными транзакциями приложения. По
  [документации SQLx](https://docs.rs/sqlx/latest/sqlx/attr.test.html), базы успешных тестов удаляются, упавших — сохраняются
  для отладки.
- **[HTTP](https://rust-exercises.com/advanced-testing/07_http_mocking/00_intro.html).** Настраиваемый base URL направляет настоящий клиент
  в `wiremock::MockServer` с динамическим портом. Matchers проверяют запросы,
  ответы задают нужные сценарии. Scoped mocks ограничивают время действия
  подмен. Такой тест проверяет клиент и сетевое взаимодействие;
  актуальность ответов относительно настоящего API остаётся ответственностью
  автора теста.
- **[Исполнение тестов](https://rust-exercises.com/advanced-testing/04_interlude/00_testing_infrastructure.html).** При обычном `cargo test` тесты внутри бинарника
  могут разделять память и состояние процесса. Nextest запускает отдельные
  тесты в отдельных процессах; общие внешние ресурсы всё равно требуют
  изоляции.
- **[Макросы](https://rust-exercises.com/advanced-testing/08_macros/00_intro.html) и [harness](https://rust-exercises.com/advanced-testing/09_test_harness/00_intro.html).** Attribute macros добавляют runtime, fixtures и hooks
  отдельному тесту. `harness = false` отдаёт управление одним тестовым
  бинарником собственному `main`; `libtest-mimic` помогает поддержать listing,
  фильтрацию и результат запуска. Общая подготовка нескольких бинарников
  требует отдельной координации.
- **[Финальный кейс](https://rust-exercises.com/advanced-testing/10_capstone/00_capstone.html).** Собрать harness: один PostgreSQL-контейнер, отдельная
  БД с миграциями и pool для каждого теста, параллельный запуск и очистка
  ресурсов.

Уточнение к интерлюдии: в edition 2024 совместимые doctests могут
[компилироваться вместе](https://doc.rust-lang.org/rustdoc/write-documentation/documentation-tests.html#standalone_crate), сохраняя отдельные процессы выполнения.
Локальный прогон упражнений не выполнялся.
