#!/bin/sh
set -eu

WEB_PORT="${PORT:-10000}"
export PORT=4000

cd /app

echo "Running Prisma migrations..."
npx prisma migrate deploy

if [ -n "${SEED_ADMIN_PASSWORD:-}" ]; then
  echo "Seeding initial database records (idempotent)..."
  npm run prisma:seed || echo "Seed skipped or failed; continuing startup."
fi

sed "s/__PORT__/${WEB_PORT}/g" /etc/nginx/nikkoo.single.conf.template > /etc/nginx/http.d/default.conf

node dist/server.js &
NODE_PID=$!

nginx -g "daemon off;" &
NGINX_PID=$!

trap 'kill -TERM "$NODE_PID" "$NGINX_PID" 2>/dev/null || true; exit 0' TERM INT

while kill -0 "$NODE_PID" 2>/dev/null && kill -0 "$NGINX_PID" 2>/dev/null; do
  sleep 2
done

echo "A primary process exited unexpectedly; shutting down."
kill -TERM "$NODE_PID" "$NGINX_PID" 2>/dev/null || true
exit 1
