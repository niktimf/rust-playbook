# PostgreSQL

## Переезд миграций с Prisma на SQLx

**Когда:** Rust-сервис заменяет сервис, чью базу PostgreSQL создала Prisma: в
базе есть таблица `_prisma_migrations`, в старом репозитории файлы
`prisma/migrations/<время>_<имя>/migration.sql`.

**Делай:** перенеси старые миграции файлами, не меняя SQL. Время в начале
имени уже подходит SQLx как версия, а новые миграции встанут после них:

```sh
for dir in prisma/migrations/*/; do
    cp "$dir/migration.sql" "migrations/$(basename "$dir").sql"
done
```

Файлу с `CREATE INDEX CONCURRENTLY` добавь первой строкой
`-- no-transaction`, иначе на пустой базе он упадёт. Старые файлы перечисли в
`excluded_paths` в `.squawk.toml`.

Если база с данными одна и перед выпуском на ней можно выполнить команду, код
не нужен. Один раз отметь миграции Prisma выполненными, не запуская их (SQLx
0.9 и новее):

```sh
sqlx migrate override skip --target-version <последняя миграция Prisma>
```

Если сервис ставят себе другие люди или команду выполнить некому, версию берёт
из базы сам сервис при старте. Базы при этом могут стоять на разных версиях:

```rust
static MIGRATOR: Migrator = sqlx::migrate!();

async fn migrate(pool: &PgPool) -> Result<(), SchemaError> {
    let applied = prisma_versions(pool).await?;
    if let Some(&last) = applied.last() {
        let ours = MIGRATOR.iter().map(|migration| migration.version);
        let is_known = ours.take(applied.len()).eq(applied);
        if !is_known {
            return Err(SchemaError::UnknownHistory { last });
        }
        MIGRATOR.skip(pool, Some(last)).await?;
    }
    MIGRATOR.run(pool).await?;
    Ok(())
}

/// Versions of the migrations that Prisma finished, oldest first.
async fn prisma_versions(pool: &PgPool) -> Result<Vec<i64>, sqlx::Error> {
    let built_by_prisma: bool = sqlx::query_scalar(
        "SELECT to_regclass('_prisma_migrations') IS NOT NULL",
    )
    .fetch_one(pool)
    .await?;
    if !built_by_prisma {
        return Ok(Vec::new());
    }
    sqlx::query_scalar(
        "SELECT split_part(migration_name, '_', 1)::bigint AS version \
         FROM _prisma_migrations \
         WHERE finished_at IS NOT NULL AND rolled_back_at IS NULL \
         ORDER BY version",
    )
    .fetch_all(pool)
    .await
}
```

`skip` записывает в историю SQLx всё до этой версии, остальное выполняет `run`.
Повторный старт ничего не меняет. Миграцию, которая у Prisma упала, `run`
выполнит заново. Сравнение с `MIGRATOR` нужно, потому что `skip` сам не
проверяет, что было в базе: миграцию, которую Prisma пропустила или которой нет
в новом сервисе, он не заметит.

До выпуска проверь это на пустой базе, на копии рабочей и на базе старой версии:
`pg_dump --schema-only` у всех трёх должен совпасть, кроме таблиц
`_prisma_migrations` и `_sqlx_migrations`.

Параметры Prisma в адресе базы (`?schema=public&connection_limit=5`) SQLx
пропускает с предупреждением в логе и работает в схеме `public`. Разбирать их
не нужно, пока таблицы лежат в ней. Если рабочая база использует другую схему,
задай её через `PgConnectOptions::options([("search_path", "panel")])`.

**Не делай, когда:**

- Старый сервис ещё работает с этой базой и выпускает миграции. Схемой владеет
  Prisma, а Rust-сервис миграций не запускает, пока старый не выключен.
- Базы с данными нет: хватит обычных миграций и `run`.
- Все базы уже на последней миграции Prisma, а сотня старых файлов замедляет
  тесты: `#[sqlx::test]` выполняет их для каждого теста. Тогда первой миграцией
  сделай дамп пустой базы, построенной старыми файлами, и пропусти через `skip`
  только его. Снимай дамп с `--inserts`, а не со `--schema-only`: старые
  миграции могли добавить строки. Таблицу `_prisma_migrations` исключи, строки
  `\restrict`, `SET` и `set_config` удали: на них SQLx падает.

**Почему:** SQLx ведёт свою историю в `_sqlx_migrations` и о миграциях Prisma не
знает. На рабочей базе `run` начинает с первой миграции и падает с
`relation "users" already exists`.

**Эталон:** в reference нет базы данных.

## Очередь задач в PostgreSQL

**Когда:** сервис с базой PostgreSQL делает работу в фоне, и она должна
пережить перезапуск: отправить webhook или письмо после изменения данных,
построить отчёт, перенести очередь с BullMQ, Sidekiq или Celery.

**Делай:** возьми `riverqueue` (0.6, SQLx 0.9). Задача лежит в той же базе и
пишется в одной транзакции с изменением, поэтому Redis для очереди не нужен:

```rust
#[derive(Debug, Clone, Serialize, Deserialize, JobArgs)]
#[river(kind = "send_receipt")]
struct SendReceipt {
    order_id: i64,
}

fn receipts(pool: PgPool, mailer: Mailer) -> Result<Client, riverqueue::Error> {
    const TIMEOUT: Duration = Duration::from_secs(30);
    const KILLED_AFTER: Duration = Duration::from_secs(60);

    let mut workers = Workers::new();
    workers.add_fn(move |_: WorkContext, job: Job<SendReceipt>| {
        let mailer = mailer.clone();
        async move {
            mailer.send_receipt(job.args.order_id).await?;
            Ok::<_, BoxError>(WorkOutcome::Complete)
        }
    })?;
    let maintenance =
        MaintenanceConfig::default().with_rescue_after(KILLED_AFTER);
    Client::builder(pool)
        .workers(workers)
        .queue("default", QueueConfig::new(8))
        .job_timeout(TIMEOUT)
        .maintenance(maintenance)
        .build()
}

async fn pay(
    pool: &PgPool,
    client: &Client,
    order_id: i64,
) -> Result<(), PayError> {
    let mut transaction = riverqueue::database::begin_postgres(pool).await?;
    sqlx::query("UPDATE orders SET paid_at = now() WHERE id = $1")
        .bind(order_id)
        .execute(&mut *transaction)
        .await?;
    let receipt = SendReceipt { order_id };
    client.insert(receipt).tx(&mut transaction).await?;
    transaction.commit().await?;
    Ok(())
}
```

Фоновую часть запускает `let mut run = client.start()?`, а `run.stop().await?`
ждёт начатые задачи. Предел этого ожидания задаёт `soft_stop_timeout`. Если
`run` уничтожить без `stop`, начатые задачи обрываются.

- **Таблицы.** Положи их в свои миграции командой из `riverqueue-cli`:
  `riverqueue migrate-get --all --exclude-version 1 --up`. Файл перечисли в
  `excluded_paths` в `.squawk.toml`. `PostgresMigrator::migrate_up()` при старте
  не бери: он не ставит блокировку, и на пустой базе вторая копия сервиса
  падает. Если команду запустить нельзя (нет сети), всё равно подключи
  `riverqueue`, а команду назови автору первым шагом. Схему River по памяти не
  пиши и своей очередью её не заменяй.
- **Повторы.** Пауза растёт с каждой ошибкой: 1 секунда, 16, 81, 256 и дальше
  как четвёртая степень номера. 25 попыток по умолчанию занимают 20 дней.
  Другое число задаёт `.opts(InsertOpts::default().with_max_attempts(8))` перед
  `.tx`, другие паузы — `retry_policy(Doubling)` у builder-а. Так выглядит
  `exponential` из BullMQ с 5 секундами (`Timestamp` из `riverqueue::jiff`):

  ```rust
  struct Doubling;

  impl RetryPolicy for Doubling {
      fn next_retry(
          &self,
          job: &JobRow,
          _error: &WorkError,
          _now: Timestamp,
      ) -> Duration {
          const FIRST: Duration = Duration::from_secs(5);

          let failures = job.errors.len().try_into().unwrap_or(u32::MAX);
          FIRST.saturating_mul(2_u32.saturating_pow(failures))
      }
  }
  ```

- **Убитый процесс.** Его задача возвращается через `with_rescue_after`, а по
  умолчанию через час. Срок не короче `job_timeout`, который по умолчанию равен
  минуте.
- **Повторная доставка.** Задача может выполниться дважды: процесс убит после
  отправки и до записи итога. Получателю передавай id события из аргументов
  задачи, а в своей базе заверши её через
  `context.job_complete_tx(&mut transaction)` в одной транзакции с результатом
  (`context` — первый аргумент обработчика, `WorkContext`).
- **Последняя попытка.** Если на ней процесс убит, River ставит задаче
  `discarded`, а обработчик об этом не узнаёт. Состояние `failed`, которое видит
  пользователь, ставь запросом по таблице `river_job` раз в минуту:

  ```sql
  UPDATE orders SET receipt = 'failed'
  FROM river_job AS job
  WHERE job.kind = 'send_receipt' AND job.state = 'discarded'
    AND orders.id = (job.args ->> 'order_id')::bigint
    AND orders.receipt = 'queued';
  ```

- **Предел.** `QueueConfig::new(8)` действует на один процесс. Пока старая и
  новая версии работают вместе, задач вдвое больше. Если внешняя система
  больше не выдержит, раздели предел между копиями.

**Не делай, когда:**

- Работу после перезапуска можно потерять или начать заново: обновить кеш,
  собрать метрики. Хватит задачи из карточки
  [«Lifecycle фоновой задачи»](runtime.md#lifecycle-фоновой-задачи).
- Работа повторяется по календарю, и по строке видно, что ей пора: сброс
  счётчика в начале дня. Раз в минуту и при старте выполняй
  `UPDATE ... WHERE last_reset_at < date_trunc('day', now(), 'UTC')`. Такой
  запрос догонит пропущенный день и не сбросит счётчик второй раз.
- Проект уже работает на другой очереди. У `graphile_worker` включи
  `heartbeat_interval`: без него задача убитого процесса не вернётся никогда. У
  `apalis-postgres` паузу `RetryPolicy::with_backoff` отсчитывает сам процесс:
  перезапуск её обрывает, а задача всё это время занимает место из
  `concurrency`.

**Почему:** отправка после `commit` без очереди теряет событие, если процесс
упал между ними. В своей очереди захват, аренду, повторы и возврат задач после
падения пришлось бы писать и проверять самому, а в `riverqueue` они готовы.

**Эталон:** в reference нет базы данных.
