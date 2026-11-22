# Rust Design Patterns — краткий конспект

Коллектив rust-unofficial. [Книга](https://rust-unofficial.github.io/patterns/)
и [снимок исходников](https://github.com/rust-unofficial/patterns/tree/36fdd17cdebfffd7af94479a4caa9375e40bde80).
Прочитаны все 50 разделов оглавления английской версии, включая
функциональное программирование и дополнительные материалы.
Дата чтения и сверки: 2026-11-14.

Главная мысль: паттерн выбирают под повторяющуюся задачу и его компромиссы.
В Rust владение, traits и композиция часто позволяют выразить решение
с меньшим количеством обвязки; применение паттерна само по себе не цель.

- **[Заимствованный API](https://rust-unofficial.github.io/patterns/idioms/coercion-arguments.html).** Когда достаточно доступа к данным, аргументы
  `&str`, `&[T]` и `&T` принимают больше входных представлений, чем
  `&String`, `&Vec<T>` и `&Box<T>`. У коллекций [владеющее и заимствованное
  представления](https://rust-unofficial.github.io/patterns/idioms/deref.html) связываются через `Deref`.
- **[Перемещение значений](https://rust-unofficial.github.io/patterns/idioms/mem-replace.html).** `mem::take` оставляет `Default`, `mem::replace` —
  явно заданную замену; оба возвращают прежнее значение без его клонирования.
  Для `Option` есть `take`. Если операция потребляет вход, но при сбое
  возможен повтор, [ошибка может возвращать этот вход](https://rust-unofficial.github.io/patterns/idioms/return-consumed-arg-on-error.html).
- **[Newtype](https://rust-unofficial.github.io/patterns/patterns/behavioural/newtype.html) и [разделение API типами](https://rust-unofficial.github.io/patterns/functional/generics-type-classes.html).** Обёртка создаёт отдельный тип,
  управляет доступным интерфейсом и скрывает представление. Параметр типа
  может определять набор методов: например, операция доступна только
  запросу нужного протокола. Цена — обвязка и возможный рост кода
  при мономорфизации.
- **[RAII guards](https://rust-unofficial.github.io/patterns/patterns/behavioural/RAII.html).** Guard связывает доступ к ресурсу со своим временем жизни;
  выданная ссылка не переживает guard. `Drop` выполняет очистку при обычном
  выходе и unwind, но его вызов [не гарантирован](https://doc.rust-lang.org/std/mem/fn.forget.html#safety).
- **[Strategy](https://rust-unofficial.github.io/patterns/patterns/behavioural/strategy.html) и [Command](https://rust-unofficial.github.io/patterns/patterns/behavioural/command.html).** Traits, функции и замыкания позволяют отделить
  алгоритм от конкретной политики, отложить действие или сохранить операции
  отмены. Представление выбирают по состоянию и нужному интерфейсу.
  [Динамическая диспетчеризация](https://rust-unofficial.github.io/patterns/idioms/on-stack-dyn-dispatch.html) через `&dyn Trait` не требует `Box` сама по себе.
- **[Visitor](https://rust-unofficial.github.io/patterns/patterns/behavioural/visitor.html), [Fold](https://rust-unofficial.github.io/patterns/patterns/creational/fold.html) и [Interpreter](https://rust-unofficial.github.io/patterns/patterns/behavioural/interpreter.html).** Visitor отделяет обход неоднородной структуры
  от операций; Fold строит её преобразованную версию, учитывая владение
  и возможность переиспользовать узлы. Это не тот же смысл, что у
  `Iterator::fold`. Небольшой DSL выражает повторяющиеся задачи через
  собственные правила и интерпретацию.
- **[Создание объектов](https://rust-unofficial.github.io/patterns/idioms/ctor.html).** Ассоциированная функция `new` — соглашение,
  `Default` — общий способ создания без аргументов. [Builder](https://rust-unofficial.github.io/patterns/patterns/creational/builder.html) отделяет
  настройку от создания при множестве вариантов; для простого значения
  он добавляет лишнюю сложность. Владение builder влияет на его повторное
  использование.
- **[Композиция](https://rust-unofficial.github.io/patterns/patterns/structural/compose-structs.html) и [абстракции](https://rust-unofficial.github.io/patterns/patterns/structural/trait-for-bounds.html).** Разбиение структуры на осмысленные части помогает
  заимствовать их независимо. Именованный trait с associated types может
  упростить повторяющиеся bounds. [Небольшие crates](https://rust-unofficial.github.io/patterns/patterns/structural/small-crates.html) облегчают переиспользование,
  но добавляют зависимости и риск несовместимых версий типов.
- **[Развитие API](https://rust-unofficial.github.io/patterns/idioms/priv-extend.html).** Закрытые поля и `#[non_exhaustive]` оставляют возможность
  расширения; действие атрибута проявляется за границей crate. Цена —
  ограничения конструирования и обязательная обработка неизвестного варианта.
  Его выбирают под нужную совместимость, учитывая поведение клиента.
- **[FFI](https://rust-unofficial.github.io/patterns/patterns/ffi/export.html).** Непрозрачный handle скрывает внутреннее устройство; функции
  управляют его жизненным циклом. [Объединение связанных объектов](https://rust-unofficial.github.io/patterns/patterns/ffi/wrappers.html) в wrapper
  уменьшает число зависимых времён жизни, которыми управляет вызывающая сторона,
  но может ограничить API. [CStr и CString](https://rust-unofficial.github.io/patterns/idioms/ffi/accepting-strings.html) разделяют заимствованные
  и владеющие C-строки; UTF-8 проверяют отдельно. Ошибки переводят в C-коды
  с отдельным описанием. [Unsafe-модуль](https://rust-unofficial.github.io/patterns/patterns/structural/unsafe-mods.html) должен поддерживать инварианты safe API.
- **Антипаттерны.** [Слепой `clone`](https://rust-unofficial.github.io/patterns/anti_patterns/borrow_clone.html) меняет владение и может создать независимые
  данные; осознанное копирование и разделение через `Rc`/`Arc` остаются допустимы.
  [`Deref` для имитации наследования](https://rust-unofficial.github.io/patterns/anti_patterns/deref.html) делает API неявным и не наследует traits.
  [`#![deny(warnings)]`](https://rust-unofficial.github.io/patterns/anti_patterns/deny-warnings.html) может сломать сборку с новым компилятором;
  глава отдельно допускает строгую проверку через флаги CI.
- **[Функциональный подход](https://rust-unofficial.github.io/patterns/functional/optics.html).** Композиция преобразований и generic-контракты
  отделяют части алгоритма. Практический пример — [модель данных Serde](https://serde.rs/data-model.html):
  типы реализуют `Serialize`/`Deserialize`, форматы — `Serializer`/`Deserializer`;
  при десериализации `Visitor` строит значение из этой общей модели.

Уточнение к [Passing Strings](https://rust-unofficial.github.io/patterns/idioms/ffi/passing-strings.html): вызов `seterr(CString::new(...)?.as_ptr())`
ошибочно назван создающим dangling pointer. По [правилам временных значений](https://doc.rust-lang.org/reference/destructors.html#temporary-scopes),
`CString` жив во время вызова; условие — C-функция использует указатель только
в этом вызове. [Сохранение указателя](https://doc.rust-lang.org/std/ffi/struct.CString.html#method.as_ptr) после уничтожения владельца — другая ситуация.
Примеры книги, включая фрагменты с `ignore`, локально не компилировались.
