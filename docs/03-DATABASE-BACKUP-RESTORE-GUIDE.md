# Nikkoo Curtains — Database Backup & Restore Guide

## 1. Automated Daily Backup Script
Use `infra/scripts/backup-db.sh` inside the `postgres` container or on a host cron job. It performs a custom-format compressed `pg_dump` (`-Fc`), generates a SHA-256 checksum file, and prunes backups older than 14 days.

### Running a Manual Backup
```sh
docker compose -f infra/docker-compose.prod.yml exec postgres \
  sh /backups/../infra/scripts/backup-db.sh
```
Or invoke directly via `pg_dump` from the host:
```sh
TIMESTAMP=$(date -u +%Y%m%dT%H%M%SZ)
docker compose -f infra/docker-compose.prod.yml exec -T postgres \
  pg_dump -U nikkoo -d nikkoo_curtains -Fc > ./backups/nikkoo-${TIMESTAMP}.dump
sha256sum ./backups/nikkoo-${TIMESTAMP}.dump > ./backups/nikkoo-${TIMESTAMP}.dump.sha256
```

### Scheduling Daily Cron Backups (02:00 IST / 20:30 UTC)
```cron
30 20 * * * cd /opt/nikkoo && BACKUP_DIR=/opt/nikkoo/backups docker compose -f infra/docker-compose.prod.yml exec -T postgres sh -c 'pg_dump -U "$POSTGRES_USER" -d "$POSTGRES_DB" -Fc > /backups/nikkoo-$(date -u +\%Y\%m\%dT\%H\%M\%SZ).dump'
```
Replicate `./backups/*.dump` off-host nightly to encrypted S3/R2 cold storage.

## 2. Verification & Restore Procedure
Always test restore integrity on a staging PostgreSQL instance before touching production:
1. Verify checksum integrity (`infra/scripts/restore-db.sh` checks `.sha256` automatically when present):
   ```sh
   sha256sum -c ./backups/nikkoo-nikkoo_curtains-20261222T203000Z.dump.sha256
   ```
2. Stop the `api` container temporarily to prevent active writes during restore:
   ```sh
   docker compose -f infra/docker-compose.prod.yml stop api
   ```
3. Restore the dump using `infra/scripts/restore-db.sh`:
   ```sh
   docker compose -f infra/docker-compose.prod.yml exec -T postgres \
     sh -s < infra/scripts/restore-db.sh /backups/nikkoo-nikkoo_curtains-20261222T203000Z.dump
   ```
4. Re-run `prisma migrate deploy` and start `api`:
   ```sh
   docker compose -f infra/docker-compose.prod.yml start api
   curl -fsS https://nikkoocurtains.com/api/v1/health/ready
   ```
