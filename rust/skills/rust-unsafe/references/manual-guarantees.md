# Обещания, которые компилятор не проверяет

## Ручные `Send` и `Sync`

**Когда:** ты пишешь `unsafe impl Send` или `unsafe impl Sync` для типа с
параметром (`Ring<T>`).

**Делай:** поставь в `impl` условие на `T` и проверь его двумя примерами в
документации типа: первый собирается, второй обязан не собраться.

```rust
/// ```
/// fn send<T: Send>() {}
/// send::<ring::Ring<u8>>();
/// ```
///
/// ```compile_fail
/// fn send<T: Send>() {}
/// send::<ring::Ring<std::rc::Rc<u8>>>();
/// ```
pub struct Ring<T> {
    slots: NonNull<T>,
}

// SAFETY: the ring owns its elements and moves together with them.
unsafe impl<T: Send> Send for Ring<T> {}
```

Во втором примере бери тип, который нарушает именно это условие: `Rc<u8>` для
`T: Send`, `Cell<u8>` для `T: Sync`. Первый пример обязателен: `compile_fail`
засчитывает любую ошибку, в том числе опечатку в имени и закрытый тип.
`cargo nextest run` примеры из документации не запускает, для них в CI нужен
`cargo test --doc`.

Непубличный тип примеру недоступен. Его проверяй в модуле тестов макросами
crate `static_assertions`: `assert_impl_all!(Ring<u8>: Send)` и
`assert_not_impl_any!(Ring<Rc<u8>>: Send)`.

**Не делай, когда:** у типа нет параметров, например это обёртка над указателем
из C. Условия на `T` там нет, хватает `SAFETY`.

**Почему:** `unsafe impl<T> Send for Ring<T>` без условия собирается и проходит
тесты, но safe-код может передать `Rc` в другой поток и испортить счётчик
ссылок. clippy (`non_send_fields_in_send_ty`) сообщает об этом, если поле хранит
сам `T`, и молчит, если `T` стоит за указателем.

**Эталон:** в reference нет такого типа с параметром; без параметра —
`LogSink` в
[`reference/ffi/src/engine.rs`](../../../reference/ffi/src/engine.rs).

## Поле незаполненной структуры

**Когда:** структура лежит в `MaybeUninit` или в сырой памяти, и ты заполняешь
её по одному полю.

**Делай:** адрес поля бери через `&raw mut`, значение клади через `write`:

```rust
let mut slot = MaybeUninit::<Session>::uninit();
let session = slot.as_mut_ptr();
// SAFETY: `session` points to the whole `slot`.
let ready = unsafe { &raw mut (*session).ready };
// SAFETY: the field lies inside `slot`, and only this code uses it.
unsafe { ready.write(true) };
```

`assume_init` вызывай, когда записаны все поля. Тесты такого кода запускай под
Miri с `MIRIFLAGS=-Zmiri-recursive-validation`: без этого флага (он
экспериментальный) Miri не замечает ссылку на незаполненное поле.

**Не делай, когда:** все значения полей уже есть. Тогда собери структуру
обычным литералом и запиши целиком:
`slot.write(Session { name, ready })`.

**Почему:** `&mut (*session).ready` создаёт ссылку на `bool`, которого в памяти
ещё нет, и документация std называет это UB. Присваивание
`(*session).name = name` сначала вызывает `drop` для старого значения поля, а
его там тоже нет.

**Эталон:** в reference нет структуры, которую заполняют по полям.

## Чужая реализация trait-а в `unsafe`-коде

**Когда:** безопасность `unsafe`-кода с параметром типа зависит от ответа
safe-метода, который пишет вызывающий: `Ord`, `Eq`, `Hash`,
`ExactSizeIterator::len`, `Iterator::size_hint`, переданное замыкание.

**Делай:** считай, что ответ может быть неверным. Используй его как подсказку, а
то, на что опирается `unsafe`, посчитай или проверь сам:

```rust
let mut out = Vec::with_capacity(items.len());
let mut written = 0;
for (slot, item) in out.spare_capacity_mut().iter_mut().zip(items) {
    slot.write(item);
    written += 1;
}
// SAFETY: the loop has filled the first `written` slots.
unsafe { out.set_len(written) };
```

Добавь тест под Miri с реализацией, которая отвечает неверно: `len` возвращает
4, а итератор отдаёт два элемента. С `set_len(items.len())` вместо
`written` этот тест находит чтение незаполненной памяти.

**Не делай, когда:** trait объявлен `unsafe`: за правильный ответ отвечает автор
реализации; либо тип конкретный, из std или выбранной тобой зависимости
(`usize`, `Vec<u8>`).

**Почему:** неверный `Ord` или `len` можно написать без единого `unsafe`, а UB
случится в твоём крейте. Документация `Ord`, `Eq`, `Hash` и
`ExactSizeIterator` запрещает `unsafe`-коду полагаться на их правильность.

**Эталон:** в reference нет `unsafe`-кода с чужим trait-ом.
