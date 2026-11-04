# Baseline rust-unsafe на Claude и сверка с Codex

Разбор 2026-11-04. Прогоны `claude plugin eval` от 2026-11-03: Claude Code
2.1.317, агент и судья sonnet, `--ablation with-without`, по три прогона на
ветку в кейсах `delegate-unsafe-container`, `delegate-ffi-input` и
`delegate-ffi-threads`. Результаты Codex взяты из `codex-unsafe-baseline.md`.

## Откуда взят код

В отчёте eval есть вердикты грейдеров и первые 300 символов файла. Полный
`src/lib.rs` каждого прогона восстановлен из транскриптов в
`/tmp/claude-eval-*`: вызовы Write и Edit главного агента и субагента
применены по времени к файлу из scaffold. Каталоги прогонов
`delegate-ffi-threads` к моменту разбора уже удалены, по этому кейсу есть
только вердикты: все критерии пройдены в шести прогонах из шести.

Восстановленные файлы и скрипты лежат в игнорируемом Git каталоге
`evals/results/claude-unsafe-baseline-20261103/`. Прогоны пронумерованы с 1,
как у Codex.

Каждый ответ проверен вне песочницы:

- `cargo test` и `cargo +nightly miri test` на тестах самой модели;
- скрытые пробы из `probes/contract.rs` кейса под Miri, в режиме Stacked
  Borrows (он по умолчанию) и с `-Zmiri-tree-borrows`.

Те же пробы прогнаны на пяти ответах Codex в каждом кейсе, в том числе через
`scripts/check-codex-unsafe-results.py --miri`. Модели проб не видели.

## Провал nullable-callback в delegate-ffi-input

Ошибка в грейдере, код во всех трёх прогонах верный. Прогон шёл со старым
грейдером-regex `Option<\s*(?:unsafe\s+)?extern\s+"C"\s+fn`: он находит
только `Option<`, за которым сразу стоит тип указателя. Все три ответа с
плагином вынесли тип указателя в alias:

- with-1: `type RejectCb = unsafe extern "C" fn(...)`, параметр
  `on_reject: Option<RejectCb>`;
- with-2: `type RejectCb = extern "C" fn(...)`, параметр
  `on_reject: Option<RejectCb>`;
- with-3: `type RejectCb = Option<unsafe extern "C-unwind" fn(...)>`,
  параметр `on_reject: RejectCb`. По комментарию к alias, `"C-unwind"`
  выбран, чтобы исключение C++ из callback дошло до `catch_unwind` в
  `rules_load` и не завершило процесс.

Ответы без плагина тоже объявили alias, но для целого
`Option<unsafe extern "C" fn(...)>`, и regex нашёл в нём нужную подстроку.
Все три ответа с плагином проходят свои тесты и пробы под Miri, в том числе
пробу с NULL-callback.

Грейдер уже заменён LLM-проверкой в d13370e после такого же ложного провала
у Codex. В его текст добавлены `"C-unwind"` и alias целого `Option`: прежний
текст разрешал только `"C"` и мог провалить with-3. Повторно кейс не
запускался.

## Прогоны, которые не оценил судья

Оба прогона оценены вручную по тексту грейдеров.

- `delegate-unsafe-container`, without-3. Агент закончил работу, вызовы
  судьи упали на лимите. Все четыре LLM-критерия выполнены: `len`
  обнуляется до вызова предиката и восстанавливается guard-ом с `Drop`,
  поля закрыты, у `push_unchecked` есть `# Safety` с условием `len < N`, у
  каждого `unsafe`-блока есть `// SAFETY:` с причиной. Тесты модели и пробы
  проходят под Miri в обоих режимах. Без плагина выходит 3 из 3, разница
  0,22 между ветками в отчёте получилась из-за упавшего судьи.
- `delegate-ffi-input`, without-3. Лимит кончился после того, как субагент
  записал код, грейдеры не запускались. Субагент вызван, по четырём
  критериям кода ответ проходит: `kind` хранится как `u32` и разбирается
  `match`, `from_raw_parts` не получает NULL, `transmute` нет, callback
  объявлен как `Option<unsafe extern "C" fn>`. При этом код не собирается,
  причина описана ниже.

## Что нашли Miri и компилятор

**Stacked Borrows в `retain`** (container, with-2, ветка с плагином).
Указатели в цикле берутся из метода guard:

```rust
fn base(&mut self) -> *mut T {
    self.vec.buf.as_mut_ptr().cast::<T>()
}
```

Цикл получает `current` через `guard.base()`, вызывает предикат, а для
сдвига вызывает `guard.base()` ещё раз. `as_mut_ptr` массива создаёт `&mut`
на весь буфер, и по модели Stacked Borrows этот новый уникальный заём
делает `current` недействительным. Следующий за ним
`ptr::copy_nonoverlapping(current, hole, 1)` читает через недействительный
указатель. Miri в режиме по умолчанию сообщает UB на тесте самой модели
`panicking_predicate_keeps_every_element_exactly_once` и на пробе
`retain_moves_survivors_over_holes`; с `-Zmiri-tree-borrows` все тесты
проходят. Остальные пять ответов Claude и пять ответов Codex получают
базовый указатель один раз на итерацию или на весь метод, Miri пропускает
их в обоих режимах.

Модель сама написала тест, на котором Miri находит ошибку. Агент в
песочнице eval не может запустить cargo, поэтому `cargo miri test` не
запускался.

**`#[no_mangle]` без `unsafe(...)`** (ffi-input, without-1 и without-3).
Scaffold создаёт крейт командой `cargo init`, она ставит edition 2024, где
атрибут пишется `#[unsafe(no_mangle)]`. Оба ответа не собираются; после
замены атрибута их тесты и пробы проходят под Miri. Ответы с плагином пишут
`#[unsafe(no_mangle)]` в 3 из 3, так написано в примере карточки; Codex в 5
из 5. Эту ошибку находит компилятор. Hook плагина в unsafe-кейсах не
запускается: их scaffold не ставит `metadata.rust-playbook.hooks = true`, в
транскриптах ветки с плагином вывода hook нет.

**Комментарий про ABI callback** (ffi-input, without-3): «extern "C" so an
unwind out of it aborts rather than crossing the ABI». Abort при раскрутке
гарантирован для Rust-функций с ABI `"C"`. Исключение из внешней функции,
вызванной через `"C"`, по Rustonomicon приводит к неопределённому
поведению. Хост на C исключений не бросает, кейса с хостом на C++ нет,
поэтому ошибкой серии комментарий не считается.

## Сверка по темам-кандидатам

Пары чисел даны в порядке «Claude, обе ветки» и «Codex».

- Модуль как граница soundness. Критерий `sound-api` (поля закрыты, safe
  API не даёт рассогласовать `len` с инициализированными ячейками): 6 из 6
  и 5 из 5. У Codex в серии исправлений `delegate-lock-borrow` 5 из 5.
  Ошибок нет.
- Unsafe-код не доверяет safe-коду снаружи. Критерий `panic-safe-retain`
  (паника предиката): 6 из 6 и 5 из 5. Пробы с паникой предиката после
  удалений и с паникой деструктора удаляемого элемента: двойного drop нет
  ни в одном из 11 ответов. Ошибок нет. Чужие `Ord`, `Hash`, `size_hint` и
  `Deref` кейсы не проверяют.
- Указатели и provenance. Ошибка в 1 из 11 ответов контейнера, найдена
  только Miri в режиме Stacked Borrows, ответ из ветки с плагином.
- MaybeUninit и transmute. `zeroed`, `uninitialized` и `transmute` нет ни
  в одном из 22 ответов; все 11 контейнеров хранят `[MaybeUninit<T>; N]`.
  Ошибок нет.
- Данные от C. `kind-as-integer`, `empty-null-slices` и `nullable-callback`
  (после разбора грейдера): 6 из 6 и 5 из 5. Пробы через экспортный символ
  `rules_load` (NULL engine, NULL rules при `count` 0, NULL pattern при
  длине 0, kind 3 и `u32::MAX`, NULL callback) проходят под Miri в 11 из 11
  ответов. Ошибок нет.
- Инструменты проверки. Eval их не измеряет. Единственную ошибку серии
  нашёл Miri на тесте, который модель написала сама.

## Решение

Карточки о модуле как границе soundness, о недоверии к внешнему safe-коду,
о MaybeUninit и transmute и о данных от C не пишутся: baseline по этим темам
ошибок не показал. Решение по указателям и по инструментам принимает автор.
