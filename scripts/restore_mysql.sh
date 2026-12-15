#!/usr/bin/env bash
set -euo pipefail

if [ $# -lt 1 ]; then
  echo "Kullanım: $0 <yedek_dosyasi.sql.gz>"
  exit 1
fi

BACKUP_FILE="$1"
DB_NAME="${MYSQL_DATABASE:-akilli_kan_bagisi}"
DB_USER="${MYSQL_USER:-kanbagisi}"

gunzip -c "$BACKUP_FILE" | mysql -h "${MYSQL_HOST:-127.0.0.1}" -P "${MYSQL_PORT:-3306}" -u "$DB_USER" -p"${MYSQL_PASSWORD:-}" "$DB_NAME"
echo "Geri yükleme tamamlandi: $BACKUP_FILE"
