-- Events table for storing raw AI usage events
-- Optimized for time-series queries and customer-based analytics

CREATE TABLE IF NOT EXISTS events (
    tenant_id String,
    user_id String,
    event_id String,
    timestamp DateTime64(3, 'UTC'),
    customer_id String,
    event_name String,
    properties String,
    prompt_tokens UInt32 DEFAULT 0,
    completion_tokens UInt32 DEFAULT 0,
    total_tokens UInt64 DEFAULT 0,
    model LowCardinality(String) DEFAULT ''
)
ENGINE = MergeTree()
PARTITION BY toYYYYMM(timestamp)
ORDER BY (tenant_id, timestamp, customer_id, event_id)
SETTINGS index_granularity = 8192;

-- Index for faster customer_id lookups
CREATE INDEX IF NOT EXISTS idx_customer_id ON events (customer_id) TYPE bloom_filter(0.01) GRANULARITY 4;

-- Index for faster event_name filtering
CREATE INDEX IF NOT EXISTS idx_event_name ON events (event_name) TYPE bloom_filter(0.01) GRANULARITY 4;

-- Index for faster model filtering
CREATE INDEX IF NOT EXISTS idx_model ON events (model) TYPE bloom_filter(0.01) GRANULARITY 4;

-- Raw AI usage events with token counts and metadata
