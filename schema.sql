-- ============================================================
-- База данных "Спортивный клуб" (SQLite)
-- Файл: schema.sql
-- ============================================================

PRAGMA foreign_keys = ON;

-- Удаляем таблицы в обратном порядке
DROP TABLE IF EXISTS payments;
DROP TABLE IF EXISTS visits;
DROP TABLE IF EXISTS subscriptions;
DROP TABLE IF EXISTS classes;
DROP TABLE IF EXISTS trainers;
DROP TABLE IF EXISTS members;

-- ------------------------------------------------------------
-- 1. Участники клуба
-- ------------------------------------------------------------
CREATE TABLE members (
    id                INTEGER PRIMARY KEY AUTOINCREMENT,
    first_name        TEXT NOT NULL,
    last_name         TEXT NOT NULL,
    email             TEXT NOT NULL UNIQUE,
    phone             TEXT NOT NULL UNIQUE,
    birth_date        TEXT NOT NULL,
    registration_date TEXT NOT NULL
);

-- ------------------------------------------------------------
-- 2. Тренеры
-- ------------------------------------------------------------
CREATE TABLE trainers (
    id             INTEGER PRIMARY KEY AUTOINCREMENT,
    first_name     TEXT NOT NULL,
    last_name      TEXT NOT NULL,
    email          TEXT NOT NULL UNIQUE,
    specialization TEXT NOT NULL,
    birth_date     TEXT NOT NULL,
    hire_date      TEXT NOT NULL
);

-- ------------------------------------------------------------
-- 3. Абонементы участников
-- ------------------------------------------------------------
CREATE TABLE subscriptions (
    id                INTEGER PRIMARY KEY AUTOINCREMENT,
    member_id         INTEGER NOT NULL,
    subscription_type TEXT NOT NULL,
    start_date        TEXT NOT NULL,
    end_date          TEXT NOT NULL,
    price             REAL NOT NULL,

    FOREIGN KEY (member_id) REFERENCES members(id) ON DELETE CASCADE,

    CHECK (subscription_type IN ('single', 'monthly', 'quarterly', 'yearly')),
    CHECK (end_date >= start_date),
    CHECK (price >= 0)
);

-- ------------------------------------------------------------
-- 4. Занятия (расписание групповых тренировок)
-- ------------------------------------------------------------
CREATE TABLE classes (
    id           INTEGER PRIMARY KEY AUTOINCREMENT,
    trainer_id   INTEGER NOT NULL,
    class_name   TEXT NOT NULL,
    class_date   TEXT NOT NULL,
    start_time   TEXT NOT NULL,
    end_time     TEXT NOT NULL,
    max_capacity INTEGER NOT NULL,
    room         TEXT NOT NULL,

    FOREIGN KEY (trainer_id) REFERENCES trainers(id) ON DELETE RESTRICT,

    -- ПРОВЕРКА: количество мест в группе больше 0
    CHECK (max_capacity > 0),
    CHECK (end_time > start_time)
);

-- ------------------------------------------------------------
-- 5. Посещения: групповое занятие ИЛИ самостоятельный зал
-- ------------------------------------------------------------
CREATE TABLE visits (
    id         INTEGER PRIMARY KEY AUTOINCREMENT,
    member_id  INTEGER NOT NULL,
    class_id   INTEGER,
    visit_type TEXT NOT NULL,
    visit_date TEXT NOT NULL,
    status     TEXT NOT NULL DEFAULT 'planned',

    FOREIGN KEY (member_id) REFERENCES members(id) ON DELETE CASCADE,
    FOREIGN KEY (class_id)  REFERENCES classes(id) ON DELETE SET NULL,

    CHECK (visit_type IN ('group_class', 'gym')),
    CHECK (status IN ('planned', 'completed', 'cancelled')),
    CHECK (
        (visit_type = 'group_class' AND class_id IS NOT NULL)
        OR
        (visit_type = 'gym' AND class_id IS NULL)
    ),
    UNIQUE (member_id, class_id)
);

-- ------------------------------------------------------------
-- 6. Оплаты
-- ------------------------------------------------------------
CREATE TABLE payments (
    id              INTEGER PRIMARY KEY AUTOINCREMENT,
    member_id       INTEGER NOT NULL,
    subscription_id INTEGER,
    amount          REAL NOT NULL,
    payment_date    TEXT NOT NULL,
    payment_type    TEXT NOT NULL,
    payment_method  TEXT NOT NULL DEFAULT 'card',

    FOREIGN KEY (member_id) REFERENCES members(id) ON DELETE CASCADE,
    FOREIGN KEY (subscription_id) REFERENCES subscriptions(id) ON DELETE SET NULL,

    CHECK (amount > 0),
    CHECK (payment_type IN ('subscription', 'personal_training', 'extra')),
    CHECK (payment_method IN ('card', 'cash', 'online'))
);

-- ------------------------------------------------------------
-- Индексы
-- ------------------------------------------------------------
CREATE INDEX idx_visits_member_id      ON visits(member_id);
CREATE INDEX idx_visits_class_id       ON visits(class_id);
CREATE INDEX idx_visits_visit_date     ON visits(visit_date);
CREATE INDEX idx_classes_trainer_id    ON classes(trainer_id);
CREATE INDEX idx_classes_class_date    ON classes(class_date);
CREATE INDEX idx_subscriptions_member  ON subscriptions(member_id);
CREATE INDEX idx_payments_member_id    ON payments(member_id);