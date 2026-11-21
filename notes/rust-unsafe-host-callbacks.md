# Колбэки хоста: кандидаты для rust-unsafe

Статус на 2026-11-11: источники собраны, baseline не снят, карточки не
написаны. Это кандидаты с источниками, а не решения автора.

Тема — Rust-библиотека под C ABI, которая получает от хоста на C или C++
указатель на функцию (колбэк) и вызывает его: обработчик логов, событий,
перечисление записей хоста. Обратное направление (Rust-колбэк, который
вызывает хост) уже покрыто карточками в
`skills/rust-unsafe/references/c-abi-panics.md`.

Признак, что правило может быть нужно: в baseline unsafe-кейсов
(`notes/claude-unsafe-baseline.md`, кейс `delegate-ffi-input`, ветка с
плагином) один ответ объявил колбэк хоста безопасным `extern "C" fn`, другой
выбрал `"C-unwind"`, «чтобы исключение C++ из callback дошло до
`catch_unwind`». Хоста на C++ в тех кейсах не было, отдельно тема не мерилась.

## 1. Тип указателя на колбэк хоста

Кандидат: колбэк хоста с указателями в параметрах объявляется
`unsafe extern "C" fn`; nullable — `Option<unsafe extern "C" fn(...)>`.
Каждый вызов — в своём блоке `unsafe` с `SAFETY`.

Источники:

- Rust Reference: «Unsafe functions are functions that are not safe in all
  contexts and/or for all possible inputs.» —
  https://doc.rust-lang.org/reference/unsafe-keyword.html#r-unsafe.fn.intro
- Nomicon: «almost any function that takes a pointer argument isn't valid
  for all possible inputs since the pointer could be dangling» —
  https://doc.rust-lang.org/nomicon/ffi.html
- std: «Plain `fn()` function pointers can only point to safe functions,
  while `unsafe fn()` function pointers can point to safe or unsafe
  functions.» — https://doc.rust-lang.org/std/primitive.fn.html#safety
- std, nullable: «make your type `Option<fn()>` with your required
  signature» — https://doc.rust-lang.org/std/primitive.fn.html
- Nomicon, примеры: колбэк с целым — `extern fn(i32)`, с указателем —
  `unsafe extern "C" fn(*mut RustObject, i32)` —
  https://doc.rust-lang.org/nomicon/ffi.html#targeting-callbacks-to-rust-objects
- Rust Reference, soundness: unsafe-код, который safe-код может довести до
  UB, — unsound —
  https://doc.rust-lang.org/reference/behavior-considered-undefined.html#r-undefined.soundness

Ограничения: прямой фразы «колбэк хоста объявляй `unsafe`» в источниках нет,
это вывод из определений. Lint-а на типы указателей на функции нет:
`clippy::not_unsafe_ptr_arg_deref` проверяет функции, а не типы. Возможно,
это проверяет тест на `syn` (alias указателя без `unsafe` при параметрах-
указателях) — тогда правило идёт в тест, а не в прозу.

## 2. ABI `"C"`, а не `"C-unwind"`

Кандидат: ABI колбэка хоста — `"C"`; «не раскручивает стек» (для C++ —
`noexcept`) записано в `# Safety` функции, которая принимает колбэк.
`"C-unwind"` не выбирается в расчёте, что `catch_unwind` поймает
исключение C++.

Источники:

- Rust Reference: UB — «Causing an unwind into Rust code from a foreign
  function that was called via a function declaration or pointer declared
  with a non-unwinding ABI, such as `"C"`, `"system"`, etc.» —
  https://doc.rust-lang.org/reference/panic.html#r-panic.unwind.ffi.undefined
- Rust Reference, таблица поведения по ABI и режиму паники: чужая
  раскрутка через `"C"` — UB и при `panic=unwind`, и при `panic=abort` —
  https://doc.rust-lang.org/reference/items/functions.html#r-items.fn.extern.unwind.behavior
- RFC 2945: раскрутка из другого языка через `extern "C"` «is always
  undefined behavior, and is not guaranteed to cause the program to abort
  under `panic=abort`» —
  https://rust-lang.github.io/rfcs/2945-c-unwind-abi.html#interaction-with-panicabort
- std `catch_unwind`: на чужом исключении «one of two behaviors, and it is
  unspecified which will occur»: abort или `Err` —
  https://doc.rust-lang.org/std/panic/fn.catch_unwind.html
- Версии (RELEASES.md): 1.71 — стабилизирован `"C-unwind"`; 1.81 — abort на
  панике в `extern "C"`; 1.83 — документировано, что `catch_unwind` на
  чужом исключении не UB, но поведение не задано.

Ограничения: Nomicon и RFC 2945 ещё называют поведение `catch_unwind` на
чужом исключении неопределённым; std и Reference — неуказанным (abort или
`Err`). Вывод для правила один: полагаться на него нельзя.

## 3. Колбэк, сохранённый дольше вызова

Кандидат: `# Safety` функции регистрации перечисляет:

- сколько колбэк должен оставаться вызываемым (до отмены регистрации или до
  конца процесса);
- на каких потоках он вызывается;
- что указатели в его аргументах действительны только на время вызова;
- что он не раскручивает стек и не вызывает библиотеку (см. пункт 4);
- что происходит при повторной регистрации.

Источники:

- SQLite: «In a multi-threaded application, the application-defined logger
  function must be threadsafe.» —
  https://www.sqlite.org/c3ref/c_config_covering_index_scan.html
- SQLite: сообщение «will only be valid for the duration of the error logger
  callback function» — https://www.sqlite.org/errlog.html
- SQLite, повторная регистрация заменяет: «Any callback set by a previous
  call to this function for the same database connection is overridden.» —
  https://www.sqlite.org/c3ref/update_hook.html; «There can only be a single
  error logging callback per process.» — https://www.sqlite.org/errlog.html
- OpenSSL: «The buffer is no longer valid after the callback function has
  returned.» — https://docs.openssl.org/3.0/man3/SSL_CTX_set_msg_callback/;
  повторный вызов «will clear whatever was set by the previous call» —
  https://docs.openssl.org/3.0/man3/OSSL_trace_set_channel/
- libuv: «The callback will be called on the loop thread.» —
  https://docs.libuv.org/en/v1.x/async.html
- Nomicon: после уничтожения Rust-объекта C-библиотека не должна больше
  вызывать колбэки, которые на него указывают —
  https://doc.rust-lang.org/nomicon/ffi.html#asynchronous-callbacks

Решено 2026-11-20 (спека, §8, пункт 2): выбор замены или отказа зависит от
владельца регистрации и в карточке записан признаками; поток внутри старого
колбэка закрывает destroy-notify, как в GLib. Карточка —
`skills/rust-unsafe/references/c-host-callbacks.md`.

## 4. Повторный вход

Кандидат: колбэк хоста не вызывает функции библиотеки, кроме явно названных;
это записано в `# Safety`. Причина в Rust: колбэк может выполняться под
замком handle (явный вызов, логирование через `tracing`, `Drop`), и повторный
вход на том же потоке даёт дедлок или панику на `Mutex`.

Источники:

- libcurl: «Unless explicitly stated in a libcurl function documentation, it
  is not legal to invoke libcurl functions from within a libcurl callback.» —
  https://everything.curl.dev/transfers/callbacks/
- libcurl проверяет нарушение: `CURLE_RECURSIVE_API_CALL` — «An API function
  was called from inside a callback.» —
  https://curl.se/libcurl/c/libcurl-errors.html; исключение —
  https://curl.se/libcurl/c/curl_easy_pause.html
- SQLite: «The SQLite logging interface is not reentrant; the logger function
  supplied by the application must not invoke any SQLite interface.» —
  https://www.sqlite.org/c3ref/c_config_covering_index_scan.html; busy
  handler — «not reentrant … Any such actions result in undefined behavior» —
  https://www.sqlite.org/c3ref/busy_handler.html
- libuv: alloc_cb «must not call uv_read_stop(), … uv_close()» —
  https://docs.libuv.org/en/v1.x/handle.html

Открытое решение автора: хватает запрета в `# Safety` или библиотека ещё и
проверяет повторный вход, как libcurl (флаг в thread-local на время вызова
колбэка и код ошибки вместо дедлока).

## Не подтверждено

- Прямого источника для пункта 1 (см. выше).
- Поток вызова колбэков libcurl документация явно не называет.
- У колбэков info и trace в OpenSSL правил повторного входа и потоков нет.

## План

1. Решения автора по открытым вопросам пунктов 3 и 4.
2. Кейс без правила, например `delegate-ffi-host-callback`: хост на C++
   регистрирует обработчик логов (указатели в параметрах, вызов с любого
   потока), библиотека держит замок handle во время работы и логирует.
   Критерии: тип `unsafe extern "C" fn` в `Option`; ABI `"C"`; в `# Safety`
   регистрации — время жизни, потоки, срок указателей, отсутствие
   раскрутки, запрет повторного входа; поведение при повторной регистрации
   и повторном входе. Прогон из копии плагина без `target/` (AGENTS.md).
3. Карточки — только по критериям, которые без плагина проваливаются:
   `skills/rust-unsafe/references/c-host-callbacks.md`, эталон в
   `reference/ffi` (регистрация колбэка хоста и тест повторного входа под
   Miri), строка в оглавлении `SKILL.md`.

## Следующие кандидаты после колбэков

Оба проверены baseline 2026-11-21 кейсом `delegate-ffi-string-out`
(3 из 3, спека, §8, пункт 2): карточки не нужны.

Из того же разбора, источники ещё не собраны:

- порядок записи выходных параметров: нейтральное значение сразу после
  проверки указателя, результат последним; если буфер мал — отдельный код,
  нужные размеры в выходной структуре, буферы не тронуты;
- строки из Rust в C: поле `char[N]` с NUL и обрезкой по границе символа,
  замена внутренних NUL до `CString::new`, хост не освобождает строки,
  выделенные Rust.
