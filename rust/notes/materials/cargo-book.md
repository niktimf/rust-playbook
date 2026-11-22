# The Cargo Book — краткий конспект

Источник: [The Cargo Book](https://doc.rust-lang.org/stable/cargo/), версия `stable`.
Прочитаны руководство, справочник, описания команд, FAQ и приложения.
Дата чтения и сверки: 2026-11-13.

Главная мысль: Cargo управляет структурой проекта, зависимостями и сборкой;
результат зависит от выбранных версий и конфигурации запуска.

- **[Package, crate, workspace](https://doc.rust-lang.org/stable/cargo/reference/workspaces.html).** Package описывается `Cargo.toml` и содержит
  targets: библиотеку, бинарники, примеры, тесты и бенчмарки. Каждый target —
  отдельный crate. Workspace объединяет пакеты с общими `Cargo.lock`, каталогом
  сборки и профилями; зависимости и линты из workspace наследуются явно.
- **[Manifest и lockfile](https://doc.rust-lang.org/stable/cargo/guide/cargo-toml-vs-cargo-lock.html).** `Cargo.toml` задаёт ограничения, `Cargo.lock`
  фиксирует выбранные версии и git-коммиты. `"1.2.3"` означает совместимый
  диапазон, `"=1.2.3"` — точную версию. `cargo update` обновляет lockfile
  в пределах требований. `--locked` требует существующий lockfile без
  изменений, `--offline` запрещает сеть, `--frozen` объединяет оба режима.
  Lockfile не фиксирует компилятор и системные библиотеки.
- **[Resolver и MSRV](https://doc.rust-lang.org/stable/cargo/reference/resolver.html).** Несовместимые версии зависимости могут сосуществовать,
  но их типы различаются. Resolver 3 по умолчанию предпочитает версии, совместимые
  с `rust-version`; успешную сборку на минимальном компиляторе подтверждает
  отдельная проверка. `[patch]` позволяет подменить источник зависимости,
  сохраняя требования к версии; `cargo vendor` сохраняет внешние исходники
  локально.
- **[Features складываются](https://doc.rust-lang.org/stable/cargo/reference/features.html).** У одной зависимости объединяются features,
  запрошенные разными участниками графа. `default-features = false` на одном
  пути не запрещает defaults на другом. Resolver 2/3 разделяет некоторые
  контексты host, target и dev-зависимостей. `--all-features` проверяет одну
  конфигурацию, а не все сочетания.
- **[Профили](https://doc.rust-lang.org/stable/cargo/reference/profiles.html) и [конфигурация](https://doc.rust-lang.org/stable/cargo/reference/config.html).** Профиль управляет оптимизацией, отладочной
  информацией и другими параметрами компиляции; эффект настроек измеряют.
  `.cargo/config.toml` задаёт linker, runner, flags и окружение. Поиск идёт
  от текущего каталога вверх: запуск из корня workspace не читает конфиги
  внутри его участников.
- **[Build scripts и кеш](https://doc.rust-lang.org/stable/cargo/reference/build-scripts.html).** `build.rs` выполняется на host, даже при сборке
  для другой платформы. Генерируемые файлы помещаются в `OUT_DIR`, входы
  объявляются через `rerun-if-changed` и `rerun-if-env-changed`. Отслеживание
  входов влияет на корректность повторных сборок; `OUT_DIR` автоматически
  не очищается между запусками.
- **[Проверки решают разные задачи](https://doc.rust-lang.org/stable/cargo/commands/cargo-test.html).** `cargo check` пропускает финальную
  генерацию кода и часть возможных ошибок. `cargo test` запускает unit,
  integration и doc tests. Аргументы после `--` получает программа или
  test harness; параллелизм сборки и тестов настраивается отдельно.
- **Диагностика и автоматизация.** `cargo tree -d` показывает несколько
  версий, `cargo tree -e features -i crate` объясняет включённые features,
  `--timings` показывает затраты сборки. Для инструментов есть
  `cargo metadata --format-version 1` и JSON-сообщения сборки; внутреннее
  устройство каталога артефактов может меняться.
- **Публикация и [совместимость](https://doc.rust-lang.org/stable/cargo/reference/semver.html).** `cargo package --list` показывает состав
  архива, `cargo publish --dry-run` проверяет упаковку и сборку перед
  загрузкой. SemVer касается также features, trait bounds и доступных
  реализаций. Yank по умолчанию исключает версию из нового разрешения зависимостей,
  сохраняя доступность для существующих lockfile.
