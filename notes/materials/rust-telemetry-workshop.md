# Rust Telemetry Workshop — краткий конспект

Luca Palmieri, Mainmatter. [Практикум](https://rust-exercises.com/telemetry/)
и [авторские решения](https://github.com/mainmatter/rust-telemetry-workshop/tree/cff3a0164699d509083b9e366ad156b80e4ee43a).
Прочитаны все 28 разделов, включая финальное задание; разобран код упражнений.
Дата чтения и сверки: 2026-11-14.

Главная мысль: телеметрия должна связывать события с выполняемой работой,
показывать её длительность и исход. Подробный контекст помогает расследовать
сбои, заранее выбранные метрики — замечать их.

- **[Единица работы](https://rust-exercises.com/telemetry/01_structured_logging/03_what_to_log.html).** Выделяют значимые операции и подоперации,
  для каждой сохраняют длительность и результат. Оборачивать каждую функцию
  по умолчанию слишком шумно; граница зависит от общей операции.
- **[Сбор и обработка](https://rust-exercises.com/telemetry/01_structured_logging/09_subscriber.html).** Код создаёт events и spans, subscriber решает,
  как их обрабатывать. `Registry` и несколько `Layer` позволяют совместить
  JSON и [OpenTelemetry](https://rust-exercises.com/telemetry/01_structured_logging/08_opentelemetry.html). Фильтры выбирает приложение по уровню и target;
  [`tracing-log`](https://rust-exercises.com/telemetry/01_structured_logging/14_interop.html) направляет события зависимостей с `log` в тот же pipeline.
- **[Структурированные поля](https://rust-exercises.com/telemetry/01_structured_logging/05_fields.html).** Поле объявляют при создании span,
  неизвестное значение — через `field::Empty`, затем заполняют `record`.
  Необъявленное поле `record` не добавит. [`#[instrument]`](https://docs.rs/tracing/latest/tracing/attr.instrument.html) сокращает обвязку,
  но по умолчанию записывает аргументы; `skip`/`skip_all` и `fields`
  позволяют выбрать нужные данные.
- **[Жизненный цикл span](https://rust-exercises.com/telemetry/01_structured_logging/10_span_lifecycle.html).** Создание, вход, выход и закрытие — разные события.
  В один span можно входить многократно; выход происходит при удалении guard,
  закрытие — после удаления всех handles. [Контекст текущего span](https://rust-exercises.com/telemetry/01_structured_logging/11_thread_local_state.html)
  привязан к потоку: новому потоку явно передают parent либо причинную связь
  `follows_from`, когда фоновая работа может пережить породившую её операцию.
- **[Async](https://rust-exercises.com/telemetry/01_structured_logging/12_futures.html).** Future может приостановиться и продолжиться на другом потоке.
  `.instrument(span)` входит в span на время каждого `poll` и выходит после
  него; guard от `enter()` через `.await` нарушает эту схему.
  `#[instrument]` поддерживает async-функции; [`.in_current_span()`](https://docs.rs/tracing/latest/tracing/trait.Instrument.html#method.in_current_span)
  переносит текущий span в запускаемую задачу.
- **[Ошибки](https://rust-exercises.com/telemetry/02_failures/01_error_trait.html).** Одного `Display` может не хватить для расследования.
  Автор предлагает сохранять сообщение, `Debug` и цепочку `Error::source`,
  а ошибки, превращаемые в HTTP-ответ, собирать в верхнем middleware.
  У [report types](https://rust-exercises.com/telemetry/02_failures/02_error_reporters.html) форматирование проверяют отдельно: например,
  `anyhow::Error` уже включает цепочку причин в `Debug`.
- **[Паники](https://rust-exercises.com/telemetry/02_failures/03_panics.html).** Пользовательский panic hook направляет сведения о панике
  в общий `tracing` pipeline; в упражнении используется `tracing-panic`.
  Установка hook сама по себе не перехватывает панику.
- **[Метрики](https://rust-exercises.com/telemetry/03_metrics/00_intro.html).** SLI — измеряемый показатель качества сервиса, SLO — цель,
  SLA — договорное обязательство. Автор сочетает подробные структурированные
  логи с предварительно агрегированными показателями для известных задач
  мониторинга. `metrics` отделяет инструментацию от `Recorder`:
  counter считает накопленное, gauge отражает текущее значение,
  histogram собирает наблюдения, например длительность. `describe_*`
  задаёт описание и единицу измерения.
- **[Кардинальность](https://rust-exercises.com/telemetry/03_metrics/03_labels.html).** Каждая комбинация имени и значений labels — отдельная серия.
  Число комбинаций может расти как произведение кардинальностей меток.
  Нужен ограниченный набор значений; `user_id` для labels не подходит.
- **[Экспорт метрик](https://rust-exercises.com/telemetry/03_metrics/04_prometheus.html).** В pull-модели приложение предоставляет HTTP endpoint,
  Prometheus периодически его опрашивает. Push меняет инициатора отправки.
  Представление [гистограмм](https://rust-exercises.com/telemetry/03_metrics/06_histogram.html) и настройка buckets зависят от recorder/exporter,
  а не от общего API `metrics`.
- **[Финальное задание](https://rust-exercises.com/telemetry/03_metrics/07_outro.html).** Собрать HTTP-сервис: корневой span на запрос,
  JSON в stdout и экспорт в Honeycomb, panic hook, `/metrics` на отдельном
  порту; считать запросы, их длительность и количество одновременно
  выполняемых. Дополнения — доступ к корневому span из обработчика
  и изменение фильтров во время работы.

В главе о паниках неверно описан порядок действий: по [документации Rust](https://doc.rust-lang.org/std/panic/fn.set_hook.html),
hook вызывается **до** panic runtime, и при unwind, и при abort. Стандартный
hook печатает сообщение и, при настройке, backtrace; сам он не выполняет abort.
Упражнения локально не запускались; API экспортёров в примерах относится
к версиям зависимостей указанного снимка репозитория.
