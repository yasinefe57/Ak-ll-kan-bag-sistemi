"""Akıllı Kan Bağışı — Çapraz Platform Veritabanı Yedekleme & Geri Yükleme Aracı.

SQLite yerel/test veritabanları için atomik gzip+SHA256 yedekleme ve geri yükleme
işlemlerini yürütür; üretim MySQL ortamında `scripts/backup_mysql.sh` ve
`scripts/restore_mysql.sh` betikleriyle birlikte kullanılır.
"""

from __future__ import annotations

import argparse
import contextlib
import gzip
import hashlib
import shutil
import sqlite3
from datetime import datetime, timezone
from pathlib import Path


def _sha256_file(path: Path) -> str:
    digest = hashlib.sha256()
    with path.open("rb") as fh:
        for chunk in iter(lambda: fh.read(65536), b""):
            digest.update(chunk)
    return digest.hexdigest()


def backup_sqlite(source_db: Path, backup_dir: Path, retention_count: int = 14) -> Path:
    """SQLite veritabanını güvenli şekilde yedekler, sıkıştırır ve SHA-256 yazar."""
    if not source_db.exists():
        raise FileNotFoundError(f"Kaynak veritabanı bulunamadı: {source_db}")

    backup_dir.mkdir(parents=True, exist_ok=True)
    timestamp = datetime.now(timezone.utc).strftime("%Y%m%dT%H%M%SZ")
    raw_copy = backup_dir / f"{source_db.stem}_{timestamp}.sqlite"
    gz_path = backup_dir / f"{source_db.stem}_{timestamp}.sqlite.gz"
    checksum_path = backup_dir / f"{gz_path.name}.sha256"

    with contextlib.closing(sqlite3.connect(str(source_db))) as src:
        with contextlib.closing(sqlite3.connect(str(raw_copy))) as dst:
            src.backup(dst)

    try:
        with raw_copy.open("rb") as src_f, gzip.open(gz_path, "wb", compresslevel=9) as dst_f:
            shutil.copyfileobj(src_f, dst_f)
    finally:
        raw_copy.unlink(missing_ok=True)

    checksum = _sha256_file(gz_path)
    checksum_path.write_text(f"{checksum}  {gz_path.name}\n", encoding="utf-8")

    # Saklama politikası: en yeni retention_count yedeği tut
    backups = sorted(backup_dir.glob(f"{source_db.stem}_*.sqlite.gz"), reverse=True)
    for stale in backups[retention_count:]:
        stale.unlink(missing_ok=True)
        (backup_dir / f"{stale.name}.sha256").unlink(missing_ok=True)

    return gz_path


def verify_backup_checksum(gz_path: Path) -> bool:
    """Yedek dosyasının SHA-256 bütünlüğünü doğrular."""
    checksum_path = gz_path.parent / f"{gz_path.name}.sha256"
    if not checksum_path.exists():
        raise FileNotFoundError(f"Checksum dosyası bulunamadı: {checksum_path}")
    expected = checksum_path.read_text(encoding="utf-8").strip().split()[0]
    actual = _sha256_file(gz_path)
    return actual == expected


def restore_sqlite(gz_path: Path, target_db: Path) -> Path:
    """SHA-256 doğrulaması yaparak sıkıştırılmış SQLite yedeğini geri yükler."""
    if not gz_path.exists():
        raise FileNotFoundError(f"Yedek dosyası bulunamadı: {gz_path}")
    if not verify_backup_checksum(gz_path):
        raise ValueError(f"SHA-256 doğrulaması başarısız: {gz_path}")

    target_db.parent.mkdir(parents=True, exist_ok=True)
    temp_restore = target_db.with_suffix(target_db.suffix + ".restoring")
    with gzip.open(gz_path, "rb") as src_f, temp_restore.open("wb") as dst_f:
        shutil.copyfileobj(src_f, dst_f)

    # SQLite bütünlük kontrolü (PRAGMA integrity_check)
    with contextlib.closing(sqlite3.connect(str(temp_restore))) as conn:
        result = conn.execute("PRAGMA integrity_check;").fetchone()
        if not result or result[0] != "ok":
            temp_restore.unlink(missing_ok=True)
            raise RuntimeError(f"Geri yüklenen veritabanı bozuk: {result}")

    shutil.move(str(temp_restore), str(target_db))
    return target_db


def main() -> None:
    parser = argparse.ArgumentParser(description="SQLite yedekleme ve geri yükleme aracı")
    sub = parser.add_subparsers(dest="command", required=True)

    b_parser = sub.add_parser("backup", help="Veritabanını yedekle")
    b_parser.add_argument("--source", type=Path, required=True)
    b_parser.add_argument("--output-dir", type=Path, required=True)
    b_parser.add_argument("--retention", type=int, default=14)

    r_parser = sub.add_parser("restore", help="Yedekten geri yükle")
    r_parser.add_argument("--backup-file", type=Path, required=True)
    r_parser.add_argument("--target", type=Path, required=True)

    args = parser.parse_args()
    if args.command == "backup":
        out = backup_sqlite(args.source, args.output_dir, retention_count=args.retention)
        print(f"Yedek oluşturuldu: {out}")
    elif args.command == "restore":
        restored = restore_sqlite(args.backup_file, args.target)
        print(f"Geri yükleme tamamlandı: {restored}")


if __name__ == "__main__":
    main()
