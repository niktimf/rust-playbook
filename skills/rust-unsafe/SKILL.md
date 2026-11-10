---
name: rust-unsafe
description: Use when writing or reviewing unsafe code, FFI, raw pointers, functions with a C ABI, a Rust library called from C or C++, or its C header.
---

# Rust unsafe

Когда `unsafe` допустим вообще и что проверять на FFI-границе до
разыменования, описывает карточка «Безопасная граница вместо собственного
`unsafe`» в `references/production-code.md` skill
rust-application-architecture. Отдельный крейт для `unsafe`, его таблицу
lint-ов и Miri в CI описывает раздел «Unsafe» skill rust-project-tooling.
Здесь собраны правила для кода, который уже живёт в таком крейте.

## Паника не выходит через C ABI

**Когда:** в крейте есть Rust-функция с ABI `extern "C"` или
`extern "system"` и телом:

- экспорт с `#[unsafe(no_mangle)]`;
- callback, который передаётся в C или C++ указателем, даже без
  `no_mangle`;
- функция освобождения handle: в ней работает `Drop`.

**Делай:** тело каждой такой функции состоит из одного вызова обёртки из
модуля `guard`. Обёртка выполняет внутри `std::panic::catch_unwind` и тело,
и перевод его ошибки в код или структуру ошибки для C: `Display` и `Drop`
ошибки тоже могут паниковать. Обёрток столько, сколько форм вызова: создание
handle, функции с handle, освобождение handle, callback-и с каждым типом
`ctx`.

Handle разыменовывается в `&Engine`, изменяемое состояние лежит за
`Mutex`. `&mut` из указателя хоста не создаётся: хост может вызвать функцию
с тем же handle из другого потока или из своего callback-а, и две `&mut` на
один объект дают UB. Паника под замком отравляет мьютекс, после чего все
вызовы с этим handle возвращают ошибку. Освобождение идёт через свою
обёртку (`guard::free`), без этой проверки: отравленный handle тоже
освобождается.

Callback без кода возврата записывает ошибку и панику в свой `ctx`, а
Rust-функция, которая передала его хосту, после возврата переводит их в код
ошибки.

Экспорт и callback (`reference/ffi/src/abi.rs`):

```rust
/// Handle that the host owns between `engine_new` and `engine_free`.
pub struct Engine {
    /// A std `Mutex` on purpose: a panic under the lock poisons it, and
    /// later calls refuse rules that may be half-changed.
    rules: Mutex<Rules>,
}

/// # Safety
///
/// `engine` is null or a live handle from `engine_new`. `rule` is null or a
/// NUL-terminated string.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn engine_add_rule(
    engine: *mut Engine,
    rule: *const c_char,
) -> c_int {
    guard::call(engine, |rules| {
        // SAFETY: `rule` is null or NUL-terminated and stays unchanged
        // during the call, as the caller guarantees.
        rules.add(unsafe { raw::c_str(rule, "rule") }?)
    })
}

unsafe extern "C" fn visit_entry(ctx: *mut c_void, name: *const c_char) {
    guard::visit(ctx, name, Visit::record);
}
```

Обёртки (`reference/ffi/src/guard.rs`):

```rust
pub fn call(
    engine: *mut Engine,
    body: impl FnOnce(&mut Rules) -> Result<(), EngineError>,
) -> c_int {
    run(|| {
        // SAFETY: the host passes null or a live handle from `engine_new`.
        // It is only shared: the host may call from several threads, and
        // the mutex serializes the rules.
        let engine = unsafe { raw::shared(engine, "engine") }?;
        body(&mut *engine.lock()?)
    })
}

pub fn visit<'r>(
    ctx: *mut c_void,
    name: *const c_char,
    body: impl FnOnce(&mut Visit<'r>, &CStr),
) {
    // SAFETY: `ctx` is the `Visit` that `engine_scan` passed to the host; it
    // is alive and unaliased during the callback.
    let Ok(visit) = (unsafe { raw::unique(ctx.cast::<Visit<'r>>(), "ctx") })
    else {
        // Nowhere to report: the host passed back a context it did not get.
        return;
    };
    let outcome = panic::catch_unwind(AssertUnwindSafe(|| {
        // SAFETY: the host passes null or a NUL-terminated name that lives
        // during the callback.
        let name = unsafe { raw::c_str(name, "entry name") }?;
        body(&mut *visit, name);
        Ok(())
    }))
    .unwrap_or(Err(EngineError::CallbackPanicked));
    if let Err(error) = outcome {
        visit.fail(error);
    }
}

/// Runs `body` and turns its outcome into a status code, both inside
/// `catch_unwind`: `Display` and `Drop` of an error may panic as well.
fn run(body: impl FnOnce() -> Result<(), EngineError>) -> c_int {
    panic::catch_unwind(AssertUnwindSafe(|| match body() {
        Ok(()) => ENGINE_OK,
        Err(error) => error.code(),
    }))
    .unwrap_or(ENGINE_ERR_PANIC)
}
```

Сообщение паники уходит в логирование проекта: panic hook ставится при
инициализации библиотеки, иначе текст попадает в stderr процесса хоста.

При `panic = "abort"` `catch_unwind` не ловит ничего, а профиль из
`Cargo.toml` может переопределить система сборки (Corrosion, `RUSTFLAGS`).
Корень FFI-крейта поэтому не собирается без unwind:

```rust
#[cfg(panic = "abort")]
compile_error!("catch_unwind at the C ABI needs panic = \"unwind\"");
```

Полноту закрепи тестом в FFI-крейте. Он разбирает каждый `.rs` в `src/`
через `syn` (features `full` и `visit`), находит функции с ABI `"C"`,
`"C-unwind"`, `"system"`, `"system-unwind"` или `extern` без имени ABI, в
том числе в `impl`, и падает со списком имён, если тело не является одним
вызовом обёртки:

- обёртку тест узнаёт по пути с модулем (`guard::call`), а не по последнему
  имени: функция `run` найдётся в любом модуле;
- аргументы вызова — только параметры функции, замыкания и пути к функциям:
  остальные выражения вычисляются до `catch_unwind`.

Проверку тела вынеси в функцию над текстом исходника и покрой unit-тестами
на фрагменты с обёрткой и без неё. Каждую обёртку покрой тестом с
паникующим телом: обёртка возвращает код паники или записывает его в `ctx`,
а после паники в обёртке с handle следующий вызов получает код отравленного
handle.

**Не делай, когда:**

- функция объявлена в блоке `unsafe extern "C" { ... }`: это импорт из C
  или C++, её тела в Rust нет;
- обычная Rust-функция, которую вызывает только Rust.

**Почему:** паника, дошедшая до границы `extern "C"`, завершает процесс
abort-ом (с Rust 1.81): ошибка в одном вызове библиотеки роняет весь процесс
хоста. Lint-ы на `unwrap` и `panic!` не видят индексацию, переполнение при
`overflow-checks` и паники внутри зависимостей. См. [Rustonomicon, FFI and
unwinding](https://doc.rust-lang.org/nomicon/ffi.html#ffi-and-unwinding).

**Эталон:** `reference/ffi`: обёртки в `src/guard.rs`, экспорт и callback в
`src/abi.rs`, тест полноты в `tests/panic_guard.rs`.

## C-заголовок генерирует cbindgen

**Когда:** крейт экспортирует C ABI, и хост на C или C++ подключает его
заголовок: функции, `#[repr(C)]`-типы, константы кодов и типы callback-ов.

**Делай:** заголовок генерирует cbindgen из исходников крейта, сгенерированный
файл лежит в репозитории (`include/<имя>.h`). Рядом с `Cargo.toml` крейта
кладётся `templates/cbindgen.toml`, а проверки проекта (`templates/ci/check.sh`)
генерируют заголовок во временный файл и сравнивают с закоммиченным:

```sh
header=$(mktemp)
cbindgen --config cbindgen.toml --crate <package> --output "$header"
diff -u include/<имя>.h "$header"
```

`--verify` для этого не подходит: при расхождении он перезаписывает
заголовок, и повторный запуск проверки проходит. Версия cbindgen в CI
закреплена: формат вывода меняется между версиями. После изменения ABI
заголовок перегенерируется командой с `--output include/<имя>.h`, руками не
правится. Контракт функции пишется в её doc-комментарии
с `# Safety`, и cbindgen переносит его в заголовок. Nullable callback — это
`Option` внутри псевдонима:
`pub type ForEachEntry = Option<unsafe extern "C" fn(...) -> c_int>;`.
`Option` вокруг псевдонима cbindgen превращает в несуществующую структуру.

**Не делай, когда:** заголовок принадлежит другой стороне, например Rust
реализует плагин под API хоста. Тогда источник истины — их заголовок, и
Rust-объявления из него генерирует bindgen.

**Почему:** заголовок, написанный вручную, расходится с Rust без ошибки
сборки, и порядок полей или тип аргумента портит память. Проверки размера
числами с обеих сторон (`size_of` в Rust, `static_assert` в C) сверяют каждую
сторону с числом, а не друг с другом, и не видят сигнатуры функций и значения
констант.

**Эталон:** `reference/ffi/include/engine.h`, `reference/ffi/cbindgen.toml`;
шаг cbindgen в `.github/workflows/ci.yml`.
