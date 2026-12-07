-- Учебные данные курса ClickHouse: база lab.
-- Выполняется сам при первом запуске ноды clickhouse (пустой том).
-- Пересоздать: docker compose exec -T clickhouse clickhouse-client --multiquery < clickhouse/init/lab.sql
-- Данные детерминированные (без rand()): у всех получаются одни и те же цифры, что и в конспекте.

DROP DATABASE IF EXISTS lab SYNC;
CREATE DATABASE lab;

-- Курсы — те же, что в источнике academy (client-postgres).
CREATE TABLE lab.courses
(
    course_id     UInt16,
    title         String,
    category      LowCardinality(String),
    total_lessons UInt8
)
ENGINE = MergeTree
ORDER BY course_id;

INSERT INTO lab.courses VALUES
    (1, 'SQL с нуля', 'Databases', 10),
    (2, 'Python для инженера данных', 'Programming', 14),
    (3, 'Проектирование DWH', 'Architecture', 12),
    (4, 'Airflow на практике', 'Orchestration', 8),
    (5, 'dbt и аналитические модели', 'Analytics', 10),
    (6, 'Greenplum для DE', 'Databases', 16);

-- 10 млн просмотров уроков за 2025 год, время растёт вместе с view_id.
CREATE TABLE lab.lesson_views
(
    view_id      UInt64,
    viewed_at    DateTime,
    user_id      UInt32,
    course_id    UInt16,
    lesson_no    UInt8,
    device       LowCardinality(String),
    duration_sec UInt32
)
ENGINE = MergeTree
PARTITION BY toYYYYMM(viewed_at)
ORDER BY (course_id, viewed_at);

INSERT INTO lab.lesson_views
SELECT
    number + 1 AS view_id,
    toDateTime('2025-01-01 00:00:00') + intDiv(number * 31536000, 10000000) AS viewed_at,
    toUInt32(cityHash64(number, 'user') % 100000 + 1) AS user_id,
    toUInt16(cityHash64(number, 'course') % 6 + 1) AS course_id,
    toUInt8(cityHash64(number, 'lesson') % [10, 14, 12, 8, 10, 16][course_id] + 1) AS lesson_no,
    ['web', 'web', 'ios', 'android'][cityHash64(number, 'device') % 4 + 1] AS device,
    toUInt32(cityHash64(number, 'duration') % 1800 + 30) AS duration_sec
FROM numbers(10000000);

-- Слить куски сразу: один кусок на месяц, и цифры в EXPLAIN у всех одинаковые.
OPTIMIZE TABLE lab.lesson_views FINAL;

-- 100 тыс. пользователей. Последней — по ней healthcheck понимает, что данные готовы.
CREATE TABLE lab.users
(
    user_id     UInt32,
    name        String,
    city        LowCardinality(String),
    signup_date Date,
    segment     LowCardinality(String)
)
ENGINE = MergeTree
ORDER BY user_id;

INSERT INTO lab.users
SELECT
    toUInt32(number + 1) AS user_id,
    concat(['Анна', 'Иван', 'Мария', 'Алексей', 'Дарья', 'Михаил'][number % 6 + 1], ' ', toString(number + 1)) AS name,
    ['Москва', 'Казань', 'Санкт-Петербург', 'Новосибирск', 'Екатеринбург'][cityHash64(number, 'city') % 5 + 1] AS city,
    toDate('2024-01-01') + toUInt32(cityHash64(number, 'signup') % 730) AS signup_date,
    ['free', 'free', 'free', 'paid', 'paid', 'vip'][cityHash64(number, 'segment') % 6 + 1] AS segment
FROM numbers(100000);
