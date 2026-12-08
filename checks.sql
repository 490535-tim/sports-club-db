-- ============================================================
-- Проверочные запросы для базы данных "Спортивный клуб"
-- Файл: checks.sql
-- ============================================================

-- ------------------------------------------------------------
-- 1. Кто сейчас имеет активный абонемент
-- ------------------------------------------------------------
SELECT 
    m.id,
    m.first_name || ' ' || m.last_name AS full_name,
    s.subscription_type,
    s.start_date,
    s.end_date,
    CASE 
        WHEN s.end_date >= date('now') THEN 'Активен'
        ELSE 'Просрочен'
    END AS status
FROM members m
JOIN subscriptions s ON m.id = s.member_id
WHERE s.end_date >= date('now')
ORDER BY s.end_date;

-- ------------------------------------------------------------
-- 2. Сколько людей записано на занятия по датам
-- ------------------------------------------------------------
SELECT 
    c.class_date,
    c.class_name,
    c.start_time || ' - ' || c.end_time AS time_slot,
    t.first_name || ' ' || t.last_name AS trainer,
    COUNT(v.id) AS enrolled_count,
    c.max_capacity,
    c.max_capacity - COUNT(v.id) AS available_spots
FROM classes c
JOIN trainers t ON c.trainer_id = t.id
LEFT JOIN visits v ON c.id = v.class_id AND v.status != 'cancelled'
GROUP BY c.id
ORDER BY c.class_date, c.start_time;

-- ------------------------------------------------------------
-- 3. Список тренеров и какие и когда у них занятия
-- ------------------------------------------------------------
SELECT 
    t.first_name || ' ' || t.last_name AS trainer_name,
    t.specialization,
    c.class_name,
    c.class_date,
    c.start_time || ' - ' || c.end_time AS time_slot,
    c.room
FROM trainers t
LEFT JOIN classes c ON t.id = c.trainer_id
ORDER BY t.last_name, c.class_date, c.start_time;

-- ------------------------------------------------------------
-- 4. Участники, которые давно не посещали клуб (больше 14 дней)
-- ------------------------------------------------------------
SELECT 
    m.id,
    m.first_name || ' ' || m.last_name AS full_name,
    m.email,
    m.phone,
    MAX(v.visit_date) AS last_visit_date,
    CAST(julianday(date('now')) - julianday(MAX(v.visit_date)) AS INTEGER) AS days_ago
FROM members m
LEFT JOIN visits v ON m.id = v.member_id
GROUP BY m.id
HAVING last_visit_date IS NULL 
    OR julianday(date('now')) - julianday(last_visit_date) > 14
ORDER BY days_ago DESC;

-- ------------------------------------------------------------
-- 5. Топ-3 самых популярных занятий
-- ------------------------------------------------------------
SELECT 
    c.class_name,
    COUNT(v.id) AS total_enrollments,
    t.first_name || ' ' || t.last_name AS main_trainer
FROM classes c
JOIN visits v ON c.id = v.class_id AND v.status != 'cancelled'
JOIN trainers t ON c.trainer_id = t.id
GROUP BY c.class_name
ORDER BY total_enrollments DESC
LIMIT 3;

-- ------------------------------------------------------------
-- 6. Сколько клуб заработал по видам абонементов
-- ------------------------------------------------------------
SELECT 
    s.subscription_type,
    COUNT(s.id) AS subscriptions_sold,
    SUM(s.price) AS total_revenue,
    ROUND(AVG(s.price), 2) AS avg_price
FROM subscriptions s
GROUP BY s.subscription_type
ORDER BY total_revenue DESC;

-- ------------------------------------------------------------
-- 7. Конфликты в расписании (пересекающиеся занятия у одного человека)
-- ------------------------------------------------------------
SELECT 
    m.first_name || ' ' || m.last_name AS member_name,
    c1.class_name AS class_1,
    c1.class_date || ' ' || c1.start_time || '-' || c1.end_time AS time_1,
    c2.class_name AS class_2,
    c2.class_date || ' ' || c2.start_time || '-' || c2.end_time AS time_2
FROM visits v1
JOIN visits v2 ON v1.member_id = v2.member_id 
    AND v1.class_id < v2.class_id
    AND v1.visit_date = v2.visit_date
JOIN classes c1 ON v1.class_id = c1.id
JOIN classes c2 ON v2.class_id = c2.id
JOIN members m ON v1.member_id = m.id
WHERE 
    (c1.start_time < c2.end_time AND c1.end_time > c2.start_time)
    AND v1.status != 'cancelled'
    AND v2.status != 'cancelled'
ORDER BY m.last_name, c1.class_date;


-- ------------------------------------------------------------
-- 8. Статистика посещений: групповые занятия vs свободный зал
-- ------------------------------------------------------------
SELECT 
    CASE 
        WHEN visit_type = 'group_class' THEN 'Групповое занятие'
        WHEN visit_type = 'gym' THEN 'Свободный зал'
    END AS visit_category,
    COUNT(*) AS total_visits,
    COUNT(DISTINCT member_id) AS unique_members,
    ROUND(CAST(COUNT(*) AS REAL) / COUNT(DISTINCT member_id), 2) AS avg_visits_per_member
FROM visits
WHERE status != 'cancelled'
GROUP BY visit_type
ORDER BY total_visits DESC;

-- ------------------------------------------------------------
-- 9. Средний чек по типам платежей
-- ------------------------------------------------------------
SELECT 
    payment_type,
    COUNT(*) AS payment_count,
    ROUND(SUM(amount), 2) AS total_amount,
    ROUND(AVG(amount), 2) AS avg_amount,
    ROUND(MIN(amount), 2) AS min_amount,
    ROUND(MAX(amount), 2) AS max_amount
FROM payments
GROUP BY payment_type
ORDER BY total_amount DESC;

-- ------------------------------------------------------------
-- 10. Загрузка тренеров: сколько занятий ведет каждый
-- ------------------------------------------------------------
SELECT 
    t.first_name || ' ' || t.last_name AS trainer_name,
    t.specialization,
    COUNT(c.id) AS total_classes,
    COUNT(DISTINCT c.class_date) AS working_days,
    SUM(c.max_capacity) AS total_capacity,
    (SELECT COUNT(*) FROM visits v 
     JOIN classes c2 ON v.class_id = c2.id 
     WHERE c2.trainer_id = t.id AND v.status != 'cancelled') AS total_students
FROM trainers t
LEFT JOIN classes c ON t.id = c.trainer_id
GROUP BY t.id
ORDER BY total_classes DESC;