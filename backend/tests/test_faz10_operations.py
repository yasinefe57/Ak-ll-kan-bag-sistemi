from __future__ import annotations

import contextlib
import json
import logging
import sqlite3
import sys
from pathlib import Path

import pytest
from fastapi import FastAPI
from fastapi.testclient import TestClient

from app.core.monitoring import (
    JsonLogFormatter,
    ObservabilityMiddleware,
    init_sentry,
    metrics_collector,
    sanitize_request_id,
)
from app.main import app

REPO_ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(REPO_ROOT / "scripts"))
import db_backup_tool  # noqa: E402

client = TestClient(app)


@pytest.fixture(autouse=True)
def _reset_metrics() -> None:
    metrics_collector.reset()


def test_request_id_generation_and_propagation() -> None:
    # Sunucu tarafı otomatik Request ID üretimi
    r1 = client.get("/health")
    assert r1.status_code == 200
    assert "X-Request-ID" in r1.headers
    assert len(r1.headers["X-Request-ID"]) == 32
    assert "X-Process-Time-Ms" in r1.headers

    # İstemcinin geçerli X-Request-ID başlığını koruma
    custom_id = "req-faz10-trace-001"
    r2 = client.get("/health", headers={"X-Request-ID": custom_id})
    assert r2.status_code == 200
    assert r2.headers["X-Request-ID"] == custom_id

    # Geçersiz karakterli Request ID temizlenip yenilenir
    sanitized = sanitize_request_id("bad id with spaces\r\n")
    assert len(sanitized) == 32


def test_structured_json_log_formatter() -> None:
    formatter = JsonLogFormatter()
    record = logging.LogRecord(
        name="akilli_kan_bagisi",
        level=logging.INFO,
        pathname=__file__,
        lineno=10,
        msg="Test isteği",
        args=(),
        exc_info=None,
    )
    record.request_id = "trace-json-123"
    record.method = "GET"
    record.path = "/health"
    record.status_code = 200
    record.duration_ms = 1.42

    parsed = json.loads(formatter.format(record))
    assert parsed["level"] == "INFO"
    assert parsed["request_id"] == "trace-json-123"
    assert parsed["method"] == "GET"
    assert parsed["path"] == "/health"
    assert parsed["status_code"] == 200
    assert parsed["duration_ms"] == 1.42
    assert "timestamp" in parsed


def test_health_and_prometheus_metrics_endpoints() -> None:
    login_resp = client.post(
        "/auth/login",
        json={"email": "admin@kanbagisi.org", "password": "Admin1234!"},
    )
    assert login_resp.status_code == 200
    admin_token = login_resp.json()["access_token"]
    metrics_collector.reset()

    health_resp = client.get("/health")
    assert health_resp.status_code == 200
    health_data = health_resp.json()
    assert health_data["status"] == "ok"
    assert health_data["version"] == "1.0.0"
    assert "uptime_seconds" in health_data
    assert health_data["checks"]["api"] == "ok"

    # Bir 404 isteği oluşturarak 4xx sayacını doğrula
    not_found = client.get("/olmayan-uc-nokta")
    assert not_found.status_code == 404

    metrics_resp = client.get(
        "/metrics",
        headers={"Authorization": f"Bearer {admin_token}"},
    )
    assert metrics_resp.status_code == 200
    assert "text/plain" in metrics_resp.headers["content-type"]
    body = metrics_resp.text
    assert "akb_http_requests_total 2" in body
    assert "akb_http_errors_4xx_total 1" in body
    assert 'path="/health",status="200"' in body


def test_sentry_safe_init_and_unhandled_exception_tracking() -> None:
    assert init_sentry(dsn="", environment="test") is False

    isolated_app = FastAPI()
    isolated_app.add_middleware(ObservabilityMiddleware)

    @isolated_app.get("/boom")
    async def boom() -> dict[str, str]:
        raise RuntimeError("Simüle edilmiş canlı hata")

    isolated_client = TestClient(isolated_app, raise_server_exceptions=False)
    resp = isolated_client.get("/boom", headers={"X-Request-ID": "err-trace-500"})
    assert resp.status_code == 500
    assert resp.headers["X-Request-ID"] == "err-trace-500"
    payload = resp.json()
    assert payload["request_id"] == "err-trace-500"
    assert "beklenmeyen bir hata" in payload["message"].lower()

    snap = metrics_collector.snapshot()
    assert snap["errors_5xx"] >= 1
    assert snap["recent_error_count"] >= 1


def test_database_backup_and_restore_roundtrip(tmp_path: Path) -> None:
    source_db = tmp_path / "kan_bagisi_test.db"
    backup_dir = tmp_path / "backups"

    with contextlib.closing(sqlite3.connect(str(source_db))) as conn:
        conn.execute(
            "CREATE TABLE blood_requests (id INTEGER PRIMARY KEY, blood_group TEXT, units INTEGER)"
        )
        conn.execute("INSERT INTO blood_requests (blood_group, units) VALUES ('0-', 3), ('A+', 2)")
        conn.commit()

    # 1. Yedek oluştur ve SHA-256 doğrulamasını kontrol et
    gz_backup = db_backup_tool.backup_sqlite(source_db, backup_dir)
    assert gz_backup.exists()
    assert db_backup_tool.verify_backup_checksum(gz_backup) is True

    # 2. Kaynak veritabanını boz/sil (felaket senaryosu)
    with contextlib.closing(sqlite3.connect(str(source_db))) as conn:
        conn.execute("DELETE FROM blood_requests")
        conn.commit()
        assert conn.execute("SELECT COUNT(*) FROM blood_requests").fetchone()[0] == 0

    # 3. Yedekten geri yükle ve verilerin eksiksiz döndüğünü doğrula
    restored = db_backup_tool.restore_sqlite(gz_backup, source_db)
    assert restored == source_db
    with contextlib.closing(sqlite3.connect(str(source_db))) as conn:
        rows = conn.execute(
            "SELECT blood_group, units FROM blood_requests ORDER BY id"
        ).fetchall()
        assert rows == [("0-", 3), ("A+", 2)]

    # 4. Bozulmuş yedek dosyasında checksum hatası fırlatılmalı
    gz_backup.write_bytes(gz_backup.read_bytes() + b"tampered")
    assert db_backup_tool.verify_backup_checksum(gz_backup) is False
    with pytest.raises(ValueError, match="SHA-256"):
        db_backup_tool.restore_sqlite(gz_backup, source_db)


def test_ci_cd_and_release_operations_artifacts_exist() -> None:
    ci_file = REPO_ROOT / ".github" / "workflows" / "ci.yml"
    assert ci_file.exists()
    ci_text = ci_file.read_text(encoding="utf-8")
    for required_step in ("pytest", "ruff", "black", "flutter analyze", "flutter test", "Dockerfile"):
        assert required_step in ci_text

    assert (REPO_ROOT / "scripts" / "backup_mysql.sh").exists()
    assert (REPO_ROOT / "scripts" / "restore_mysql.sh").exists()
    assert (REPO_ROOT / "docs" / "deployment" / "store-release-guide.md").exists()
    assert (REPO_ROOT / "docs" / "deployment" / "privacy-policy.md").exists()
    assert (REPO_ROOT / "docs" / "deployment" / "monitoring-and-backup.md").exists()
