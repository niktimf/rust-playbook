# Устройство системы

Кандидаты для случая, когда профиль не указывает на один участок кода:
CPU-профиль плоский, время уходит на ожидание (off-CPU) или throughput не
растёт с числом ядер. Правка меняет взаимодействие частей системы: обращения
к внешним системам, распределение работы между потоками, очереди. Список
помогает выбрать опыт.

Где теряется время, показывают USE method (utilization, saturation и errors
для каждого ресурса, включая mutex и пул потоков) и off-CPU-профиль из
[profiling.md](profiling.md). У Tokio в стабильном API есть
`RuntimeMetrics::worker_total_busy_duration`, `global_queue_depth` и
`num_alive_tasks`; метрики blocking-пула доступны только под
`tokio_unstable`. `tokio-console` предупреждает о задачах, которые ни разу
не уступили управление (`never-yielded`) или часто будят сами себя
(`self-wakes`). Что делать с блокирующей работой, замками и каналами в
async-коде, описывают карточки
[runtime.md](../../rust-application-architecture/references/runtime.md)
skill rust-application-architecture; для этих случаев здесь только признак и
способ его подтвердить.

- **Запрос на каждый элемент (N+1) и мелкие обращения к внешней системе.**
  Наблюдаемый повод: число запросов к БД или сервису растёт с числом
  элементов, время уходит на ожидание сети. Что учитывать: один запрос на
  набор (`WHERE id IN (...)`, `belonging_to` и `grouped_by` в Diesel),
  операция над множеством или `COPY` вместо цикла. Pipeline mode
  PostgreSQL помогает, когда запросы независимы и RTT велик; он расходует
  больше памяти и бесполезен, если следующий запрос зависит от результата
  предыдущего.
- **Блокирующая или долгая работа в async runtime.** Наблюдаемый повод:
  растёт задержка несвязанных задач на том же runtime. Как подтвердить:
  `worker_total_busy_duration` растёт вровень со временем работы, то есть
  worker почти не простаивает; tokio-console отмечает задачу
  `never-yielded`. Допустимое время между `.await` зависит от приложения.
  Что делать — карточка [«Выбор
  async»](../../rust-application-architecture/references/runtime.md#выбор-async).
- **Конкуренция за общий замок.** Наблюдаемый повод: throughput не растёт с
  числом workers. Как подтвердить: saturation замка по USE, то есть потоки
  ждут один `Mutex`, и это ожидание видно в off-CPU-профиле. Что делать —
  карточки [«Общее состояние и
  locks»](../../rust-application-architecture/references/runtime.md#общее-состояние-и-locks)
  и [«Poisoning и замена
  std-замка»](../../rust-application-architecture/references/runtime.md#poisoning-и-замена-std-замка);
  кроме lock-free структур из второй, при подтверждённой конкуренции есть
  шардирование на N замков, где N задаётся при создании.
- **Очередь без ограничения.** Наблюдаемый повод: память и задержка растут
  под нагрузкой, пока производитель быстрее потребителя. Как подтвердить:
  растёт длина канала или `global_queue_depth` у очереди задач Tokio. Что
  делать — ограниченный канал из карточки [«Очереди и число задач
  ограничены»](../../rust-application-architecture/references/runtime.md#очереди-и-число-задач-ограничены).
  Размер пула и очереди оценивается по закону Литтла L = λW:
  среднее число запросов в системе равно интенсивности потока, умноженной
  на среднее время в системе. Закон описывает средние значения; о хвосте
  задержек он ничего не говорит.
- **Ответ ждёт N параллельных вызовов (fan-out).** Наблюдаемый повод:
  медиана задержки в норме, а хвостовые квантили растут с числом
  вызываемых частей. Что учитывать: ответ ждёт самый медленный вызов. Если
  у каждой из 100 частей 1% ответов идёт секунду, больше секунды длятся 63%
  запросов. Кэш хвост не сокращает, если в нём не помещается весь рабочий
  набор. Длинные запросы разбиваются на части, чтобы не задерживать
  короткие в общей очереди.
- **Throughput не растёт с числом ядер.** Наблюдаемый повод: добавление
  workers почти не меняет пропускную способность. Что учитывать:
  последовательная часть работы ограничивает ускорение (Amdahl); при росте
  объёма задачи растёт и её параллельная часть (Gustafson). Общий замок и
  общая очередь тоже входят в последовательную часть.
- **Повторная работа на горячем пути.** Наблюдаемый повод: одно и то же
  значение вычисляется или загружается на каждый запрос. Что учитывать:
  ленивое вычисление того, что может не понадобиться, расчёт заранее вне
  горячего пути, небольшой кэш при высокой локальности обращений.

Источники: [USE method](https://www.brendangregg.com/usemethod.html),
[Off-CPU Analysis](https://www.brendangregg.com/offcpuanalysis.html),
[Tokio RuntimeMetrics](https://docs.rs/tokio/latest/tokio/runtime/struct.RuntimeMetrics.html),
[tokio-console](https://github.com/tokio-rs/console),
[Diesel, Relations](https://diesel.rs/guides/relations.html),
[PostgreSQL pipeline mode](https://www.postgresql.org/docs/current/libpq-pipeline-mode.html),
[Async: What is blocking?](https://ryhl.io/blog/async-what-is-blocking/),
[Tokio, Shared state](https://tokio.rs/tokio/tutorial/shared-state),
[Little's Law as Viewed on Its 50th Anniversary](https://doi.org/10.1287/opre.1110.0940),
[Amdahl 1967](https://doi.org/10.1145/1465482.1465560),
[Gustafson 1988](https://doi.org/10.1145/42411.42415),
[The Tail at Scale](https://research.google/pubs/the-tail-at-scale/),
[perf-book, General Tips](https://nnethercote.github.io/perf-book/general-tips.html).
