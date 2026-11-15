# The Rustonomicon — краткий конспект

Источник: [The Rustonomicon](https://doc.rust-lang.org/nomicon/intro.html).
Прочитаны все 63 раздела опубликованной версии, включая реализации
`Vec`, `Arc`, примеры FFI и `no_std`.
Дата чтения и сверки: 2026-11-15.

Книга незавершена: реализация `Mutex` ещё не написана, учебный `Arc`
не поддерживает `Weak`. При расхождении с
[Reference](https://doc.rust-lang.org/reference/behavior-considered-undefined.html)
сама книга рекомендует ориентироваться на Reference; точная модель aliasing
пока не определена полностью.

Главная мысль: `unsafe` переносит на программиста обязанность обосновать
допустимость операций. Безопасная обёртка должна сохранять это обоснование
при любом использовании из safe Rust.

- **[Контракты и границы](https://doc.rust-lang.org/nomicon/working-with-unsafe.html).** Soundness зависит и от безопасного кода,
  меняющего состояние вокруг `unsafe`. Приватные поля и небольшой модуль
  ограничивают область проверки. Безопасные клиентские `Ord`, `Clone`
  и callbacks могут ошибаться или паниковать; обёртка обязана сохранять
  memory safety и в этих случаях.
- **[Layout](https://doc.rust-lang.org/nomicon/other-reprs.html) и [преобразования](https://doc.rust-lang.org/nomicon/transmutes.html).** `repr(Rust)` оставляет порядок полей неопределённым.
  `repr(C)` и `repr(transparent)` задают конкретные гарантии представления.
  Для `transmute` одинакового размера недостаточно: важны layout, допустимость
  значения, времена жизни и правила доступа. Ссылки на ZST должны быть
  выровненными и ненулевыми; ссылкам на DST нужны корректные metadata.
- **[Lifetimes и variance](https://doc.rust-lang.org/nomicon/subtyping.html).** Ссылки из raw pointers связывают с реальным
  временем жизни данных. `&mut T` инвариантен по `T`.
  `for<'a>` выражает требование для любого `'a`.
  [`PhantomData`](https://doc.rust-lang.org/nomicon/phantom-data.html) влияет на variance, drop checking и автоматические
  `Send`/`Sync`, отражая логическое владение или заимствование.
- **[Инициализация](https://doc.rust-lang.org/nomicon/unchecked-uninit.html).** `MaybeUninit<T>` хранит ещё не готовое значение;
  `assume_init` требует полного выполнения инвариантов `T`.
  `ptr::write` записывает без уничтожения прежнего содержимого.
  При поэлементном создании учитывают уже инициализированную часть
  и возможность паники. Промежуточная ссылка на невалидный `T` тоже опасна.
- **[Паники](https://doc.rust-lang.org/nomicon/exception-safety.html) и [утечки](https://doc.rust-lang.org/nomicon/leaking.html).** Временное нарушение инварианта не должно пережить unwind
  с последующим чтением неинициализированного значения или double drop.
  Помогают порядок изменений и guards восстановления.
  `mem::forget` допустим: soundness не может требовать обязательного вызова
  `Drop`. Poisoning предупреждает о возможной логической несогласованности.
- **[Кейс Vec](https://doc.rust-lang.org/nomicon/vec/vec.html).** Отделить выделенную capacity от числа инициализированных
  элементов `len`. Разделить владение буфером и перемещение значений;
  корректно передавать их итераторам. `Drain` заранее уменьшает `len`,
  сохраняя безопасность при забытом итераторе. ZST, переполнение размеров,
  границы указателей и освобождение памяти требуют отдельных проверок.
- **[Потоки](https://doc.rust-lang.org/nomicon/send-and-sync.html) и [Arc](https://doc.rust-lang.org/nomicon/arc-mutex/arc.html).** Ручные `Send`/`Sync` требуют обоснования для содержимого
  и поведения обёртки. Data races — UB; логические гонки и deadlock
  остаются возможными. В `Arc` увеличение счётчика использует `Relaxed`,
  последнее освобождение синхронизируется с предыдущими; переполнение
  счётчика учитывается в доказательстве безопасности.
- **[FFI](https://doc.rust-lang.org/nomicon/ffi.html).** Согласовать ABI, layout, владение буферами и время жизни
  callback-контекста. После освобождения объекта callbacks должны прекратиться;
  параллельные вызовы требуют синхронизации. `C-unwind` допускает согласованный
  переход unwinding через границу; `catch_unwind` перехватывает только
  unwinding-паники. Правила сверены с
  [Reference](https://doc.rust-lang.org/reference/panic.html#unwinding-across-ffi-boundaries)
  и [API catch_unwind](https://doc.rust-lang.org/std/panic/fn.catch_unwind.html):
  старое обобщение главы `Unwinding` про FFI устарело.
- **[Ниже std](https://doc.rust-lang.org/nomicon/beneath-std.html).** Для `no_std`-бинарника определяют подходящий платформе entry point,
  panic handler и необходимые runtime-компоненты. Требования зависят
  от цели и стратегии panic.

Примеры локально не компилировались и не запускались под Miri.
