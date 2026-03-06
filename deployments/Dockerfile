FROM clickhouse/clickhouse-server:24.1-alpine

# Copy custom configurations
COPY config/*.xml /etc/clickhouse-server/config.d/

# Copy migration scripts
COPY migrations/*.sql /docker-entrypoint-initdb.d/

# Expose ports
EXPOSE 8123 9000

# Set environment variables
ENV CLICKHOUSE_DB=event_engine \
    CLICKHOUSE_USER=default \
    CLICKHOUSE_PASSWORD=""

# Health check
HEALTHCHECK --interval=10s --timeout=5s --retries=5 \
  CMD clickhouse-client --query "SELECT 1"

# Start ClickHouse
CMD ["/usr/bin/clickhouse-server", "--config-file=/etc/clickhouse-server/config.xml"]
