# Раскладка skills без повторов — дизайн

Историческая спека. Пути в примерах отражают раскладку на 2026-11-13.
Текущая упаковка описана в [основной спеке](2026-09-17-rust-playbook-design.md#3-упаковка).

Дата: 2026-11-13. Статус: на одобрении автора. После реализации итог
записывается в §7 основной спеки
(`2026-09-17-rust-playbook-design.md`).

## Зачем

Одно и то же правило записано в нескольких skills. Чаще всего так выходит
с каталогом crates: карточка crate описывает и выбор crate, и то, как с ним
писать код, а правила использования уже есть в тематической карточке. При
правке меняется одна копия, вторая остаётся старой, и агент получает ту
версию, которая лежит в открытом им файле.

Часть правил лежит не там, куда агента отправляет список чтения. Карточки
о сборе значений итераторами и о константах стоят в
`rust-domain-modeling/references/entities-and-states.md`, а
`rust-implementer` читает этот файл только при правке доменных типов.

## Цели

- У каждого правила одна карточка. В остальных местах стоит ссылка на неё.
- Карточка crate описывает только выбор: когда нужен компонент такого вида,
  какой crate и features брать, когда брать другой или никакой.
- `rust-application-architecture` содержит только границы, ошибки, логи и
  runtime.
- Стиль кода собран в новом skill `rust-code-style`, и агенты получают его
  текст предзагрузкой.
- Результаты eval-кейсов, которые задевает правка, не ниже последней
  замеренной серии.

## Не цели

- Новые правила. Единственная новая карточка «Адаптер и trait на границе»
  собирается из текста трёх существующих.
- Порог «один крейт или workspace», крейт `reference/cli` с shell и
  процедура «Как работать» в `SKILL.md` architecture. Это отдельные решения
  автора; дизайн их не предрешает.
- Отдельный skill `rust-async`: провала, который он исправит, не замерено.
- Правки rust-performance сверх переноса строк из удаляемой карточки и
  правки `rust-testing/references/tooling.md`.
- Исправление `reference/application`: у `EffectSink` нет реализаций, это
  решается вместе с `reference/cli`.

## Анти-цели

- Правило потерялось при переносе. Каждая строка исходной карточки должна
  оказаться в новой карточке или быть удалена по пункту этого документа.
- Регрессия на кейсах из раздела «Проверка».

## Подходы

- **A.** 7 skills, у каждого правила одно место, `production-code.md`
  разделён. Самый дешёвый, но стиль кода остаётся в domain-modeling.
- **B.** A плюс новый skill `rust-code-style`: 8 skills. Вариант с ещё и
  `rust-async` (9 skills) отклонён: `delegate-shared-collector` с карточкой
  и так проходит 3 из 3.
- **C.** Каталог crates раскладывается по тематическим skills,
  dependency-selection сливается с project-tooling: 6 skills. Отклонён:
  тематические карточки удлиняются, у задачи «добавь crate» пропадает свой
  skill, перепрогонов больше всего.

Автор выбрал B без `rust-async` (2026-11-13).

## Раскладка после правки

### rust-code-style (новый)

Только `SKILL.md`, карточки стоят прямо в его теле. Агенты получают
`SKILL.md` предзагрузкой через `skills:` (Codex через
`install-codex-agents.sh`, который велит прочитать эти файлы первыми), а
references только чтением. Правила стиля нужны при любой правке кода, и
отдельный шаг чтения для них не нужен. Объём около 160 строк, примерно
8 000 символов.

`description`: `Use when writing or changing Rust function bodies, building
a value from a collection or a paginated API, naming a literal, or writing
comments and doc comments.`

Карточки, без изменений текста, кроме ссылок:

- «Значение собирается итераторами» (из `entities-and-states.md`);
- «Builder собирается цепочкой» (оттуда же);
- «Пагинация и курсор собираются потоком» (из architecture `runtime.md`);
- «Константы рядом с местом использования» (из `entities-and-states.md`);
- «Документация» (из architecture `production-code.md`).

Относительные ссылки на `reference/` из `SKILL.md` короче на один уровень:
`../../reference/…`, а не `../../../reference/…`.

### rust-application-architecture

`references/boundaries.md`:

- остаются «Functional core / imperative shell», «Границы крейтов»,
  «Значения среды в конфиге», «Минимум middleware сервиса», «Решения,
  которые принимает проект», «Архитектурные ограничения»;
- «Transport и domain» получает из карточки crate «Axum, Tower и
  tower-http» правила handler-а: он разбирает запрос, вызывает application
  service и отображает результат в response; бизнес-правил в handlers,
  extractors и middleware нет; типы `axum` не попадают в API domain и
  application;
- «Значения среды в конфиге» получает из карточки «Config и dotenvy»
  запрет читать конфигурацию по ходу работы, если его там ещё нет;
- новая карточка «Адаптер и trait на границе» (ниже);
- «Ошибки чужих крейтов переводит адаптер» уходит в `errors.md`.

Новый `references/errors.md`:

- «Типизированная ошибка» и строка из «Thiserror и anyhow»: `anyhow::Error`
  не выходит из публичного API библиотеки, вызывающий не разбирает текст;
- «Ошибка элемента набора»;
- «Паника при нарушенном инварианте»;
- «Ошибки чужих крейтов переводит адаптер».

Новый `references/observability.md`:

- «Structured tracing» и строки из карточки crate «Tracing и
  tracing-subscriber»: subscriber собирается один раз в composition root и
  не инициализируется в библиотеке, correlation id пишется полем span-а.

`references/runtime.md`:

- «Пагинация и курсор собираются потоком» уходит в rust-code-style;
- «Poisoning и замена std-замка» становится «Poisoning std-замка». Выбор
  между std, `parking_lot`, `crossbeam` и `dashmap` уже записан в карточке
  crate «Parking_lot и crossbeam», и runtime ссылается на неё;
- остальные карточки без изменений.

`references/production-code.md` удаляется:

- «Безопасная граница вместо собственного `unsafe`» уходит в rust-unsafe;
- «Производительность» удаляется. Строки, которых нет ни в ядре, ни в
  rust-performance, переходят в новый вводный абзац
  `rust-performance/SKILL.md`: воспроизводимый сценарий, profile или
  benchmark и baseline до правки; одно существенное решение за раз;
  сравнение важной end-to-end метрики, а не только микрофункции; «Почему»
  карточки. Запрет unsafe, zero-copy и object pool без измерения уже
  покрывает правило ядра «Оптимизируй после измерения»;
- остальные карточки уходят в `errors.md`, `observability.md` и
  rust-code-style.

`SKILL.md`, раздел «Что читать»:

- `boundaries.md`: workspace, разделение крейтов, handler, repository,
  внешний API, адаптер или trait на границе;
- `runtime.md`: async, задачи, каналы, locks, timeout, retry, shutdown;
- `errors.md`: ошибки, паники, атрибуты lint-ов с `expect`;
- `observability.md`: логи и tracing.

`description` не меняется.

### Карточка «Адаптер и trait на границе»

Собирается из «Trait ради тестирования» (rust-testing), «Граница стороннего
API» (`rust-dependency-selection/SKILL.md`) и части «Собственный trait»
(rust-domain-modeling), которая касается архитектурной границы. Новых
правил нет, но поля составлены заново, и автор проверяет их до коммита.

- **Когда:** shell обращается к внешней системе (БД, HTTP, файлы,
  сторонняя библиотека), и предлагается обернуть её адаптером или
  trait-ом.
- **Делай:** core получает данные значениями: shell читает вход, вызывает
  чистую функцию и применяет результат конкретным клиентом. Узкий адаптер
  вводи, когда он переводит внешний API в доменные типы, держит настройку
  в одном месте или изолирует небезопасность. Trait вводи, когда это
  граница с неподконтрольной системой, которую тест заменяет дублем, или
  ожидается вторая production-реализация.
- **Не делай, когда:** обёртка нужна «на всякий случай», реализация одна и
  внешней границы нет, или trait нужен только тесту, а функция может
  получить все входы значениями.
- **Почему:** test-only интерфейсы добавляют связность без пользы и ведут к
  тестам внутренних вызовов; чистое решение проверяется без дублей.
- **Эталон:** `decide` в `reference/application/src/lib.rs` для передачи
  значений. На `EffectSink` карточка не ссылается: у него нет реализаций.

### rust-domain-modeling

- Из `entities-and-states.md` уходят три карточки стиля. Ссылка на
  пагинацию в «Значение собирается итераторами» уходит вместе с карточкой.
- В `contracts.md` у «Собственный trait» из «Когда» убирается
  «архитектурная граница», и добавляется строка со ссылкой на «Адаптер и
  trait на границе». Правила формы trait-а (bounds, default methods,
  sealed, `dyn` или generics, async trait) остаются.
- `value-types.md` не меняется.

### rust-dependency-selection

Карточки `preferred-crates.md` теряют правила использования, которые есть
в тематической карточке:

- «Tokio»: строка о блокирующей и CPU-bound работе на executor-е (место —
  «Выбор async»);
- «Axum, Tower и tower-http»: правила handler-а (место — «Transport и
  domain»);
- «Tracing и tracing-subscriber»: subscriber в composition root,
  correlation id, «Не делай» про доменное событие (место —
  `observability.md`);
- «Thiserror и anyhow»: запрет `anyhow::Error` в публичном API (место —
  «Типизированная ошибка»). Остаётся, какой crate для какого уровня, и
  ссылка на карточку;
- «Config и dotenvy»: запрет читать конфигурацию по ходу работы (место —
  «Значения среды в конфиге»);
- «UUID, URL, время, decimal и secrets»: «секрет только в `secrecy`,
  `Debug` вручную не пишется» и «деньги не во float» (место — «Точные
  числа, float и секреты»).

Карточка «Parking_lot и crossbeam» остаётся местом выбора замка и очереди,
включая «`dashmap` и lock-free только по профилю».

В `SKILL.md`:

- раздел «Граница стороннего API» заменяется строкой со ссылкой на
  «Адаптер и trait на границе»;
- в «Карточке выбора зависимости» лицензии и advisories проверяет
  cargo-deny по `deny.toml` (rust-project-tooling); строка говорит это
  вместо ручной проверки.

### rust-testing

Заголовок и поле «Когда» остаются, остальные поля заменяет строка «правило
записано карточкой X в Y, прочитай её»:

- «Functional core как основа тестируемости» в `integration-tests.md` ->
  «Functional core / imperative shell»;
- «Trait ради тестирования» в `test-doubles.md` -> «Адаптер и trait на
  границе».

### rust-unsafe

- Новый `references/safe-boundary.md` с карточкой «Безопасная граница
  вместо собственного `unsafe`» без изменений текста. Её абзац про коды
  возврата через FFI сверен с `c-abi-panics.md`: там есть перевод ошибки
  в код внутри `catch_unwind`, но нет правил «у каждого провала свой код»,
  «без тихого `return` и `unwrap_or_default`» и «вызывающий переводит код
  в типизированную ошибку». Абзац остаётся.
- `SKILL.md`: вводный абзац ссылается на свой файл, а не на
  `production-code.md`. В «Что читать» первый пункт: `unsafe` или FFI
  предлагается, но ещё не написан -> `safe-boundary.md`.

### rust-project-tooling

В «Исключения из lint-ов» пункт о том, когда паника допустима, заменяется
ссылкой на «Паника при нарушенном инварианте». Синтаксис `#[expect(...,
reason = "...")]` остаётся здесь.

## Что меняется вокруг skills

- `agents/rust-implementer.md`: в `skills:` добавляется
  `rust-playbook:rust-code-style`. В списке чтения `production-code.md`
  заменяется на `errors.md` (ошибки, паники) и `observability.md` (логи);
  doc-комментарии приходят предзагрузкой; `boundaries.md` читается ещё и
  при вводе адаптера или trait-а.
- `agents/rust-reviewer.md`: то же в `skills:` и в списке чтения. В шаге 2
  к проверяемым суждениям добавляется сбор значений без `mut`, константы и
  doc-комментарии.
- `rules/rust.md`: в указатель «тема -> skill» добавляется строка «сбор
  значений, builder, константы, комментарии и rustdoc -> rust-code-style».
  Ядро сейчас 8 107 символов, предел 10 000 проверяет
  `scripts/check-hooks.sh`.
- `README.md`: список skills и описание architecture.
- `reference/README.md`: rustdoc в `value_types.rs`, `Order::check` в
  `stock.rs` и константы в `transaction.rs` служат эталонами
  rust-code-style.
- Основная спека: в строке статуса «шесть skills» -> «восемь», запись в
  §7.
- Codex: после правки агентов перезапустить
  `scripts/install-codex-agents.sh`. Он пишет в `~/.codex/agents/`, поэтому
  запуск подтверждает автор.
- Перекрёстные ссылки: после переноса найти все ссылки на
  `production-code.md`, `runtime.md#пагинация…` и перенесённые карточки
  `entities-and-states.md` и исправить их.

Удаления (каждое подтверждается отдельно при реализации):

- `skills/rust-application-architecture/references/production-code.md`;
- graders, которые переименовываются или теряют смысл (ниже).

## Проверка

Статические проверки после правки, все с кодом 0:

```sh
claude plugin validate .
claude plugin validate .claude-plugin/plugin.json
bash scripts/check-skills.sh
bash scripts/check-hooks.sh
bash scripts/check-codex.sh
```

Graders:

- `delegate-skip-broken/graders/read-production-code.md` и
  `review-card-prohibitions/graders/read-production-code.md` ->
  `read-errors.md` с `input_match: errors\.md`;
- `delegate-paginated-client/graders/read-card.md` (`runtime\.md`)
  удаляется: карточка теперь приходит предзагрузкой, чтение не
  наблюдается. Остаются `uses-stream` и `no-mutable-state`;
- `real-named-constants` и `real-enum-strings` не меняются: оба кейса
  делегированные, `rust-implementer` получит rust-code-style
  предзагрузкой, а `read-card` по-прежнему проверяет чтение доменных
  карточек.

Eval из копии плагина без `target/`, по 3 запуска с плагином,
`--ablation none -j 1`. Число запусков и стоимость автор подтверждает
перед стартом.

- Обязательные, 9 запусков: `delegate-skip-broken`,
  `review-card-prohibitions`, `delegate-paginated-client`.
- По желанию, ещё 9: `real-named-constants`, `delegate-shared-collector`,
  `direct-new-cli`.

Критерий: каждый grader не ниже последней серии этого кейса в
`evals/results/`.

## Что решил я, а не автор

- Карточки rust-code-style стоят в теле `SKILL.md`, а не в references.
- Пагинация переезжает в rust-code-style, а не остаётся в runtime.
- Половина «Poisoning и замена std-замка» о замене замка уходит в
  карточку crate.
- Правила handler-а из карточки Axum переходят в «Transport и domain», а
  не в «Минимум middleware сервиса», чтобы не делать её карточкой с
  несколькими правилами.
- Карточки rust-testing, которые повторяли architecture, становятся
  ссылками с сохранённым полем «Когда».
- Имена файлов: `errors.md`, `observability.md`, `safe-boundary.md`.
- Строка о лицензиях в dependency-selection отсылает к cargo-deny.

## Что остаётся исполнителю

- Точное место каждой перенесённой строки внутри карточки-получателя.
- Порядок правок и разбиение на коммиты.
