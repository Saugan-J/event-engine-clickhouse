-- Add customer_id column to usage_events table to support 3-tier hierarchy
-- Organization -> Customer -> User

-- Add customer_id column after org_id
ALTER TABLE usage_events ADD COLUMN IF NOT EXISTS customer_id String DEFAULT '' AFTER org_id;

-- Create index for faster customer_id lookups
CREATE INDEX IF NOT EXISTS idx_customer_id ON usage_events (customer_id) 
TYPE bloom_filter(0.01) GRANULARITY 4;

-- Note: To fully optimize queries by customer_id, consider recreating the table with
-- ORDER BY (org_id, customer_id, timestamp_ms, event_id) in production
-- For now, the bloom filter index will help with filtering
