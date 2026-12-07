# ClickHouse для курса

ClickHouse 26.8 LTS (версия и хеш образа зафиксированы в `docker-compose.yaml`) и учебные данные `lab`. Конспект курса — Notion «4) Clickhouse», страница «Практика на стенде».

## Запуск

Из корня репозитория. Имена сервисов в конце обязательны — без них вместе с ClickHouse поднимется Airflow.

Одна нода (уроки 1–8):

```bash
docker compose --profile clickhouse up --detach --wait clickhouse
```

Кластер `clickhouse_cluster`: 2 шарда × 2 реплики, ClickHouse Keeper встроен в ноду `clickhouse` (урок «Кластер», около 2 ГБ памяти):

```bash
docker compose --profile clickhouse-cluster up --detach --wait clickhouse clickhouse-2 clickhouse-3 clickhouse-4
```

Консоль:

```bash
docker compose exec clickhouse clickhouse-client
```

## Подключение

| Откуда | Хост | Порт |
| --- | --- | --- |
| DBeaver, Python с компьютера | `localhost` | `8123` (HTTP), `9000` (native) |
| Контейнеры стенда (Airflow, dbt) | `clickhouse` | `8123`, `9000` |

Пользователь `default`, пароль `clickhouse`. Порты меняются переменными `CLICKHOUSE_HTTP_PORT` и `CLICKHOUSE_TCP_PORT`.

## Данные `lab`

`init/lab.sql` выполняется сам при первом запуске ноды `clickhouse` (пустой том):

- `lab.lesson_views` — 10 млн просмотров уроков за 2025 год, `PARTITION BY toYYYYMM(viewed_at)`, `ORDER BY (course_id, viewed_at)`;
- `lab.users` — 100 тыс. пользователей;
- `lab.courses` — 6 курсов, как в источнике `academy`.

Данные детерминированные (без `rand()`), цифры совпадают с конспектом. Пересоздать:

```bash
docker compose exec -T clickhouse clickhouse-client --multiquery < clickhouse/init/lab.sql
```

## Файлы

- `config.d/stand.xml` — кластер `clickhouse_cluster` (`internal_replication = true`), макросы `{shard}` и `{replica}` из переменных окружения, адрес Keeper. Подключается ко всем нодам.
- `keeper.xml` — встроенный ClickHouse Keeper, только на ноде `clickhouse`.
- `init/lab.sql` — учебные данные.

## Остановить и сбросить

```bash
docker compose --profile clickhouse-cluster stop clickhouse clickhouse-2 clickhouse-3 clickhouse-4
```

Начать с нуля — удалить контейнеры и тома только ClickHouse:

```bash
docker compose --profile clickhouse-cluster rm --stop --force clickhouse clickhouse-2 clickhouse-3 clickhouse-4
docker volume rm localstand-dwh_clickhouse-data-volume localstand-dwh_clickhouse-2-data-volume localstand-dwh_clickhouse-3-data-volume localstand-dwh_clickhouse-4-data-volume
```

`docker compose down --volumes` для этого не подходит: он удалит тома всего стенда, в том числе Greenplum и Postgres.
