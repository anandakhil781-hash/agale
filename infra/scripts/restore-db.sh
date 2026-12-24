#!/usr/bin/env sh
set -eu

if [ "$#" -lt 1 ]; then
  echo "Usage: $0 <path-to-dump-file>" >&2
  exit 1
fi

DUMP_FILE="$1"
DB_NAME="${POSTGRES_DB:-nikkoo_curtains}"
DB_USER="${POSTGRES_USER:-nikkoo}"

if [ -f "${DUMP_FILE}.sha256" ]; then
  sha256sum -c "${DUMP_FILE}.sha256"
fi

pg_restore -U "${DB_USER}" -d "${DB_NAME}" --clean --if-exists --no-owner "${DUMP_FILE}"
echo "Restore completed successfully from ${DUMP_FILE}"
