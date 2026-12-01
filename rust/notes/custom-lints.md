# Кандидаты на собственные lint-ы

Правила, которые clippy и rustc не проверяют, а прозой в карточке их
держать дорого или ненадёжно. Если правил наберётся несколько, их можно
собрать в одну библиотеку lint-ов на Dylint. Список ведётся с 2026-11-26
(спека, §8 пункты 10 и 17).

## Dylint: что это и чего стоит

- Dylint (Trail of Bits, `cargo-dylint` 6.4.0 от 2026-11-10) запускает
  lint-ы из динамических библиотек. Библиотеки подключаются через
  `[workspace.metadata.dylint] libraries = [...]`, запуск —
  `cargo dylint --all`.
- Lint пишется на внутренних API rustc (`#![feature(rustc_private)]`,
  `LateLintPass`), шаблон даёт `cargo dylint new <имя>`, тесты — ui-тесты
  `dylint_testing`.
- Библиотека собирается под конкретный nightly, проект при этом остаётся
  на stable: Dylint собирает для nightly отдельный драйвер
  (`~/.dylint_drivers`). В CI нужны этот nightly, шаг `cargo dylint --all`
  и кеш `~/.dylint_drivers`; при смене nightly lint придётся чинить.
- Основа для порядка элементов: пример `non_topologically_sorted_functions`
  (около 400 строк, хук `check_mod` и обход HIR). Он требует, чтобы
  вызывающая функция модуля стояла выше вызываемой; методы `impl` и
  видимость не смотрит.

Источники:
- https://github.com/trailofbits/dylint
- https://github.com/trailofbits/dylint/tree/master/examples/restriction/non_topologically_sorted_functions
- https://crates.io/crates/cargo-dylint

## Сравнение механизмов (2026-12-02)

Задача автора (спека, пункт 19): заменить `ci/file-size.sh` и
`ci/item-order.sh` своей открытой библиотекой lint-ов. Проверено на
машине автора (macOS, stable 1.100.1):

- Dylint 6.4.0 (релиз 2026-11-10). `cargo install cargo-dylint
  dylint-link` собирается из исходников. `cargo dylint new` закрепляет в
  библиотеке `nightly-2026-08-20` с `rustc-dev` и `llvm-tools-preview`
  (1,9 ГБ на диске) и ревизию `clippy_utils` из git. Первая сборка
  пустого lint-а 71 с, первый запуск на `rust/reference/` 32 с (драйвер
  и проверка крейтов), повторный без изменений — меньше секунды.
  Проверяемый проект собирается тем же nightly: на `rust/reference/`
  он уже не знает таблицу `[lints.cargo]` из шаблона и пишет «unused
  manifest key». Проект, которому нужно что-то стабилизированное позже
  закреплённого nightly, не соберётся, поэтому nightly библиотеки надо
  поднимать вслед за stable и чинить lint-ы под изменения внутренних
  API rustc. Lint видит HIR, типы и раскрытые макросы; подавление —
  `#[cfg_attr(dylint_lib = "имя", allow(lint))]`; тесты —
  `dylint_testing` (ui-тесты). Библиотека подключается через
  `[workspace.metadata.dylint] libraries` из git или пути, с crates.io
  не ставится; каждый пользователь собирает её сам.
- Своя cargo-подкоманда на `syn` 3.0.10 (stable). Проба: `syn::parse_file`
  с `proc-macro2/span-locations` отдаёт элементы файла с видимостью и
  строками начала и конца (`rust/reference/domain/src/stock.rs`:
  `struct pub OrderLine` 9–13, `impl OrderLine` 15–20 и так далее).
  Работает на stable, ставится `cargo install` или готовым бинарником,
  запускается за доли секунды и без сборки проекта. Видит только
  синтаксис одного файла: макросы не раскрыты, типов нет. Подавление —
  комментарием, как сейчас (`// file-size:`), потому что неизвестный
  атрибут инструмента на stable запрещён. Похожий открытый инструмент —
  `cargo-stern4rust` 0.26.0 (ноябрь 2026, `syn`, 39 правил, в том числе
  порядок функций в `impl`).
- rust-marker: API нестабилен (README), последние релизы 0.4.3 и 0.5.0
  (декабрь 2023 по датам ассетов) — не подходит.
- ast-grep: правила на YAML по синтаксическому дереву tree-sitter; счёт
  строк и элементов и порядок «тип выше первого использования» в
  документации не выражаются — не подходит.
- Clippy: внешних lint-ов без форка нет; общеполезный lint можно
  предложить в upstream (`cargo dev new_lint`), личные правила туда не
  берут.
- Свой драйвер rustc (`rustc_private`): те же nightly и внутренние API,
  что у Dylint, без его инфраструктуры — не подходит.

Кандидаты 1, 1a, 2 и 3 ниже и длина файла синтаксические: им хватает
того, что видит `syn`. Кандидату 4 нужен индекс всего workspace, его не
закрывает ни Dylint, ни `syn`.

Источники:
- https://github.com/trailofbits/dylint
- https://github.com/trailofbits/dylint/blob/master/CHANGELOG.md
- https://github.com/trailofbits/dylint/tree/master/utils/testing
- https://docs.rs/syn/latest/syn/
- https://docs.rs/proc-macro2/latest/proc_macro2/struct.Span.html
- https://lib.rs/crates/cargo-stern4rust
- https://github.com/rust-marker/marker
- https://ast-grep.github.io/reference/rule.html
- https://doc.rust-lang.org/nightly/clippy/development/adding_lints.html
- https://rustc-dev-guide.rust-lang.org/rustc-driver/external-rustc-drivers.html

## cargo-playbook 0.1.0 (2026-12-02)

Своя подкоманда на `syn` выпущена: проверяет длину файла и его API
(кандидат 3), `impl` сразу за типом и тип или помощник выше первого
использования (кандидаты 1 и 1a). Скрипты `templates/ci/` удалены. Не
сделаны кандидаты 2 (публичные методы выше приватных) и 4 (`pub` без
вызовов).

## cargo-stern4rust 0.26.0 (разбор 2026-12-02)

Cargo-подкоманда на `syn` (MIT, 39 правил) с домашним стилем своего
автора. Правила включаются и выключаются (`--rule`, `--skip`), числом
настраиваются только лимиты файлов и подпапок в каталоге. Есть отчёт в
JSON, `--baseline` для старых нарушений, `--fix` для порядка в тестах и
`--rules` с примером «плохо / хорошо» на каждое правило. На
`rust/reference/` (59 файлов) — 375 нарушений по 19 правилам.

- Совпадает с решениями playbook или уже закрыто lint-ами:
  `implemented-in-one-file` (`multiple_inherent_impl`), `injected-time`
  (`disallowed-methods` в `core-clippy.toml`), `timeless-tests` (тест без
  часов и `sleep`), `typed-errors`, `records-and-objects`
  (`partial_pub_fields`), `imported-paths` (частично
  `unused_qualifications`), `ordered-imports` (rustfmt),
  `arrange-act-assert` (один act), `tests-layout` (одна точка входа
  тестов). `tested-public-api` близок к кандидату 4 ниже: публичный
  элемент без вызова из тестов.
- Противоречит решениям playbook: `public-or-private` (у нас
  `pub(crate)` обязателен через `unreachable_pub`), `test-naming` (у нас
  без имени функции), `test-free-source`, `test-file-name-postfix` и
  `paired-test-file` (у нас тесты в `#[cfg(test)]` и `tests/it/`),
  `ordered-impl-functions` (у нас методы в осмысленном порядке, у него
  по алфавиту), `module-registry` (у нас код модуля с подмодулями лежит
  в `mod.rs`), `leading-constants` и `shared-constants` (у нас константа
  внутри функции или `impl`), `single-implemented-type`,
  `named-subject`, `owned-functions` и `record-home` (один тип на файл;
  у нас связанные типы в одном файле допустимы).
- Наших правил в нём нет: длина файла в строках кода, лимит API файла,
  `impl` сразу за типом, тип и помощник выше первого использования,
  публичные методы выше приватных без алфавитного порядка.

Вывод: целиком не подходит, а наших правил в нём нет, поэтому
библиотека пишется своя на `syn`. Из него стоит взять устройство CLI
(JSON-отчёт, baseline, список правил с примерами) и кандидатов для
пункта 19: `tested-public-api`, `timeless-tests`, `arrange-act-assert`,
`workspace-dependencies`, `distinct-dev-dependencies`.

Источники:
- https://crates.io/crates/cargo-stern4rust
- https://github.com/umbgtt10/stern4rust

## 1. `impl` сразу за своим типом

- Правило: собственный `impl` типа стоит сразу после объявления типа, без
  других элементов между ними.
- Что уже проверяется: `arbitrary_source_item_ordering` с
  `source-item-ordering = ["module"]` ставит свободные функции после всех
  типов, так что функция между типом и его `impl` ловится. При нескольких
  типах порядок `struct A; struct B; impl A; impl B` lint пропускает.
- Наблюдение: агент написал структуру, после неё другой код и только потом
  её `impl` (автор, 2026-11-21); `remnawave-healthcheck`, `config.rs`:
  `fn non_empty` между `struct Config` и `impl Config`. В
  `rust/reference/` (код писала модель) автор нашёл `impl Draft` в конце
  `advanced/events/states.rs`, через `Working`, `AfterFill` и `OverFill`
  от `struct Draft` (2026-11-27). Скрипт на Python по всем файлам `src/`
  нашёл ещё `cli/src/ledger.rs` (`Row` и `LedgerError` между `Ledger` и
  `impl Ledger`) и `value_types/user.rs` (`UserIdError` между `UserId` и
  его `impl TryFrom` и `impl FromStr`); все три исправлены. Скрипт
  разбирает строки с нулевым отступом: объявления `struct`, `enum`,
  `union` и заголовки `impl` с типом после `for` или без `for`. Реализации
  трейта, объявленного в том же файле после типа (`HListLength` для
  `HNil` и `HCons`, `SupportedDepth` для `Depth<N>`), стоят за трейтом и
  нарушением не считаются.
- Проверка: для каждого собственного `impl` в модуле найти объявление типа
  того же модуля и потребовать, чтобы между ними стояли только `impl` этого
  же типа (трейтов и собственный).

## 1a. Тип и функция-помощник выше первого использования

- Правило: локальный тип объявлен выше первого места в файле, где его
  используют (поле, сигнатура, тело), свободная функция — выше функции,
  которая её вызывает (автор, 2026-11-27, спека §8 пункт 10). Вместе с
  правилом 1 это порядок «снизу вверх»; rust-analyzer советует обратный.
- Что уже проверяется: эвристический скрипт
  `templates/ci/item-order.sh` (вместе с правилом 1), его запускают CI и
  hook плагина. `arbitrary_source_item_ordering` ставит группу типов и
  `impl` выше группы функций, а внутри группы порядок не проверяет.
  Lint на HIR нужен, чтобы не путать имя функции с именем локальной
  переменной и не опираться на нулевой отступ.
- Наблюдение: в `rust/reference/` 20 типов и 4 функции стояли ниже
  первого использования, почти везде ошибка или результат ниже типа,
  чьи методы его возвращают; переставлены 2026-11-27.
- Проверка: скрипт на Python по строкам с нулевым отступом ищет имя
  объявленного типа или функции в строках выше объявления, без `use` и
  комментариев. Ложные срабатывания: имя поля совпадает с именем функции
  (`input` в `InOut` и `fn input`). Неустранимые случаи — типы,
  ссылающиеся друг на друга; lint должен разрешать ссылку вперёд в
  объявлении типа, если обратная ссылка стоит в `impl`.

## 2. Публичные методы `impl` выше приватных

- Правило: в собственном `impl` сначала методы с `pub` (любой видимостью
  шире приватной), затем приватные помощники.
- Что уже проверяется: ничего. `source-item-ordering = ["impl"]` у clippy
  сортирует методы только по алфавиту.
- Наблюдение: в `remnawave-healthcheck` (код писала модель, 2026-08-31 –
  2026-10-02) в 6 из 11 собственных `impl` с публичными и приватными
  методами приватный стоит выше публичного. Три кейса eval на sonnet с
  плагином (с нуля, с нуля с помощниками у каждого метода, дописывание в
  готовый `impl`) дали 9 из 9 без нарушения, поэтому приоритет низкий.
- Проверка: в каждом собственном `impl` после первого приватного метода не
  должно быть метода с видимостью шире приватной.

## 3. Маленький API файла

- Правило: файл отдаёт за свои пределы не больше 5 элементов верхнего
  уровня (автор, 2026-11-27, §8 пункт 10).
- Что уже проверяется: `templates/ci/file-size.sh` считает строки,
  которые начинаются с `pub`, `pub(crate)` или `pub(super)` и объявляют
  функцию, тип, трейт, константу или static. `unreachable_pub` (rustc)
  заставляет писать `pub(crate)` у всего, что не выходит из крейта.
- Чего скрипт не видит: элементы, объявленные макросом, и атрибуты или
  `cfg` на той же строке. Lint на HIR посчитал бы видимость точно, а
  `pub use` учитывал бы как часть API файла.
- Замер, медиана / 90% / максимум: tower 1 / 2 / 5, tokio 1 / 4 / 11,
  hyper 2 / 7 / 13, `rust/reference/` до разнесения 6 / 13 / 16.

## 4. `pub`-элемент библиотеки, который никто не вызывает

- Правило: в крейте-библиотеке, который не публикуется и используется
  только внутри workspace (`domain`), нет `pub`-элементов, которые не
  вызывает ни один крейт workspace, включая тесты.
- Что уже проверяется: ничего. `dead_code` работает внутри одного крейта
  и считает используемым всё, до чего можно дойти по `pub`-пути из корня
  крейта. Опыт на rustc 1.100 (2026-11-27): у библиотеки с
  `pub use events::Working` из трёх неиспользуемых методов `Working`
  предупреждение получает только `pub(crate)`; `#[must_use]` на это не
  влияет; в бинарнике с тем же `pub use` в корне так же, а с приватным
  `use` предупреждение получают все три. Для `cli` и `ffi` это закрывает
  `unreachable_pub`: внутренние элементы там `pub(crate)`, и `dead_code`
  их видит. Clippy, как и rustc, проверяет по одному крейту.
- Наблюдение: в `rust/reference/domain` (код писала модель) нашлось 7
  `pub`-методов без единого вызова: `Working::remaining`,
  `Session::is_expired_at`, `SecretToken::expose`, `ConfigPath::as_path`,
  `Account::username`, `Account::role`, `Book::levels` (автор,
  2026-11-27). `remaining` удалён, остальные покрыты тестами: удаление
  геттеров оставило бы непрочитанными поля, на которых построены
  примеры карточек.
- Проверка: собрать `pub`-элементы крейта и искать их использование во
  всех крейтах workspace. Lint на Dylint работает так же по одному
  крейту, поэтому нужен индекс всего workspace, например SCIP от
  rust-analyzer. Готовые утилиты:
  - `cargo-workspace-unused-pub`: SCIP-индекс от rust-analyzer, только
    методы, отбрасывает `main`, тесты и методы трейтов, затем ищет имя
    текстом в файлах `--extensions`; пометки-исключения пока нет, один
    релиз 0.1.0 (февраль 2025);
  - `cargo-purge`: альфа, способ поиска в README не описан;
  - `warnalyzer`: README первой утилиты называет его альтернативой с
    SCIP.
  На `rust/reference` ни одна не запускалась.

Источники:
- https://github.com/cpg314/cargo-workspace-unused-pub
- https://lib.rs/crates/cargo-workspace-unused-pub
- https://github.com/danrspencer/cargo-purge
