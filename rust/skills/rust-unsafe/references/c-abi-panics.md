# Паника и C ABI

## Паника не выходит через C ABI

**Когда:** в крейте есть Rust-функция с телом и ABI, который вызывает C:
`"C"`, `"system"`, платформенный (`"stdcall"`, `"win64"`, `"efiapi"`) или
их форма с `-unwind`:

- экспорт с `#[unsafe(no_mangle)]`;
- callback, который передаётся в C или C++ указателем, даже без
  `no_mangle`;
- функция освобождения handle: в ней работает `Drop`.

**Делай:** тело такой функции — один вызов обёртки из модуля `guard`.
Обёртка выполняет внутри `std::panic::catch_unwind` и тело, и перевод его
ошибки в код или структуру ошибки для C: `Display` и `Drop` ошибки тоже
могут паниковать. Обёрток столько, сколько форм вызова: создание handle,
функции с handle, освобождение handle, callback-и с каждым типом данных,
на которые указывает `context`.

```rust
fn run(body: impl FnOnce() -> Result<(), EngineError>) -> c_int {
    panic::catch_unwind(AssertUnwindSafe(|| match body() {
        Ok(()) => ENGINE_OK,
        Err(error) => error.code(),
    }))
    .unwrap_or(ENGINE_ERR_PANIC)
}
```

При `panic = "abort"` `catch_unwind` не ловит ничего, а профиль из
`Cargo.toml` может переопределить система сборки (Corrosion, `RUSTFLAGS`),
поэтому корень крейта без unwind не собирается:

```rust
#[cfg(panic = "abort")]
compile_error!("catch_unwind at the C ABI needs panic = \"unwind\"");
```

Сообщение паники уходит в логирование проекта: panic hook ставится при
инициализации библиотеки, иначе текст попадает в stderr процесса хоста.
Полноту обёрток закрепляет тест из карточки «Тест полноты обёрток».

**Не делай, когда:**

- функция объявлена в блоке `unsafe extern "C" { ... }`: это импорт из C
  или C++, её тела в Rust нет;
- обычная Rust-функция, которую вызывает только Rust;
- функцию с C ABI пишет макрос UniFFI: панику он ловит сам
  ([generated-bindings.md](generated-bindings.md)).

**Почему:** паника, дошедшая до границы `extern "C"`, завершает процесс
abort-ом (с Rust 1.81), и ошибка в одном вызове роняет весь процесс хоста.
Lint-ы на `unwrap` и `panic!` не видят индексацию, переполнение при
`overflow-checks` и паники внутри зависимостей.

**Эталон:** [`reference/ffi/src/guard.rs`](../../../reference/ffi/src/guard.rs)
(`run`, `call`, `free`),
[`reference/ffi/src/lib.rs`](../../../reference/ffi/src/lib.rs).

## Тест полноты обёрток

**Когда:** в крейте есть функции из карточки «Паника не выходит через C ABI».

**Делай:** тест в FFI-крейте собирает `src/lib.rs` и файлы его модулей в
одно дерево (`InlinerBuilder` из `syn-inline-mod`) и обходит его через
`syn` (`default-features = false`, features `full`, `parsing` и `visit`).
Он находит функции с любым ABI, кроме `"Rust"` и `"custom"` (у `"custom"`
только naked-функции, в их теле нет Rust-кода), и `extern` без имени ABI, в
том числе в `impl` и методы trait-а с телом по умолчанию. Список ABI, которые
нужно проверять, не пиши: новый ABI тест тогда молча пропустит. Тест падает со
списком имён с путём модуля (`abi::exports::engine_new`), если тело не
является одним вызовом обёртки.

Что считается вызовом обёртки:

- вызов стоит отдельно или как единственное выражение блока `unsafe`; до
  него допустимы только `let` с замыканиями: создание замыкания не выполняет
  его кода;
- обёртку тест узнаёт по пути с модулем (`guard::call`), а не по последнему
  имени: функция `run` найдётся в любом модуле;
- аргументы вызова — только пути (параметры, функции) и замыкания: остальные
  выражения вычисляются до `catch_unwind`.

Модули под `#[cfg(test)]` тест пропускает: их callback-и в C не попадают.
Если разбирать файлы `src/` по одному, их не отличить: у вынесенного
`test_support.rs` атрибут стоит в `mod.rs`.

Тест падает и тогда, когда прочитал не всё. О ненайденном или
неразобранном модуле сообщает `has_errors()`; свободная функция
`parse_and_inline_modules` такие ошибки отбрасывает. Макросы
`syn-inline-mod` не раскрывает, поэтому модуль, объявленный внутри
макроса, находит сверка прочитанных файлов со списком `.rs` в `src/`.
Такой модуль объяви обычным `#[cfg(..)] mod x;`, а для другого корня
(`src/main.rs`, `src/bin/*.rs`) собери отдельное дерево; сверку не
убирай.

Проверку тела вынеси в функцию над `syn::File` и покрой unit-тестами на
фрагменты с обёрткой и без неё. Каждую обёртку покрой тестом с
паникующим телом: обёртка возвращает код паники или записывает его в
`context`, а после паники в обёртке с handle следующий вызов получает код
отравленного handle.

**Не делай, когда:** в крейте нет Rust-функций с C ABI и телом: он только
импортирует C-функции (`unsafe extern "C" { ... }`) и не отдаёт в C ни
экспортов, ни callback-ов.

**Почему:** обёртку легко пропустить в новой функции, а ревью и lint-ы этого
не видят; тест называет такую функцию по имени.

**Эталон:**
[`reference/ffi/tests/panic_guard.rs`](../../../reference/ffi/tests/panic_guard.rs),
тесты в [`reference/ffi/src/guard.rs`](../../../reference/ffi/src/guard.rs).

## Handle — общая ссылка и `Mutex`

**Когда:** экспорт получает от хоста указатель на Rust-объект, созданный
через `Box::into_raw` (handle).

**Делай:** handle разыменовывается в `&Engine`, изменяемое состояние лежит
за `Mutex`; `&mut` из указателя хоста не создаётся. Паника под замком
отравляет мьютекс, после чего все вызовы с этим handle возвращают ошибку.
Освобождение идёт через свою обёртку (`guard::free`) без этой проверки:
отравленный handle тоже освобождается.

Код хоста (перебор с callback-ами) вызывается без замка. Состояние лежит в
`Mutex<Arc<_>>`: чтение берёт под замком снимок `Arc::clone` и отпускает
замок, изменение идёт через `Arc::make_mut` и копирует состояние, только
пока снимок у кого-то есть. Тогда callback хоста может вызвать функцию с тем
же handle, а другие потоки не ждут перебора. `# Safety` такого экспорта
запрещает трогать его выходной указатель до возврата, в том числе передавать
его во вложенный вызов: на него уже есть `&mut`.

```rust
pub struct Engine {
    /// The lock guards which version of the rules is current; a scan runs
    /// the host with a snapshot, without the lock. A std `Mutex` on purpose:
    /// a panic in a change poisons it, and later calls refuse rules that may
    /// be half-changed.
    rules: Mutex<Arc<Rules>>,
}
```

**Не делай, когда:** указатель — значение хоста, которое Rust не
разыменовывает, а только передаёт обратно (`*mut c_void` хоста).

**Почему:** хост может вызвать функцию с тем же handle из другого потока или
из своего callback-а, и две `&mut` на один объект — UB. Отравленный мьютекс
не даёт работать с наполовину изменённым состоянием.

**Эталон:** [`reference/ffi/src/engine.rs`](../../../reference/ffi/src/engine.rs)
(`Engine`),
[`reference/ffi/src/abi/exports.rs`](../../../reference/ffi/src/abi/exports.rs)
(`engine_scan`),
[`reference/ffi/src/guard.rs`](../../../reference/ffi/src/guard.rs) (`call`,
`read`, `free`).

## Обёртка с сырым указателем — `unsafe fn`

**Когда:** функция разыменовывает сырой указатель из своего аргумента или
отдаёт его туда, где его разыменуют, в том числе обёртка в закрытом модуле и
помощник теста.

**Делай:** функция — `unsafe fn` с `# Safety`. Экспорт вызывает её в блоке
`unsafe`, и комментарий `SAFETY` ссылается на контракт самого экспорта.
Замыкание со своими `unsafe`-операциями привязывается через `let` до этого
блока: внутри блока его операции слились бы с вызовом обёртки
(`multiple_unsafe_ops_per_block`), и у каждой не было бы своего `SAFETY`.

```rust
pub unsafe extern "C" fn engine_add_rule(
    engine: *mut Engine,
    rule: *const c_char,
) -> c_int {
    // Bound before the call: inside the `unsafe` block below its own unsafe
    // operation would merge with the call of the wrapper.
    let add = |live: &Engine| {
        // SAFETY: `rule` is null or NUL-terminated and stays unchanged during
        // the call, as the caller guarantees.
        let rule = unsafe { raw::c_str(rule, "rule") }?;
        live.change_rules(|rules| rules.add(rule))?;
        live.log(rule);
        Ok(())
    };
    // SAFETY: `engine` is null or live, as the caller guarantees.
    unsafe { guard::call(engine, add) }
}
```

Указатель на `unsafe extern "C" fn` из аргумента подчиняется тому же правилу.
Если handle нужен многим тестам, заведи тип-владелец: он создаёт handle и
освобождает его в `free(self)`. Его методы остаются безопасными, если другие
аргументы не могут нарушить контракт экспорта (`&CStr`, срез); метод с
callback-ом из аргумента — `unsafe fn`. `Drop` такому типу не пиши, если
экспорт освобождения вызывает callback с данными теста: они объявлены после
владельца и уничтожаются раньше него.

Функция, которая забирает во владение сырой дескриптор
(`OwnedFd::from_raw_fd`), тоже `unsafe fn`: проверить, что дескриптор открыт
и никому больше не принадлежит, она не может. Безопасная функция принимает
`OwnedFd` или `BorrowedFd`.

**Не делай, когда:** функция не разыменовывает указатель: только сравнивает
его с null, проверяет выравнивание или передаёт дальше туда, где его тоже не
разыменовывают (`guard::create`, `run`).

**Почему:** безопасная функция, которая разыменовывает указатель из
аргумента, позволяет безопасному коду вызвать UB висячим указателем, и
закрытый модуль этого не меняет.

**Эталон:**
[`reference/ffi/src/abi/exports.rs`](../../../reference/ffi/src/abi/exports.rs)
(`engine_add_rule`, `engine_scan`),
[`reference/ffi/src/guard.rs`](../../../reference/ffi/src/guard.rs),
[`reference/ffi/src/abi/test_support.rs`](../../../reference/ffi/src/abi/test_support.rs)
(`OwnedEngine`).

## Сбой callback-а без кода возврата

**Когда:** Rust передаёт хосту callback, который ничего не возвращает, а
получает указатель `context` и данные.

**Делай:** обёртка callback-а переводит указатели из аргументов в ссылки,
ловит панику и ошибку и записывает их в `context`. Rust-функция, которая
передала callback хосту, после возврата хоста переводит их в код ошибки.
Если хост вернул `context` нулевым или невыровненным, записать сбой некуда:
обёртка возвращается, не трогая указатель. Это единственный случай, когда
правило «без тихого `return`» из [safe-boundary.md](safe-boundary.md) не
выполнить. `# Safety` экспорта требует от хоста вызывать callback по одному
разу за раз: из `context` получается `&mut`, и два потока хоста создали бы две
такие ссылки.

```rust
unsafe extern "C" fn visit_entry(context: *mut c_void, name: *const c_char) {
    // SAFETY: as the contract of `engine_scan` says, the host passes the
    // `context` it got, one call at a time, and a name that is null or
    // NUL-terminated and unchanged during the call.
    unsafe { guard::visit(context, name, Visit::record) }
}
```

**Не делай, когда:** у callback-а есть код возврата, который хост проверяет:
тогда сбой возвращается этим кодом, как у экспорта.

**Почему:** паника в callback-е уходит в кадры хоста и завершает процесс так
же, как из экспорта, а ошибку, которую нельзя вернуть, иначе никто не
увидит.

**Эталон:** [`reference/ffi/src/guard.rs`](../../../reference/ffi/src/guard.rs)
(`visit`),
[`reference/ffi/src/rules.rs`](../../../reference/ffi/src/rules.rs)
(`Visit::fail`, `Visit::finish`).
