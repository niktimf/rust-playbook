# The Rust Performance Book — краткий конспект

Nicholas Nethercote и другие. [Книга](https://nnethercote.github.io/perf-book/title-page.html)
и [снимок исходников](https://github.com/nnethercote/perf-book/tree/bc7cb0d1bca9561dda9effd0f3d86112eab3e948).
Прочитаны все 19 глав: выполнение, память, размер бинарника и время компиляции.
Дата чтения и сверки: 2026-11-14.

Главная мысль: оптимизируют измеренные затраты на характерной нагрузке.
Изменение алгоритма или представления данных часто даёт больше локальной
настройки; результат каждого изменения проверяют сравнением.

- **[Benchmarking](https://nnethercote.github.io/perf-book/benchmarking.html).** Сравниваемые программы должны выполнять одинаковую работу.
  Нужны несколько характерных входов и метрика под задачу. Wall time отражает
  время ожидания пользователя, но шумит; циклы и инструкции помогают дополнить
  картину. В книге рассматриваются Criterion, Divan и Hyperfine.
- **[Профилирование](https://nnethercote.github.io/perf-book/profiling.html).** CPU-профиль показывает горячий код, heap-профиль — места,
  частоту и объём аллокаций. Для читаемого профиля оптимизированной сборки
  могут понадобиться `debug = "line-tables-only"` и frame pointers.
  Инструмент выбирают по вопросу и платформе.
- **[Сборка](https://nnethercote.github.io/perf-book/build-configuration.html).** Сначала проверяют, что измеряется оптимизированный бинарник.
  LTO, codegen units, allocator, `target-cpu` и PGO меняют баланс скорости,
  памяти, размера и времени сборки. `native` привязывает инструкции к CPU
  машины сборки; PGO требует характерной обучающей нагрузки.
  `opt-level = "s"`/`"z"` и strip исследуют для размера, учитывая скорость
  и потерю диагностической информации.
- **[Аллокации и копии](https://nnethercote.github.io/perf-book/heap-allocations.html).** Capacity выбирают по реальным длинам; буферы можно
  переиспользовать через `clear`, существующее хранилище — через `clone_from`.
  `clone` для `Rc`/`Arc` увеличивает счётчик ссылок, а не копирует содержимое.
  Заимствование и `Cow` избегают части копий ценой ограничений владения.
  `SmallVec` может сократить аллокации, но увеличить размер контейнера
  и замедлить операции; `ArrayVec` требует известной верхней границы длины.
- **[Размер типов](https://nnethercote.github.io/perf-book/type-sizes.html).** Часто создаваемые типы исследуют через `size_of`
  и nightly `-Zprint-type-sizes`. Boxing редкого большого варианта enum
  уменьшает весь enum ценой аллокации для этого варианта. `Box<[T]>`
  убирает capacity из представления; переход из `Vec` может перераспределить
  память. Проверки размера привязывают к целевой платформе.
- **[Hashing](https://nnethercote.github.io/perf-book/hashing.html) и [API контейнеров](https://nnethercote.github.io/perf-book/standard-library-types.html).** Альтернативный hasher исследуют, когда
  хеширование заметно в профиле; учитывают ключи и угрозу HashDoS.
  `swap_remove` избегает сдвига оставшихся элементов, когда порядок не нужен;
  `retain` удаляет несколько элементов за проход. Дорогой запасной результат
  для `Option`/`Result` вычисляют лениво через методы `*_else`.
- **[Итераторы](https://nnethercote.github.io/perf-book/iterators.html) и [границы](https://nnethercote.github.io/perf-book/bounds-checks.html).** Промежуточный `collect` не нужен, если результат
  сразу снова обходят; `extend` дополняет готовую коллекцию. `size_hint`
  помогает резервированию, `chunks_exact` требует обработки остатка.
  Bounds checks сначала пробуют устранить безопасной формой обхода,
  выделением среза или явной проверкой диапазона перед циклом.
- **[Inlining](https://nnethercote.github.io/perf-book/inlining.html) и [машинный код](https://nnethercote.github.io/perf-book/machine-code.html).** Inline-атрибуты — подсказки компилятору;
  они могут раздуть код и ухудшить скорость или время сборки. Редкий путь
  можно вынести в отдельную `#[cold]` функцию. Для небольшого горячего участка
  Compiler Explorer и `cargo-show-asm` показывают фактический результат.
- **[I/O](https://nnethercote.github.io/perf-book/io.html) и [диагностика](https://nnethercote.github.io/perf-book/logging-and-debugging.html).** При частых операциях помогают удержание stdout lock
  и `BufReader`/`BufWriter`. Явный `flush` позволяет обработать ошибку записи,
  которую `Drop` проигнорирует. Подготовка данных для отключённых логов
  тоже может быть дорогой.
- **[Обёртки](https://nnethercote.github.io/perf-book/wrapper-types.html) и [параллелизм](https://nnethercote.github.io/perf-book/parallelism.html).** Совместно используемые поля иногда выгоднее
  поместить под одну обёртку вместо нескольких `Arc<Mutex<_>>`;
  результат зависит от схемы доступа. Смену std-lock на `parking_lot`
  проверяют измерением. Глава о параллелизме краткая: указывает на Rayon,
  Crossbeam и SIMD, оставляя выбор схемы устройству программы.
- **[Время компиляции](https://nnethercote.github.io/perf-book/compile-times.html).** `cargo build --timings` показывает граф сборки;
  nightly `-Zmacro-stats` и `cargo-expand` помогают изучить макросы,
  `cargo llvm-lines` — объём LLVM IR и размножение generic-функций.
  Общую часть generic-кода можно вынести в функцию без параметров типов.
- **[Общий подход](https://nnethercote.github.io/perf-book/general-tips.html).** Горячую операцию можно ускорить или вызывать реже:
  вычислять по требованию, выделять частый случай, кешировать при локальности.
  Неочевидную форму объясняют данными профиля. Автоматически обнаруживаемые
  проблемы поручают [Clippy](https://nnethercote.github.io/perf-book/linting.html).

Применение к playbook: выбранные release overflow checks сохраняются;
`panic = "abort"` из вариантов книги не подходит FFI с `catch_unwind`.
Размеры типов, пороги генерации кода и проценты выигрыша не универсальны;
примеры и замеры автора здесь не воспроизводились.
Более подробное [исследование отдельных тем](../rust-performance-research.md) сохранено отдельно.
