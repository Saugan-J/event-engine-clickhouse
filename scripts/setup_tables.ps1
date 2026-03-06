# Setup ClickHouse Tables (PowerShell)
# This script creates all necessary tables and materialized views

param(
    [string]$ClickHouseHost = "localhost",
    [string]$ClickHousePort = "9000",
    [string]$ClickHouseDB = "event_engine"
)

$ErrorActionPreference = "Stop"

Write-Host "Setting up ClickHouse tables on ${ClickHouseHost}:${ClickHousePort}" -ForegroundColor Cyan

# Get all migration files in order
$migrationFiles = Get-ChildItem -Path "migrations\*.sql" | Sort-Object Name

foreach ($file in $migrationFiles) {
    Write-Host "`nRunning migration: $($file.Name)" -ForegroundColor Yellow
    
    $query = Get-Content $file.FullName -Raw
    
    try {
        & docker exec event-engine-clickhouse clickhouse-client `
            --database=$ClickHouseDB `
            --query=$query
        
        Write-Host "✓ Migration $($file.Name) completed successfully" -ForegroundColor Green
    }
    catch {
        Write-Host "✗ Migration $($file.Name) failed: $_" -ForegroundColor Red
        exit 1
    }
}

Write-Host "`nAll migrations completed successfully!" -ForegroundColor Green
