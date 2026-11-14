# Effective Rust — краткий конспект

Дэвид Драйсдейл. [Книга](https://www.lurklurk.org/effective-rust/).
Прочитаны все 35 рекомендаций шести глав, предисловие и послесловие.
Дата чтения и сверки: 2026-11-14. [Примеры](https://www.lurklurk.org/effective-rust/preface.html) рассчитаны на Rust 1.70,
edition 2018; async в книге не рассматривается.

Главная мысль: выразить смысл данных и ограничения API через типы,
владение и traits; повторяемые проверки передать инструментам.

- **[Типы](https://www.lurklurk.org/effective-rust/use-types.html).** Enum связывает состояние с его данными; newtype различает единицы
  и роли, type alias этого не делает. `Option` выражает отсутствие,
  `Result` — ошибку с причиной. Для [преобразований](https://www.lurklurk.org/effective-rust/casts.html) использовать `From`/`TryFrom`;
  числовой `as` может терять данные. Комбинаторы полезны, пока читаются проще `match`.
- **[Создание значений](https://www.lurklurk.org/effective-rust/builders.html).** Builder упрощает множество параметров и необязательных настроек;
  обязательные данные можно принимать при его создании. `Default` уместен
  только при осмысленном значении по умолчанию. Для простого типа достаточно конструктора.
- **[Ошибки](https://www.lurklurk.org/effective-rust/errors.html).** Библиотека сохраняет различимые причины в типе ошибки и цепочке `source`;
  приложение выбирает контекст и представление отчёта. `thiserror` и `anyhow`
  помогают в этих разных задачах. `?` распространяет ошибки; [паника](https://www.lurklurk.org/effective-rust/panic.html)
  не заменяет обработку ожидаемого сбоя, а `unwrap` требует обоснованного инварианта.
- **[Владение](https://www.lurklurk.org/effective-rust/lifetimes.html).** Аннотации lifetime описывают отношения между ссылками,
  но не продлевают жизнь данных. При [конфликте заимствований](https://www.lurklurk.org/effective-rust/borrows.html) сначала менять
  области доступа и структуру данных. `Rc`/`Arc` разделяют владение;
  `RefCell` переносит проверку заимствования во время исполнения.
- **[Traits](https://www.lurklurk.org/effective-rust/std-traits.html).** `derive` должен соответствовать смыслу типа: например, равные значения
  обязаны иметь одинаковый hash. [Generics](https://www.lurklurk.org/effective-rust/generics.html) дают статическую диспетчеризацию,
  но могут увеличивать код; `dyn Trait` позволяет работать с разными реализациями.
  [Default-методы](https://www.lurklurk.org/effective-rust/default-impl.html) сокращают обязательное ядро trait; [downcast](https://www.lurklurk.org/effective-rust/reflection.html) часто указывает на недостающий контракт.
- **[Ресурсы](https://www.lurklurk.org/effective-rust/raii.html) и [unsafe](https://www.lurklurk.org/effective-rust/unsafe.html).** RAII связывает очистку с владельцем или guard; для завершения,
  способного вернуть ошибку, нужен явный метод. Сначала искать готовую safe-обёртку;
  необходимый unsafe изолировать и обосновывать его предусловия. Miri помогает
  обнаруживать нарушения, но не доказывает корректность всех исполнений.
- **[Потоки](https://www.lurklurk.org/effective-rust/deadlock.html).** Отсутствие data races не гарантирует отсутствие deadlocks и логических гонок.
  Общий инвариант нескольких структур требует общей синхронизации.
  Нужны согласованный порядок блокировок и короткие области удержания;
  `Arc` сам по себе не защищает содержимое.
- **[Производительность](https://www.lurklurk.org/effective-rust/optimize.html).** Сначала измерять значимые сценарии, затем оптимизировать узкие места.
  Zero-copy усложняет владение и API. [Итераторы](https://www.lurklurk.org/effective-rust/iterators.html) удобны для цепочек преобразований;
  сложное управление потоком может лучше читаться циклом. Скорость проверяют замером.
- **[Публичный API](https://www.lurklurk.org/effective-rust/semver.html).** Совместимость затрагивает варианты enum, traits и типы зависимостей,
  а не только сигнатуры функций. [Минимальная видимость](https://www.lurklurk.org/effective-rust/visibility.html) оставляет свободу изменений;
  [реэкспорт](https://www.lurklurk.org/effective-rust/re-export.html) помогает клиенту использовать ту же версию публичного типа зависимости.
- **[Зависимости](https://www.lurklurk.org/effective-rust/dep-graph.html).** Проверять дубли, лицензии, advisories и ненужные crates.
  [Features складываются](https://www.lurklurk.org/effective-rust/features.html): отключение default features на одном пути не запрещает
  включить их на другом. Feature должен добавлять возможности;
  число конфигураций увеличивает стоимость проверки.
- **[Документация](https://www.lurklurk.org/effective-rust/documentation.html) и [макросы](https://www.lurklurk.org/effective-rust/macros.html).** Описывать семантику, ограничения и примеры использования.
  Макрос полезен для повторяющегося синтаксиса, который неудобно выразить функцией
  или generic-кодом; учитывать скрытый control flow и смотреть раскрытие через `cargo expand`.
- **[Проверки](https://www.lurklurk.org/effective-rust/testing.html) и [CI](https://www.lurklurk.org/effective-rust/ci.html).** Unit-тесты дополнять проверкой публичного API, doctests и примерами;
  fuzzing полезен для недоверенных входов, benchmarks — при требованиях к скорости.
  Автоматизировать fmt, [Clippy](https://www.lurklurk.org/effective-rust/clippy.html), тесты и документацию; проверять MSRV, платформы
  и значимые комбинации features. Нестабильные проверки требуют исправления причин.
- **[`no_std`](https://www.lurklurk.org/effective-rust/no-std.html).** Отделять `core`, опциональный `alloc` и функции, требующие `std`.
  Поддержку подтверждать сборкой для цели без `std`, включая зависимости.
  Это полезно при подходящих потребителях, но требует поддерживать дополнительные конфигурации.
- **[FFI](https://www.lurklurk.org/effective-rust/ffi.html).** Согласовать ABI, layout, владение, время жизни и освобождение ресурсов;
  выделять и освобождать память согласованной парой функций. [Bindgen](https://www.lurklurk.org/effective-rust/bindgen.html) уменьшает
  рассогласование объявлений C и Rust, но safe-обёртка отдельно обеспечивает инварианты.

Сверка устаревших ограничений: `core::error::Error` стабилен с [Rust 1.81](https://blog.rust-lang.org/2024/09/05/Rust-1.81.0/),
преобразование trait object к supertrait — с [Rust 1.86](https://blog.rust-lang.org/2025/04/03/Rust-1.86.0/).
В пункте 18 `String::from_utf8_unchecked` ошибочно представлен как паникующий вариант:
[нарушение требования UTF-8](https://doc.rust-lang.org/std/string/struct.String.html#method.from_utf8_unchecked) может привести к небезопасной работе с памятью.
В FFI-примерах проверка `null` не доказывает [допустимость превращения указателя в ссылку](https://doc.rust-lang.org/std/primitive.pointer.html#method.as_ref).
Утверждение пункта 34 о неизбежном UB при выходе паники за FFI устарело:
для ABI без unwind Rust-паника вызывает [abort; `C-unwind` допускает раскрутку](https://doc.rust-lang.org/nomicon/ffi.html#ffi-and-unwinding).
Примеры книги локально не компилировались.
