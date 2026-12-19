#!/usr/bin/env bash
# ==============================================================================
# Akıllı Kan Bağışı — MySQL Yedek Geri Yükleme (Restore) Betiği
# Kullanım:
#   ./scripts/restore_mysql.sh ./backups/kan_bagisi_db_20261219T030000Z.sql.gz
# ==============================================================================
set -euo pipefail

if [[ $# -lt 1 ]]; then
  echo "Kullanım: $0 <yedek_dosyasi.sql.gz>" >&2
  exit 1
fi

BACKUP_FILE="$1"
CHECKSUM_FILE="${BACKUP_FILE}.sha256"

if [[ ! -f "${BACKUP_FILE}" ]]; then
  echo "[HATA] Yedek dosyası bulunamadı: ${BACKUP_FILE}" >&2
  exit 1
fi

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"

if [[ -f "${PROJECT_ROOT}/.env" ]]; then
  set -a
  # shellcheck disable=SC1091
  source "${PROJECT_ROOT}/.env"
  set +a
fi

MYSQL_CONTAINER="${MYSQL_CONTAINER:-akilli_kan_bagisi_mysql}"
MYSQL_DATABASE="${MYSQL_DATABASE:-kan_bagisi_db}"
MYSQL_USER="${MYSQL_USER:-kan_bagisi_user}"
MYSQL_PASSWORD="${MYSQL_PASSWORD:-}"
MYSQL_HOST="${MYSQL_HOST:-127.0.0.1}"
MYSQL_PORT="${MYSQL_PORT:-3306}"

if [[ -z "${MYSQL_PASSWORD}" ]]; then
  echo "[HATA] MYSQL_PASSWORD ortam değişkeni tanımlı değil." >&2
  exit 1
fi

if [[ -f "${CHECKSUM_FILE}" ]]; then
  echo "[BİLGİ] SHA-256 bütünlük doğrulaması yapılıyor..."
  if command -v sha256sum >/dev/null 2>&1; then
    sha256sum -c "${CHECKSUM_FILE}"
  elif command -v shasum >/dev/null 2>&1; then
    shasum -a 256 -c "${CHECKSUM_FILE}"
  fi
fi

echo "[BİLGİ] Geri yükleme başlatılıyor: ${BACKUP_FILE} -> ${MYSQL_DATABASE}"

if command -v docker >/dev/null 2>&1 && docker ps --format '{{.Names}}' | grep -qx "${MYSQL_CONTAINER}"; then
  gunzip -c "${BACKUP_FILE}" | docker exec -i -e MYSQL_PWD="${MYSQL_PASSWORD}" "${MYSQL_CONTAINER}" \
    mysql -u "${MYSQL_USER}" "${MYSQL_DATABASE}"
else
  gunzip -c "${BACKUP_FILE}" | MYSQL_PWD="${MYSQL_PASSWORD}" mysql \
    -h "${MYSQL_HOST}" -P "${MYSQL_PORT}" \
    -u "${MYSQL_USER}" "${MYSQL_DATABASE}"
fi

echo "[BAŞARILI] Veritabanı geri yükleme tamamlandı: ${MYSQL_DATABASE}"
