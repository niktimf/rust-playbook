---
name: rust-unsafe
description: Use when writing or reviewing unsafe code, FFI, raw pointers, functions with a C ABI, or a Rust library called from C or C++.
---

# Rust unsafe

Когда `unsafe` допустим вообще и что проверять на FFI-границе до
разыменования, описывает карточка «Безопасная граница вместо собственного
`unsafe`» в `references/production-code.md` skill
rust-application-architecture. Отдельный крейт для `unsafe`, его таблицу
lint-ов и Miri в CI описывает раздел «Unsafe» skill rust-project-tooling.
Здесь собраны правила для кода, который уже живёт в таком крейте.

## Паника не выходит через C ABI

**Когда:** в крейте есть Rust-функция с ABI `extern "C"` и телом:

- экспорт с `#[unsafe(no_mangle)]`;
- callback, который передаётся в C или C++ указателем, даже без
  `no_mangle`;
- функция освобождения handle: в ней работает `Drop`.

**Делай:** тело каждой такой функции целиком выполняется внутри
`std::panic::catch_unwind`, через общую обёртку: одну для функций с handle,
одну на каждый тип `ctx` у callback-ов. Обёртка переводит панику в код
ошибки и помечает handle сломанным, после чего все вызовы с ним возвращают
ошибку. Callback без кода возврата записывает панику в свой `ctx`, а
Rust-функция, которая передала его хосту, после возврата переводит её в код
ошибки.

```rust
fn guard(engine: *mut Engine, body: impl FnOnce(&mut Engine) -> c_int) -> c_int {
    // SAFETY: the host passes a live handle from `engine_new` and never
    // uses one handle from two threads at once.
    let Some(engine) = (unsafe { engine.as_mut() }) else {
        return ERR_NULL;
    };
    if engine.poisoned {
        return ERR_POISONED;
    }
    panic::catch_unwind(AssertUnwindSafe(|| body(&mut *engine))).unwrap_or_else(|_| {
        engine.poisoned = true;
        ERR_PANIC
    })
}

fn guard_visit(ctx: *mut c_void, body: impl FnOnce(&mut Visit)) {
    // SAFETY: `ctx` is the `&mut Visit` that `scan_processes` passed to
    // `host_for_each_process`; it is alive and unaliased during the call.
    let Some(visit) = (unsafe { ctx.cast::<Visit>().as_mut() }) else {
        return;
    };
    if panic::catch_unwind(AssertUnwindSafe(|| body(&mut *visit))).is_err() {
        visit.panicked = true;
    }
}

unsafe extern "C" fn visit_process(ctx: *mut c_void, image_path: *const c_char) {
    guard_visit(ctx, |visit| visit.record(image_path));
}
```

Сообщение паники уходит в логирование проекта: panic hook ставится при
инициализации библиотеки, иначе текст попадает в stderr процесса хоста.
Сборка оставляет `panic = "unwind"`, он действует по умолчанию. Проверь
профили в `Cargo.toml` и флаги, которые передаёт система сборки (Corrosion,
`RUSTFLAGS`): при `abort` `catch_unwind` не ловит ничего.

Полноту закрепи тестом в FFI-крейте. Он разбирает каждый `.rs` в `src/`
через `syn` (features `full` и `visit`), находит функции с ABI `"C"` или
`"C-unwind"`, в том числе в `impl`, и падает со списком имён, если тело не
является одним вызовом обёртки. Проверку тела вынеси в функцию над текстом
исходника и покрой unit-тестами на фрагменты с обёрткой и без неё.

**Не делай, когда:**

- функция объявлена в блоке `unsafe extern "C" { ... }`: это импорт из C
  или C++, её тела в Rust нет;
- обычная Rust-функция, которую вызывает только Rust.

**Почему:** паника, дошедшая до границы `extern "C"`, завершает процесс
abort-ом; перевод в ошибку сохраняет процесс хоста. Lint-ы на `unwrap` и
`panic!` не видят индексацию, переполнение при `overflow-checks` и паники
внутри зависимостей. См. [Rustonomicon, FFI and unwinding](https://doc.rust-lang.org/nomicon/ffi.html#ffi-and-unwinding).

**Эталон:** решение автора (2026-11-03); в reference нет FFI-крейта, пример
выше — эталон.
