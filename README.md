# Event Engine - ClickHouse

Analytics database infrastructure for the Event Engine platform.

## Overview

This repository contains all ClickHouse-related configurations, migrations, and deployment files for the Event Engine analytics database.

## Features

- **High-Performance Analytics**: Columnar storage optimized for analytical queries
- **Real-time Aggregations**: Materialized views for fast metric calculations
- **Event Storage**: Optimized schema for high-volume event ingestion
- **Retention Policies**: Automated data lifecycle management

## Database Schema

### Tables

1. **events** - Raw event storage
   - High-volume event ingestion
   - Partitioned by date
   - TTL: 30 days

2. **usage_events** - Usage tracking events
   - Customer usage metrics
   - Linked to billing calculations

3. **usage_summary_1min** - 1-minute aggregations
4. **usage_summary_hourly** - Hourly aggregations
5. **usage_summary_daily** - Daily aggregations

## Quick Start

### Prerequisites
- Docker & Docker Compose
- ClickHouse Client (optional, for CLI access)

### 1. Start ClickHouse

```bash
cd deployments
docker-compose up -d
```

### 2. Run Migrations

**Using PowerShell**:
```powershell
cd scripts
.\setup_tables.ps1
```

**Using Bash**:
```bash
cd scripts
./setup_tables.sh
```

### 3. Verify Installation

```bash
docker exec -it event-engine-clickhouse clickhouse-client

# Inside ClickHouse client:
SHOW DATABASES;
USE event_engine;
SHOW TABLES;
```

## Migrations

Migrations are located in the `migrations/` directory and are executed in order:

1. `001_init.sql` - Database initialization
2. `002_events_table.sql` - Raw events table
3. `003_usage_summary_1min.sql` - 1-minute aggregation table
4. `004_usage_summary_hourly.sql` - Hourly aggregation table
5. `005_usage_summary_daily.sql` - Daily aggregation table
6. `006_usage_events_table.sql` - Usage events table
7. `007_update_usage_events_schema.sql` - Schema updates
8. `008_add_customer_id_to_usage_events.sql` - Add customer_id column

### Adding New Migrations

1. Create a new file: `migrations/00X_description.sql`
2. Follow naming convention: `XXX_description.sql`
3. Test locally before committing
4. Run migration script

## Configuration

Configuration files are in the `config/` directory:

- `performance.xml` - Performance tuning settings
- Custom settings can be added as needed

## Docker Compose

The `docker-compose.yml` provides:
- ClickHouse server with persistent storage
- Network integration with other services
- Health checks
- Optimized ulimits for production

## Accessing ClickHouse

### HTTP Interface (Port 8123)

```bash
curl 'http://localhost:8123/?query=SELECT%201'
```

### Native Client (Port 9000)

```bash
docker exec -it event-engine-clickhouse clickhouse-client
```

### From Application Code

```go
// Go example
clickhouse.Open(&clickhouse.Options{
    Addr: []string{"localhost:9000"},
    Auth: clickhouse.Auth{
        Database: "event_engine",
        Username: "default",
        Password: "",
    },
})
```

## Performance Tuning

### Key Settings

- **Max Connections**: 4096
- **Max Concurrent Queries**: 100
- **Memory Usage**: 80% of RAM
- **Compression**: LZ4 for optimal balance
- **Background Pool**: 16 threads

### Query Optimization

1. Use materialized views for pre-aggregated data
2. Partition tables by date for better pruning
3. Use appropriate indices (primary key, skip indices)
4. Monitor query performance with `system.query_log`

## Monitoring

### Query Log

```sql
SELECT 
    query_duration_ms,
    query,
    user,
    query_start_time
FROM system.query_log
WHERE type = 'QueryFinish'
ORDER BY query_start_time DESC
LIMIT 10;
```

### Table Sizes

```sql
SELECT 
    table,
    formatReadableSize(sum(bytes)) AS size
FROM system.parts
WHERE database = 'event_engine'
GROUP BY table
ORDER BY sum(bytes) DESC;
```

## Backup & Restore

### Backup

```bash
docker exec event-engine-clickhouse clickhouse-backup create
```

### Restore

```bash
docker exec event-engine-clickhouse clickhouse-backup restore <backup_name>
```

## Integration

This repository is used by:
- **event-engine-core**: Application writes events
- **event-engine-flink**: Stream processing writes aggregations
- Analytics dashboards read from aggregated tables

## Troubleshooting

### Container won't start

```bash
docker logs event-engine-clickhouse
```

### Connection refused

Check if port 9000 is exposed:
```bash
docker ps | grep clickhouse
```

### Slow queries

Enable query profiling:
```sql
SET send_logs_level = 'trace';
```

## Production Considerations

1. **Replication**: Set up cluster with replicas
2. **Sharding**: Distribute data across multiple nodes
3. **Backup**: Schedule regular backups
4. **Monitoring**: Set up Prometheus + Grafana
5. **Security**: Enable authentication and SSL

## License

Proprietary - Pente AI
