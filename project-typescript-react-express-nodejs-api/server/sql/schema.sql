-- =============================================================================
-- UPMS (Urban Planning Management System) - SQLite Database Schema
-- ระบบติดตามงานวางและจัดทำผังเมือง
--
-- Matches the schema created by: server/src/storage/sqlite.ts
-- Runtime mode: In-memory SQLite mockup DB (UPMS_DB_PATH=:memory:)
-- Compatible with: SQLite 3.38+ / Node.js node:sqlite (v22.13+)
-- =============================================================================

PRAGMA foreign_keys = ON;
PRAGMA user_version = 2;

-- -----------------------------------------------------------------------------
-- 1. Metadata & Optimistic Concurrency Counters
-- -----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS metadata (
    key   TEXT PRIMARY KEY,
    value TEXT NOT NULL CHECK (json_valid(value))
);

CREATE TABLE IF NOT EXISTS module_counters (
    kind    TEXT PRIMARY KEY,
    next_id INTEGER NOT NULL CHECK (next_id >= 1)
);

-- -----------------------------------------------------------------------------
-- 2. Core Urban Planning Tables
-- -----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS plans (
    id       INTEGER PRIMARY KEY,
    code     TEXT    NOT NULL UNIQUE,
    position INTEGER NOT NULL,
    payload  TEXT    NOT NULL CHECK (json_valid(payload))
);

CREATE INDEX IF NOT EXISTS idx_plans_position
    ON plans (position);

CREATE INDEX IF NOT EXISTS idx_plans_province
    ON plans (json_extract(payload, '$.provinceId'));

CREATE INDEX IF NOT EXISTS idx_plans_health
    ON plans (json_extract(payload, '$.health'));

CREATE INDEX IF NOT EXISTS idx_plans_stage
    ON plans (json_extract(payload, '$.stage'));

-- Notes attached to each urban plan (cascades on plan delete)
CREATE TABLE IF NOT EXISTS notes (
    id       INTEGER PRIMARY KEY,
    plan_id  INTEGER NOT NULL REFERENCES plans(id) ON DELETE CASCADE,
    position INTEGER NOT NULL,
    payload  TEXT    NOT NULL CHECK (json_valid(payload))
);

CREATE INDEX IF NOT EXISTS idx_notes_plan
    ON notes (plan_id, position);

-- Field-level audit history for each urban plan
CREATE TABLE IF NOT EXISTS plan_history (
    id       INTEGER PRIMARY KEY,
    plan_id  INTEGER NOT NULL REFERENCES plans(id) ON DELETE CASCADE,
    position INTEGER NOT NULL,
    payload  TEXT    NOT NULL CHECK (json_valid(payload))
);

CREATE INDEX IF NOT EXISTS idx_plan_history_plan
    ON plan_history (plan_id, position);

-- File attachments (PNG / JPEG / PDF, max 5 MB each)
CREATE TABLE IF NOT EXISTS attachments (
    id         TEXT    PRIMARY KEY,
    plan_id    INTEGER NOT NULL REFERENCES plans(id) ON DELETE CASCADE,
    name       TEXT    NOT NULL,
    mime_type  TEXT    NOT NULL CHECK (mime_type IN ('image/png', 'image/jpeg', 'application/pdf')),
    size       INTEGER NOT NULL CHECK (size > 0 AND size <= 5242880),
    created_at TEXT    NOT NULL,
    content    BLOB    NOT NULL
);

CREATE INDEX IF NOT EXISTS attachments_plan
    ON attachments (plan_id);

-- -----------------------------------------------------------------------------
-- 3. Reference & System Tables
-- -----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS steps (
    id       INTEGER PRIMARY KEY,
    position INTEGER NOT NULL,
    payload  TEXT    NOT NULL CHECK (json_valid(payload))
);

CREATE TABLE IF NOT EXISTS directories (
    kind     TEXT    NOT NULL,
    id       INTEGER NOT NULL,
    position INTEGER NOT NULL,
    payload  TEXT    NOT NULL CHECK (json_valid(payload)),
    PRIMARY KEY (kind, id)
);

CREATE TABLE IF NOT EXISTS logs (
    id       INTEGER PRIMARY KEY,
    position INTEGER NOT NULL,
    payload  TEXT    NOT NULL CHECK (json_valid(payload))
);

-- Business modules (workflowCases, progressEntries, companies, projects,
-- equipment, inspections, maintenancePlans, committees, _accounts, _sessions, ...)
CREATE TABLE IF NOT EXISTS module_records (
    kind    TEXT    NOT NULL,
    id      INTEGER NOT NULL,
    plan_id INTEGER REFERENCES plans(id) ON DELETE CASCADE,
    payload TEXT    NOT NULL CHECK (json_valid(payload)),
    PRIMARY KEY (kind, id)
);

CREATE INDEX IF NOT EXISTS module_plan
    ON module_records (plan_id);

-- -----------------------------------------------------------------------------
-- 4. Analytical Views (Reporting & Dashboards)
-- -----------------------------------------------------------------------------

-- Flattened read view of urban plans extracted from JSON payload
CREATE VIEW IF NOT EXISTS v_plans_overview AS
SELECT
    p.id,
    p.code,
    json_extract(p.payload, '$.name')            AS name,
    json_extract(p.payload, '$.provinceId')      AS province_id,
    json_extract(p.payload, '$.provinceName')    AS province_name,
    json_extract(p.payload, '$.regionId')        AS region_id,
    json_extract(p.payload, '$.regionName')      AS region_name,
    json_extract(p.payload, '$.kethId')          AS keth_id,
    json_extract(p.payload, '$.stage')           AS stage,
    json_extract(p.payload, '$.category')        AS category,
    json_extract(p.payload, '$.effectiveStatus') AS effective_status,
    json_extract(p.payload, '$.currentStep')     AS current_step,
    json_extract(p.payload, '$.health')          AS health,
    json_extract(p.payload, '$.delayDays')       AS delay_days,
    json_extract(p.payload, '$.budgetYear')      AS budget_year,
    json_extract(p.payload, '$.owner')           AS owner,
    json_extract(p.payload, '$.operator')        AS operator,
    json_extract(p.payload, '$.isEec')           AS is_eec,
    json_extract(p.payload, '$.updatedAt')       AS updated_at
FROM plans p;

-- Regional progress summary with conditional aggregation
CREATE VIEW IF NOT EXISTS v_region_summary AS
SELECT
    region_id,
    region_name,
    COUNT(*)                                                AS total_plans,
    SUM(CASE WHEN health = 'on_track'       THEN 1 ELSE 0 END) AS on_track_count,
    SUM(CASE WHEN health = 'slight_delay'   THEN 1 ELSE 0 END) AS slight_delay_count,
    SUM(CASE WHEN health = 'moderate_delay' THEN 1 ELSE 0 END) AS moderate_delay_count,
    SUM(CASE WHEN health = 'severe_delay'   THEN 1 ELSE 0 END) AS severe_delay_count,
    SUM(CASE WHEN health = 'unscheduled'    THEN 1 ELSE 0 END) AS unscheduled_count,
    ROUND(AVG(delay_days), 1)                               AS avg_delay_days
FROM v_plans_overview
GROUP BY region_id, region_name
ORDER BY region_id;

-- -----------------------------------------------------------------------------
-- 5. Example Analytical Queries (Reference)
-- -----------------------------------------------------------------------------

-- Q1: Top 10 most delayed plans with note and attachment counts (LEFT JOIN + GROUP BY)
/*
SELECT
    v.code,
    v.name,
    v.province_name,
    v.region_name,
    v.current_step,
    v.delay_days,
    COUNT(DISTINCT n.id) AS note_count,
    COUNT(DISTINCT a.id) AS attachment_count
FROM v_plans_overview v
LEFT JOIN notes n       ON n.plan_id = v.id
LEFT JOIN attachments a ON a.plan_id = v.id
WHERE v.delay_days > 0
GROUP BY v.id
ORDER BY v.delay_days DESC
LIMIT 10;
*/

-- Q2: Rank delayed plans within each region using a CTE and window function
/*
WITH ranked_delays AS (
    SELECT
        region_name,
        code,
        name,
        delay_days,
        ROW_NUMBER() OVER (
            PARTITION BY region_id
            ORDER BY delay_days DESC, code ASC
        ) AS region_rank
    FROM v_plans_overview
    WHERE delay_days > 0
)
SELECT region_name, region_rank, code, name, delay_days
FROM ranked_delays
WHERE region_rank <= 3
ORDER BY region_name, region_rank;
*/

-- Q3: Plans by budget year and current step distribution
/*
SELECT
    budget_year,
    current_step,
    COUNT(*) AS plan_count,
    ROUND(COUNT(*) * 100.0 / SUM(COUNT(*)) OVER (PARTITION BY budget_year), 2) AS pct_of_year
FROM v_plans_overview
GROUP BY budget_year, current_step
ORDER BY budget_year DESC, current_step ASC;
*/
