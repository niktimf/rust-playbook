# Логи и трассировка

## Structured tracing

**Когда:** приложение пишет диагностические события о lifecycle, внешней
операции или принятом решении.

**Делай:** используй `tracing`, значения записывай полями, долгую операцию —
span-ом с request/task/resource ID. Логируй ошибку один раз там, где принято
окончательное решение: retry, response, skip или shutdown. Нижние слои
сохраняют контекст в error chain. Ошибку записывай полем типа
`&dyn std::error::Error`: сначала
`let error: &dyn std::error::Error = &error;`, затем
`tracing::error!(error, "import failed")`. fmt-subscriber сам выводит её
причины (`error.sources=[...]`), а с `%error` они теряются. Приведение
`&error as &dyn std::error::Error` отвергает `trivial_casts` из шаблона.
Для `anyhow::Error` поле пишется `error = %format_args!("{error:#}")`, как
в эталоне. Subscriber, filters и формат вывода собирай в модуле
`telemetry` бинарника и включай один раз в точке входа приложения
`app::run`, а не в `main`; библиотека global subscriber не
инициализирует. Correlation/request id храни полем span-а, а не в тексте
сообщения.

Сразу после subscriber-а сервис ставит там же обработчик паники из crate
`tracing-panic`: `panic::set_hook(Box::new(tracing_panic::panic_hook))`. Без него
сообщение о панике уходит обычным текстом в stderr, мимо лога. С ним это запись
уровня `error` с местом паники и полями span-а, внутри которого она случилась.

Уровни: `error` — обещание не выполнено и нужно внимание; `warn` — необычное,
но обработанное; `info` — редкий lifecycle/бизнес-этап; `debug` — диагностика;
`trace` — частые подробности. Исключай секретные и объёмные поля из
`#[instrument]`.

**Не делай, когда:** событие является частью бизнес-истины. Оформи его доменным
типом; лог может быть представлением, но не единственным хранилищем.

**Почему:** структурные поля и единая точка записи сохраняют контекст без
дублирования одной ошибки на каждом `?`.

**Эталон:** [`reference/cli/src/telemetry.rs`](../../../reference/cli/src/telemetry.rs) (subscriber) и
[`reference/cli/src/app.rs`](../../../reference/cli/src/app.rs) (`run`: одна запись ошибки с цепочкой причин;
`handle`: span с id пользователя, значения полями).
