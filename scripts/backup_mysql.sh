#!/usr/bin/env bash
set -euo pipefail

BACKUP_DIR="${BACKUP_DIR:-./backups}"
TIMESTAMP="$(date +%Y%m%d_%H%M%S)"
DB_NAME="${MYSQL_DATABASE:-akilli_kan_bagisi}"
DB_USER="${MYSQL_USER:-kanbagisi}"

mkdir -p "$BACKUP_DIR"
BACKUP_FILE="$BACKUP_DIR/${DB_NAME}_${TIMESTAMP}.sql.gz"

mysqldump -h "${MYSQL_HOST:-127.0.0.1}" -P "${MYSQL_PORT:-3306}" -u "$DB_USER" -p"${MYSQL_PASSWORD:-}" "$DB_NAME" | gzip > "$BACKUP_FILE"
echo "Yedekleme tamamlandi: $BACKUP_FILE"
