# Canlı Ortam İzleme, Loglama ve Yedekleme Kılavuzu

## 1. Yapılandırılmış JSON Loglama ve Request ID
- `backend/app/core/monitoring.py` içerisindeki `ObservabilityMiddleware`, her HTTP isteğine benzersiz `X-Request-ID` atar (istemci geçerli bir `X-Request-ID` gönderdiyse korur) ve yanıt başlıklarına `X-Request-ID` ile `X-Process-Time-Ms` ekler.
- Tüm uygulama logları `JsonLogFormatter` ile tek satırlı JSON formatında üretilir (`timestamp`, `level`, `logger`, `request_id`, `method`, `path`, `status_code`, `duration_ms`).
- **KVKK Uyumluluğu:** `Authorization` başlığı, parola, telefon ve açık adres gibi hassas veriler loglara yazılmaz.

## 2. Sistem Sağlığı (`/health`) ve Performans Metrikleri (`/metrics`)
- `GET /health`: Servis durumu, sürüm, ortam, `uptime_seconds` ve `sentry_enabled` bilgisini JSON olarak döner. Docker `HEALTHCHECK` ve load balancer probe'ları bu uç noktayı kullanır.
- `GET /metrics`: Prometheus uyumlu metrikleri (`text/plain; version=0.0.4`) sunar:
  - `akb_process_uptime_seconds`
  - `akb_http_requests_total`
  - `akb_http_errors_4xx_total`
  - `akb_http_errors_5xx_total`
  - `akb_http_request_duration_ms_sum`
  - `akb_http_requests_by_route_total{method,path,status}`

## 3. Hata Takibi (Sentry)
- `.env` dosyasında `SENTRY_DSN` tanımlandığında `init_sentry()` otomatik olarak `sentry-sdk` (`FastApiIntegration`, `send_default_pii=False`) ile aktifleşir.
- `SENTRY_DSN` boş bırakıldığında uygulama hatasız çalışmaya devam eder ve yerel `MetricsCollector` üzerinden 5xx/istisna takibini sürdürür.

## 4. Otomatik Günlük Yedekleme ve Geri Yükleme
- **Üretim (MySQL):**
  - Günlük yedekleme betiği: `scripts/backup_mysql.sh` (`mysqldump --single-transaction` + `gzip -9` + `sha256sum` + `BACKUP_RETENTION_DAYS` temizliği).
  - Geri yükleme betiği: `scripts/restore_mysql.sh <yedek.sql.gz>` (önce SHA-256 doğrulaması yapar).
  - Örnek `crontab`:
    ```cron
    0 3 * * * /opt/akilli-kan-bagisi/scripts/backup_mysql.sh >> /var/log/akb_backup.log 2>&1
    ```
- **Yerel / Test (SQLite):**
  - `python scripts/db_backup_tool.py backup --source backend/kan_bagisi.db --output-dir ./backups`
  - `python scripts/db_backup_tool.py restore --backup-file ./backups/<dosya>.sqlite.gz --target backend/kan_bagisi.db`
