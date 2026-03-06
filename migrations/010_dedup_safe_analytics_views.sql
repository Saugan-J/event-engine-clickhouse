-- Migration 010: Dedup-safe analytics views on top of events.usage_events
--
-- Purpose:
-- 1) Provide a canonical deduplicated event stream for analytics queries.
-- 2) Ensure restart/replay duplicates do not inflate business metrics.
-- 3) Keep ingest path fast while analytics stays correct.
--
-- Notes:
-- - Source table events.usage_events uses ReplacingMergeTree(created_at).
-- - ReplacingMergeTree deduplicates during merges; these views deduplicate at query time.
-- - Recommended dashboard/query source: *_dedup_v views below.

CREATE DATABASE IF NOT EXISTS events;

-- ---------------------------------------------------------------------------
-- Canonical deduplicated event view (latest row per dedup key wins)
-- Dedup key: (org_id, customer_id, event_id)
-- ---------------------------------------------------------------------------
CREATE OR REPLACE VIEW events.usage_events_dedup_v AS
SELECT
    org_id,
    customer_id,
    event_id,
    argMax(user_id, created_at)       AS user_id,
    argMax(event_type, created_at)    AS event_type,
    argMax(model, created_at)         AS model,
    argMax(input_tokens, created_at)  AS input_tokens,
    argMax(output_tokens, created_at) AS output_tokens,
    argMax(latency, created_at)       AS latency,
    argMax(cost, created_at)          AS cost,
    argMax(status, created_at)        AS status,
    argMax(service, created_at)       AS service,
    argMax(timestamp_ms, created_at)  AS timestamp_ms,
    max(created_at)                   AS latest_created_at,
    argMax(metadata, created_at)      AS metadata
FROM events.usage_events
GROUP BY
    org_id,
    customer_id,
    event_id;

-- ---------------------------------------------------------------------------
-- Dedup-safe 1-minute usage summary view
-- ---------------------------------------------------------------------------
CREATE OR REPLACE VIEW events.usage_summary_1min_dedup_v AS
SELECT
    org_id,
    user_id,
    toStartOfMinute(toDateTime(timestamp_ms / 1000)) AS window_start,
    toStartOfMinute(toDateTime(timestamp_ms / 1000)) + INTERVAL 1 MINUTE AS window_end,
    sum(toUInt64(input_tokens + output_tokens)) AS total_tokens,
    sum(toUInt64(input_tokens)) AS prompt_tokens,
    sum(toUInt64(output_tokens)) AS completion_tokens,
    count() AS event_count,
    groupUniqArray(model) AS models,
    groupUniqArray(customer_id) AS customer_ids
FROM events.usage_events_dedup_v
GROUP BY
    org_id,
    user_id,
    window_start;

-- ---------------------------------------------------------------------------
-- Dedup-safe hourly usage summary view
-- ---------------------------------------------------------------------------
CREATE OR REPLACE VIEW events.usage_summary_hourly_dedup_v AS
SELECT
    org_id,
    user_id,
    toStartOfHour(toDateTime(timestamp_ms / 1000)) AS window_start,
    toStartOfHour(toDateTime(timestamp_ms / 1000)) + INTERVAL 1 HOUR AS window_end,
    sum(toUInt64(input_tokens + output_tokens)) AS total_tokens,
    sum(toUInt64(input_tokens)) AS prompt_tokens,
    sum(toUInt64(output_tokens)) AS completion_tokens,
    count() AS event_count,
    groupUniqArray(model) AS models,
    groupUniqArray(customer_id) AS customer_ids
FROM events.usage_events_dedup_v
GROUP BY
    org_id,
    user_id,
    window_start;

-- ---------------------------------------------------------------------------
-- Dedup-safe daily usage summary view
-- ---------------------------------------------------------------------------
CREATE OR REPLACE VIEW events.usage_summary_daily_dedup_v AS
SELECT
    org_id,
    customer_id,
    toDate(toDateTime(timestamp_ms / 1000)) AS date,
    sum(toUInt64(input_tokens + output_tokens)) AS total_tokens,
    sum(toUInt64(input_tokens)) AS prompt_tokens,
    sum(toUInt64(output_tokens)) AS completion_tokens,
    count() AS event_count,
    groupUniqArray(model) AS models,
    groupUniqArray(user_id) AS user_ids
FROM events.usage_events_dedup_v
GROUP BY
    org_id,
    customer_id,
    date;

-- ---------------------------------------------------------------------------
-- Optional validation queries
-- ---------------------------------------------------------------------------
-- Duplicate rate (raw vs dedup):
-- SELECT
--   count() AS raw_count,
--   (SELECT count() FROM events.usage_events_dedup_v) AS dedup_count,
--   raw_count - dedup_count AS duplicate_rows,
--   round((duplicate_rows / raw_count) * 100, 4) AS duplicate_pct
-- FROM events.usage_events;

-- Compare current daily table vs dedup-safe daily view:
-- SELECT
--   d.org_id,
--   d.customer_id,
--   d.date,
--   d.event_count AS dedup_event_count,
--   t.event_count AS current_table_event_count,
--   (t.event_count - d.event_count) AS delta
-- FROM events.usage_summary_daily_dedup_v d
-- LEFT JOIN events.usage_summary_daily t
--   ON t.tenant_id = d.org_id
--  AND t.customer_id = d.customer_id
--  AND t.date = d.date
-- WHERE d.date >= today() - 7
-- ORDER BY d.date DESC, d.org_id, d.customer_id;
