-- Usage Events table for the Event Engine
-- Matches the Go code's UsageEvent model

CREATE TABLE IF NOT EXISTS usage_events (
    event_id String,
    org_id String,
    user_id String,
    event_type String,
    amount Float64,
    unit String,
    service String,
    timestamp_ms Int64,
    created_at DateTime DEFAULT now(),
    metadata String DEFAULT ''
)
ENGINE = MergeTree()
PARTITION BY toYYYYMM(toDateTime(timestamp_ms / 1000))
ORDER BY (org_id, timestamp_ms, event_id)
SETTINGS index_granularity = 8192;

-- Index for faster org_id lookups
CREATE INDEX IF NOT EXISTS idx_org_id ON usage_events (org_id) TYPE bloom_filter(0.01) GRANULARITY 4;

-- Index for faster event_type filtering
CREATE INDEX IF NOT EXISTS idx_event_type ON usage_events (event_type) TYPE bloom_filter(0.01) GRANULARITY 4;

-- Index for faster service filtering
CREATE INDEX IF NOT EXISTS idx_service ON usage_events (service) TYPE bloom_filter(0.01) GRANULARITY 4;
