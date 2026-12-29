# C-заголовок

## C-заголовок генерирует cbindgen

**Когда:** крейт экспортирует C ABI, и хост на C или C++ подключает его
заголовок: функции, `#[repr(C)]`-типы, константы кодов и типы callback-ов.

**Делай:** заголовок генерирует cbindgen из исходников крейта, сгенерированный
файл лежит в репозитории (`include/<имя>.h`). Рядом с `Cargo.toml` крейта
кладётся [`templates/cbindgen.toml`](../../../templates/cbindgen.toml), а
проверки проекта ([`templates/ci/check.sh`](../../../templates/ci/check.sh))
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
правится. Контракт функции пишется в её doc-комментарии с `# Safety`, и
cbindgen переносит его в заголовок. Nullable callback — это `Option` внутри
псевдонима: `pub type ForEachEntry = Option<unsafe extern "C" fn(...) -> c_int>;`.
`Option` вокруг псевдонима cbindgen превращает в несуществующую структуру.

**Не делай, когда:** заголовок принадлежит другой стороне, например Rust
реализует плагин под API хоста. Тогда источник истины — их заголовок, и
Rust-объявления из него генерирует bindgen.

**Почему:** заголовок, написанный вручную, расходится с Rust без ошибки
сборки, и порядок полей или тип аргумента портит память. Проверки размера
числами с обеих сторон (`size_of` в Rust, `static_assert` в C) сверяют каждую
сторону с числом, а не друг с другом, и не видят сигнатуры функций и значения
констант.

**Эталон:**
[`reference/ffi/include/engine.h`](../../../reference/ffi/include/engine.h),
[`reference/ffi/cbindgen.toml`](../../../reference/ffi/cbindgen.toml).

## Привязки к чужому C-заголовку

**Когда:** крейт вызывает функции C-библиотеки по её заголовку (`.h`).

**Делай:** привязки генерирует bindgen-cli из заголовка закреплённой
версии библиотеки, файл лежит в репозитории (`src/bindings.rs`), а
проверки проекта генерируют его во временный файл и сравнивают, как
заголовок в карточке выше. Версия bindgen-cli в CI закреплена. Шагу сверки
и перегенерации нужен libclang, обычной сборке крейта нет.

```sh
bindings=$(mktemp)
bindgen include/<имя>.h \
    --allowlist-function '<Префикс>_.*' --allowlist-var '<ПРЕФИКС>_.*' \
    --rustfmt-configuration-file "$PWD/rustfmt.toml" \
    --raw-line '// cargo-playbook(file-api): bindgen output, one item per C declaration' \
    --raw-line '// cargo-playbook(file-size): bindgen output of the whole header' \
    --raw-line '// cargo-playbook(item-order): bindgen keeps the order of the header' \
    --output "$bindings"
diff -u src/bindings.rs "$bindings"
```

- `--allowlist-*` оставляет нужные функции и константы и типы, которые
  они используют;
- `--rustfmt-configuration-file`: без него bindgen форматирует не по
  `rustfmt.toml` проекта, и не проходит `cargo fmt --check`, а после
  `cargo fmt` не проходит сверка;
- `--raw-line` ставит пометки `cargo-playbook`: привязки больше лимитов на
  строки и видимые элементы, а их порядок задаёт заголовок.

Lint-ы шаблона на этот файл разреши одним атрибутом на объявлении
модуля, сам файл не правится:

```rust
#[allow(
    unsafe_code,
    dead_code,
    non_upper_case_globals,
    unreachable_pub,
    clippy::allow_attributes_without_reason,
    clippy::arbitrary_source_item_ordering,
    reason = "bindgen output of include/<имя>.h, regenerated, not edited"
)]
mod bindings;
```

На другом заголовке к списку могут добавиться `non_camel_case_types` и
`non_snake_case`. Проверки размеров bindgen пишет константами: файл,
сгенерированный под одну цель, не собирается на цели, где у структуры
другой размер или выравнивание. Для таких целей генерируй файл на цель
(`bindgen ... -- --target=<цель>`).

**Не делай, когда:**

- библиотеку даёт система (pkg-config), и её версия на машинах сборки
  разная: привязки генерирует `build.rs` в `OUT_DIR`, как в руководстве
  bindgen, и libclang нужен на каждой машине сборки;
- заголовок на C++ с классами и шаблонами: bindgen переводит их не
  полностью, бери `cxx`.

**Почему:** файл в репозитории не требует libclang при каждой сборке, а
при обновлении библиотеки diff показывает, что изменилось в её API.
Сверка в CI ловит ручную правку и забытую перегенерацию.

**Эталон:** в reference нет крейта, который импортирует C-библиотеку.
