#!/bin/bash
# Runs all ClickHouse migrations in order on container start.
# Used by docker-compose via entrypoint override.
set -e

MIGRATIONS_DIR="/migrations"

echo "=== Waiting for ClickHouse to be ready ==="
until clickhouse-client --query "SELECT 1" > /dev/null 2>&1; do
  sleep 1
done

echo "=== Running ClickHouse migrations ==="
for f in $(ls ${MIGRATIONS_DIR}/*.sql 2>/dev/null | sort); do
  echo "  -> $(basename $f)"
  clickhouse-client --multiquery < "$f" || echo "  [WARN] $(basename $f) had errors (may be idempotent, continuing)"
done
echo "=== Migrations complete ==="
