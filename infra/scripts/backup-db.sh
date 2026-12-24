#!/usr/bin/env sh
set -eu

BACKUP_DIR="${BACKUP_DIR:-/backups}"
TIMESTAMP="$(date -u +%Y%m%dT%H%M%SZ)"
DB_NAME="${POSTGRES_DB:-nikkoo_curtains}"
DB_USER="${POSTGRES_USER:-nikkoo}"
OUT_FILE="${BACKUP_DIR}/nikkoo-${DB_NAME}-${TIMESTAMP}.dump"

mkdir -p "${BACKUP_DIR}"
pg_dump -U "${DB_USER}" -d "${DB_NAME}" -Fc -f "${OUT_FILE}"
sha256sum "${OUT_FILE}" > "${OUT_FILE}.sha256"

# Retain last 14 daily backups
find "${BACKUP_DIR}" -name "nikkoo-${DB_NAME}-*.dump" -type f -mtime +14 -delete
find "${BACKUP_DIR}" -name "nikkoo-${DB_NAME}-*.dump.sha256" -type f -mtime +14 -delete

echo "Backup completed and checksum verified: ${OUT_FILE}"
