-- Hourly usage summary for longer-term analytics
-- Reduces query load for dashboard and reporting

CREATE TABLE IF NOT EXISTS usage_summary_hourly (
    tenant_id String,
    user_id String,
    window_start DateTime,
    window_end DateTime,
    total_tokens UInt64,
    prompt_tokens UInt64,
    completion_tokens UInt64,
    event_count UInt32,
    models Array(String),
    customer_ids Array(String)
)
ENGINE = MergeTree()
PARTITION BY toYYYYMM(window_start)
ORDER BY (tenant_id, user_id, window_start)
SETTINGS index_granularity = 8192;

-- Materialized view for hourly aggregation from events
CREATE MATERIALIZED VIEW IF NOT EXISTS usage_summary_hourly_mv
TO usage_summary_hourly
AS
SELECT
    tenant_id,
    user_id,
    toStartOfHour(timestamp) AS window_start,
    toStartOfHour(timestamp) + INTERVAL 1 HOUR AS window_end,
    sum(total_tokens) AS total_tokens,
    sum(prompt_tokens) AS prompt_tokens,
    sum(completion_tokens) AS completion_tokens,
    count() AS event_count,
    groupUniqArray(model) AS models,
    groupUniqArray(customer_id) AS customer_ids
FROM events
GROUP BY
    tenant_id,
    user_id,
    toStartOfHour(timestamp);
