-- ClickHouse Schema for Event Engine
-- Cold Path: Event logs & audit trail with SummingMergeTree for aggregation

-- Create database
CREATE DATABASE IF NOT EXISTS events;

-- Raw events table with SummingMergeTree engine
-- This automatically aggregates rows with the same sorting key during merges
CREATE TABLE IF NOT EXISTS events.usage_events
(
    event_id String,
    org_id String,
    customer_id String,
    user_id String,
    event_type String,
    model String,
    input_tokens Int32,
    output_tokens Int32,
    latency String,
    cost String,
    status String,
    service String,
    timestamp_ms Int64,
    created_at DateTime DEFAULT now(),
    
    -- Aggregation column (summed during merges)
    event_count UInt64 DEFAULT 1
)
ENGINE = SummingMergeTree(event_count)
PARTITION BY toYYYYMM(created_at)
ORDER BY (org_id, event_type, toDate(created_at), event_id)
TTL created_at + INTERVAL 365 DAY
SETTINGS index_granularity = 8192;

-- Materialized view for real-time aggregations by org and day
CREATE MATERIALIZED VIEW IF NOT EXISTS events.daily_usage_mv
ENGINE = SummingMergeTree()
PARTITION BY toYYYYMM(date)
ORDER BY (org_id, event_type, date)
AS SELECT
    org_id,
    event_type,
    toDate(fromUnixTimestamp64Milli(timestamp_ms)) as date,
    sum(input_tokens + output_tokens) as total_tokens,
    sum(input_tokens) as total_input_tokens,
    sum(output_tokens) as total_output_tokens,
    count() as event_count
FROM events.usage_events
GROUP BY org_id, event_type, date;

-- Materialized view for hourly aggregations
CREATE MATERIALIZED VIEW IF NOT EXISTS events.hourly_usage_mv
ENGINE = SummingMergeTree()
PARTITION BY toYYYYMMDD(hour)
ORDER BY (org_id, event_type, hour)
TTL hour + INTERVAL 30 DAY
AS SELECT
    org_id,
    event_type,
    toStartOfHour(fromUnixTimestamp64Milli(timestamp_ms)) as hour,
    sum(input_tokens + output_tokens) as total_tokens,
    sum(input_tokens) as total_input_tokens,
    sum(output_tokens) as total_output_tokens,
    count() as event_count
FROM events.usage_events
GROUP BY org_id, event_type, hour;

-- User-level aggregation view
CREATE MATERIALIZED VIEW IF NOT EXISTS events.user_usage_mv
ENGINE = SummingMergeTree()
PARTITION BY toYYYYMM(date)
ORDER BY (org_id, user_id, event_type, date)
AS SELECT
    org_id,
    user_id,
    event_type,
    toDate(fromUnixTimestamp64Milli(timestamp_ms)) as date,
    sum(input_tokens + output_tokens) as total_tokens,
    sum(input_tokens) as total_input_tokens,
    sum(output_tokens) as total_output_tokens,
    count() as event_count
FROM events.usage_events
GROUP BY org_id, user_id, event_type, date;

-- Service-level aggregation view
CREATE MATERIALIZED VIEW IF NOT EXISTS events.service_usage_mv
ENGINE = SummingMergeTree()
PARTITION BY toYYYYMM(date)
ORDER BY (org_id, service, date)
AS SELECT
    org_id,
    service,
    toDate(fromUnixTimestamp64Milli(timestamp_ms)) as date,
    sum(input_tokens + output_tokens) as total_tokens,
    sum(input_tokens) as total_input_tokens,
    sum(output_tokens) as total_output_tokens,
    count() as event_count
FROM events.usage_events
GROUP BY org_id, service, date;
