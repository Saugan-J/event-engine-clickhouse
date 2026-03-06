-- Daily usage summary for billing cycles and historical analysis
-- Optimized for monthly billing queries

CREATE TABLE IF NOT EXISTS usage_summary_daily (
    tenant_id String,
    customer_id String,
    date Date,
    total_tokens UInt64,
    prompt_tokens UInt64,
    completion_tokens UInt64,
    event_count UInt32,
    models Array(String),
    user_ids Array(String)
)
ENGINE = MergeTree()
PARTITION BY toYYYYMM(date)
ORDER BY (tenant_id, customer_id, date)
SETTINGS index_granularity = 8192;

-- Materialized view for daily aggregation from events
CREATE MATERIALIZED VIEW IF NOT EXISTS usage_summary_daily_mv
TO usage_summary_daily
AS
SELECT
    tenant_id,
    customer_id,
    toDate(timestamp) AS date,
    sum(total_tokens) AS total_tokens,
    sum(prompt_tokens) AS prompt_tokens,
    sum(completion_tokens) AS completion_tokens,
    count() AS event_count,
    groupUniqArray(model) AS models,
    groupUniqArray(user_id) AS user_ids
FROM events
GROUP BY
    tenant_id,
    customer_id,
    toDate(timestamp);
