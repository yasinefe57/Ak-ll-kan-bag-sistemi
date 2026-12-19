#!/usr/bin/env bash
# ==============================================================================
# Akıllı Kan Bağışı — MySQL Otomatik Günlük Yedekleme Betiği
# Kullanım (cron örneği — her gece 03:00):
#   0 3 * * * /path/to/scripts/backup_mysql.sh >> /var/log/akb_backup.log 2>&1
# ==============================================================================
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"

if [[ -f "${PROJECT_ROOT}/.env" ]]; then
  set -a
  # shellcheck disable=SC1091
  source "${PROJECT_ROOT}/.env"
  set +a
fi

BACKUP_DIR="${BACKUP_DIR:-${PROJECT_ROOT}/backups}"
BACKUP_RETENTION_DAYS="${BACKUP_RETENTION_DAYS:-14}"
MYSQL_CONTAINER="${MYSQL_CONTAINER:-akilli_kan_bagisi_mysql}"
MYSQL_DATABASE="${MYSQL_DATABASE:-kan_bagisi_db}"
MYSQL_USER="${MYSQL_USER:-kan_bagisi_user}"
MYSQL_PASSWORD="${MYSQL_PASSWORD:-}"
MYSQL_HOST="${MYSQL_HOST:-127.0.0.1}"
MYSQL_PORT="${MYSQL_PORT:-3306}"

if [[ -z "${MYSQL_PASSWORD}" ]]; then
  echo "[HATA] MYSQL_PASSWORD ortam değişkeni tanımlı değil (.env dosyasını kontrol edin)." >&2
  exit 1
fi

mkdir -p "${BACKUP_DIR}"
TIMESTAMP="$(date -u +%Y%m%dT%H%M%SZ)"
BACKUP_FILE="${BACKUP_DIR}/${MYSQL_DATABASE}_${TIMESTAMP}.sql.gz"
CHECKSUM_FILE="${BACKUP_FILE}.sha256"

echo "[BİLGİ] Yedekleme başlatılıyor: ${BACKUP_FILE}"

if command -v docker >/dev/null 2>&1 && docker ps --format '{{.Names}}' | grep -qx "${MYSQL_CONTAINER}"; then
  docker exec -e MYSQL_PWD="${MYSQL_PASSWORD}" "${MYSQL_CONTAINER}" \
    mysqldump --single-transaction --routines --triggers --quick \
    -u "${MYSQL_USER}" "${MYSQL_DATABASE}" | gzip -9 > "${BACKUP_FILE}"
else
  MYSQL_PWD="${MYSQL_PASSWORD}" mysqldump \
    --single-transaction --routines --triggers --quick \
    -h "${MYSQL_HOST}" -P "${MYSQL_PORT}" \
    -u "${MYSQL_USER}" "${MYSQL_DATABASE}" | gzip -9 > "${BACKUP_FILE}"
fi

if [[ ! -s "${BACKUP_FILE}" ]]; then
  echo "[HATA] Yedek dosyası boş oluşturuldu: ${BACKUP_FILE}" >&2
  rm -f "${BACKUP_FILE}"
  exit 1
fi

if command -v sha256sum >/dev/null 2>&1; then
  sha256sum "${BACKUP_FILE}" > "${CHECKSUM_FILE}"
elif command -v shasum >/dev/null 2>&1; then
  shasum -a 256 "${BACKUP_FILE}" > "${CHECKSUM_FILE}"
fi

echo "[BİLGİ] Eski yedekler temizleniyor (${BACKUP_RETENTION_DAYS} günden eski)..."
find "${BACKUP_DIR}" -type f \( -name "${MYSQL_DATABASE}_*.sql.gz" -o -name "${MYSQL_DATABASE}_*.sql.gz.sha256" \) \
  -mtime +"${BACKUP_RETENTION_DAYS}" -delete

echo "[BAŞARILI] Yedekleme tamamlandı: ${BACKUP_FILE}"
