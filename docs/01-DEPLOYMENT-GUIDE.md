# Nikkoo Curtains — Deployment Guide

## 1. Architecture Overview
The production stack consists of:
- **PostgreSQL 16** (`infra/docker-compose.prod.yml`): Primary relational database for leads, appointments, site visits, measurements, quotations, orders, notifications, analytics, and audit logs.
- **Node.js / Express REST API** (`infra/Dockerfile.backend`): Serves `/api/v1/*`, `/api/bookings/*`, `/robots.txt`, `/sitemap.xml`, and crawler-friendly HTML routes under `/seo/render/*`.
- **Flutter Web + Nginx Reverse Proxy** (`infra/Dockerfile.frontend`, `infra/nginx/nikkoo.conf`): Serves the compiled Flutter Web bundle (`build/web`), terminates HTTPS/TLS, proxies `/api/` to the Express backend, and routes search-engine bots to semantic HTML snapshots.
- **S3-Compatible Object Storage** (AWS S3, Cloudflare R2, or MinIO): Stores uploaded room photos and measurement photographs.

## 2. Domain, DNS & HTTPS Setup
1. Create DNS records at your registrar/DNS provider:
   - `A` record for `@` (`nikkoocurtains.com`) pointing to your server's public IPv4 address.
   - `CNAME` record for `www` pointing to `nikkoocurtains.com`.
2. Obtain TLS certificates using Certbot / Let's Encrypt on the host:
   ```sh
   sudo certbot certonly --webroot -w /var/www/certbot -d nikkoocurtains.com -d www.nikkoocurtains.com
   ```
3. `infra/nginx/nikkoo.conf` enforces HTTP → HTTPS (`301`) redirection, TLS 1.2/1.3, HSTS (`max-age=63072000`), and `X-Content-Type-Options: nosniff`.
4. Ensure the backend runs with `NODE_ENV=production` so `app.set('trust proxy', 1)` trusts forwarded client IPs and secure cookies operate over HTTPS.

## 3. Deploying with Docker Compose (Production)
1. Copy `backend/.env.example` to `backend/.env.production` and populate strong secrets (`JWT_ACCESS_SECRET`, `JWT_REFRESH_SECRET`, `DATABASE_URL`, storage keys, WhatsApp/Resend keys).
2. Export database credentials for Postgres:
   ```sh
   export POSTGRES_USER=nikkoo
   export POSTGRES_PASSWORD="<strong-db-password>"
   export POSTGRES_DB=nikkoo_curtains
   ```
3. Build and start the stack:
   ```sh
   docker compose -f infra/docker-compose.prod.yml up -d --build
   ```
4. Seed initial catalogue and Super Admin only on first-time setup (change default credentials immediately):
   ```sh
   docker compose -f infra/docker-compose.prod.yml exec api npm run prisma:seed
   ```
5. Verify readiness & health:
   ```sh
   curl -fsS https://nikkoocurtains.com/api/v1/health/ready
   ```

## 4. CI/CD & Rollback Procedure
- **CI (`.github/workflows/ci.yml`)**: Automatically validates Prisma schema, runs TypeScript typechecking, builds backend JS, runs Vitest backend tests, runs `flutter analyze`, `flutter test`, and `flutter build web --release` on every push/PR to `main` or `develop`.
- **Manual Release & Rollback (`.github/workflows/release-deploy.yml`)**: Triggered via `workflow_dispatch` with `action: deploy | rollback` and `target_ref` (Git tag or SHA).
- **Container Rollback Steps on Host**:
  1. Check out the previous known-good Git tag: `git checkout <previous-tag>`.
  2. Rebuild & restart services: `docker compose -f infra/docker-compose.prod.yml up -d --build`.
  3. If schema rollback is required, restore from the pre-deploy database snapshot via `infra/scripts/restore-db.sh`.

## 5. Deploying to Render (Blueprint)
1. Push your repository to GitHub (the root [`render.yaml`](../render.yaml) defines `nikkoo-db`, `nikkoo-api`, and `nikkoo-web`).
2. In the **Render Dashboard**, click **New + → Blueprint** and select this repository.
3. Review the prompted optional keys (`RESEND_API_KEY`, WhatsApp credentials, etc.) and click **Apply**.
4. Once `nikkoo-web` finishes deploying, verify its generated URL (for example `https://nikkoo-web.onrender.com`). If Render assigned a suffix or you attach a custom domain, update `CORS_ORIGIN` and `APP_PUBLIC_BASE_URL` on `nikkoo-api` to match that exact `https://` origin.
5. Open the **Shell** tab on `nikkoo-api` and run the initial database seed once:
   ```sh
   npm run prisma:seed
   ```
   Sign in to `/admin/login` and immediately rotate the default Super Admin password.
6. For live production traffic on Render, upgrade `nikkoo-api` and `nikkoo-db` from `free` to at least `starter` and mount a Render Persistent Disk at `/opt/render/project/src/backend/uploads` so uploaded consultation/site-visit images persist across deploys.

