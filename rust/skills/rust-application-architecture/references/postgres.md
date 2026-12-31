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
