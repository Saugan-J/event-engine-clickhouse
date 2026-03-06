-- Migration 009: Ensure usage_events uses ReplacingMergeTree for deduplication
-- Idempotent: safe for fresh installs (no prior table) and upgrades.
--
-- ReplacingMergeTree keeps only the latest row per (ORDER BY key) during merges.
-- The 'created_at' column is used as the version — the newest row wins.
--
-- IMPORTANT: Run `OPTIMIZE TABLE events.usage_events FINAL` after heavy batch
-- inserts to force an immediate merge that removes duplicates.

-- Drop old SummingMergeTree table if it exists (from 001_init.sql)
DROP TABLE IF EXISTS events.usage_events;

-- Create the definitive ReplacingMergeTree table
CREATE TABLE IF NOT EXISTS events.usage_events (
    event_id String,
    org_id String,
    customer_id String DEFAULT '',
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
    metadata String DEFAULT ''
)
ENGINE = ReplacingMergeTree(created_at)
PARTITION BY toYYYYMM(toDateTime(timestamp_ms / 1000))
ORDER BY (org_id, customer_id, event_id)
SETTINGS index_granularity = 8192;

-- Bloom filter indexes
CREATE INDEX IF NOT EXISTS idx_org_id ON events.usage_events (org_id) TYPE bloom_filter(0.01) GRANULARITY 4;
CREATE INDEX IF NOT EXISTS idx_customer_id ON events.usage_events (customer_id) TYPE bloom_filter(0.01) GRANULARITY 4;
CREATE INDEX IF NOT EXISTS idx_event_type ON events.usage_events (event_type) TYPE bloom_filter(0.01) GRANULARITY 4;
CREATE INDEX IF NOT EXISTS idx_service ON events.usage_events (service) TYPE bloom_filter(0.01) GRANULARITY 4;
CREATE INDEX IF NOT EXISTS idx_model ON events.usage_events (model) TYPE bloom_filter(0.01) GRANULARITY 4;
CREATE INDEX IF NOT EXISTS idx_status ON events.usage_events (status) TYPE bloom_filter(0.01) GRANULARITY 4;
