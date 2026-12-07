-- Сырые данные для курса dbt на Postgres.
-- Postgres выполняет этот файл сам при первом запуске стенда.
-- Выполни его ещё раз, чтобы вернуть базу к началу курса: он удалит всё,
-- что построил dbt (и проект курса, и свои проекты из dbt_init/), и заново создаст raw:
--   docker compose exec -T dbt-postgres psql -U postgres -d dwh < dbt_course/sql/raw.sql

SET client_min_messages = warning;  -- без длинного списка «drop cascades to …»

-- База dwh — только для курса: удаляем все схемы, кроме public и служебных.
DO $$
DECLARE
    s text;
BEGIN
    FOR s IN
        SELECT nspname FROM pg_namespace
        WHERE nspname NOT IN ('public', 'information_schema')
          AND nspname NOT LIKE 'pg\_%'
    LOOP
        EXECUTE format('DROP SCHEMA %I CASCADE', s);
    END LOOP;
END $$;

CREATE SCHEMA raw;

CREATE TABLE raw.users (
    id          integer PRIMARY KEY,
    name        text,
    is_active   text,       -- строкой, как часто бывает в сырых данных
    created_at  text,
    updated_at  timestamp NOT NULL
);
INSERT INTO raw.users VALUES
    (1, 'Анна',  'true',  '2024-01-03 10:15:00', '2024-01-03 10:15:00'),
    (2, 'Борис', 'false', '2024-01-05 18:40:00', '2024-01-05 18:40:00'),
    (3, 'Вера',  '1',     '2024-01-08 09:00:00', '2024-01-08 09:00:00'),
    (4, NULL,    'true',  '2024-01-10 12:30:00', '2024-01-10 12:30:00'),
    (5, 'Глеб',  'yes',   '2024-01-12 20:05:00', '2024-01-12 20:05:00');

CREATE TABLE raw.lesson_views (
    id          bigint PRIMARY KEY,
    user_id     integer NOT NULL,
    lesson_id   integer NOT NULL,
    viewed_at   timestamp NOT NULL
);
INSERT INTO raw.lesson_views VALUES
    (1, 1, 101, '2024-01-03 11:00:00'),
    (2, 1, 102, '2024-01-04 19:20:00'),
    (3, 2, 101, '2024-01-06 08:10:00'),
    (4, 3, 101, '2024-01-08 10:00:00'),
    (5, 3, 102, '2024-01-09 21:45:00'),
    (6, 3, 103, '2024-01-10 07:30:00'),
    (7, 1, 103, '2024-01-11 13:00:00');

CREATE TABLE raw.orders (
    id          integer PRIMARY KEY,
    user_id     integer NOT NULL,
    order_date  date NOT NULL,
    status      text NOT NULL,     -- регистр и пробелы как попало — чистит stg_orders
    amount      numeric(10, 2) NOT NULL
);
INSERT INTO raw.orders VALUES
    (1, 1, '2024-01-01', 'PAID ',     4900),
    (2, 2, '2024-01-06', 'pending',   9900),
    (3, 3, '2024-01-07', 'Paid',      4900),
    (4, 1, '2024-01-08', 'cancelled', 14900),
    (5, 5, '2024-01-10', 'paid',      7900);
