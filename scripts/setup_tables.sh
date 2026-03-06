#!/bin/bash

# Setup ClickHouse Tables
# This script creates all necessary tables and materialized views

set -e

CLICKHOUSE_HOST="${CLICKHOUSE_HOST:-localhost}"
CLICKHOUSE_PORT="${CLICKHOUSE_PORT:-9000}"
CLICKHOUSE_DB="${CLICKHOUSE_DB:-event_engine}"

echo "Setting up ClickHouse tables on ${CLICKHOUSE_HOST}:${CLICKHOUSE_PORT}"

# Run all migration files in order
for file in migrations/*.sql; do
    echo "Running migration: $file"
    clickhouse-client --host="${CLICKHOUSE_HOST}" \
                      --port="${CLICKHOUSE_PORT}" \
                      --database="${CLICKHOUSE_DB}" \
                      --queries-file="$file"
    
    if [ $? -eq 0 ]; then
        echo "✓ Migration $file completed successfully"
    else
        echo "✗ Migration $file failed"
        exit 1
    fi
done

echo "All migrations completed successfully!"
