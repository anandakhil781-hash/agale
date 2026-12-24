# Nikkoo Curtains — Production Launch Checklist

Use this checklist before pointing production DNS and announcing live customer traffic. Items marked `[x]` are verified in the codebase/CI; items marked `[ ]` must be executed on the production host with live infrastructure and credentials.

## Application & Automated Quality Gates
- [x] `npx prisma validate` & `npx prisma generate` pass with checked-in migration SQL (`backend/prisma/migrations/20261222000000_init/migration.sql`).
- [x] Backend TypeScript build (`npm run typecheck`, `npm run build`) and Vitest suite (`9 test files, 22 tests`) pass.
- [x] Frontend `flutter analyze` (`0 issues`), `flutter test` (`27 tests`), and `flutter build web --release` (`build/web`) pass.
- [x] GitHub Actions CI (`ci.yml`) and release/rollback workflow (`release-deploy.yml`) committed.

## Infrastructure, Database & Backups (Target Host)
- [ ] Provision Linux host / cloud VM with Docker & Docker Compose v2.
- [ ] Populate `backend/.env.production` with strong 32+ char `JWT_ACCESS_SECRET` & `JWT_REFRESH_SECRET`, production `DATABASE_URL`, `CORS_ORIGIN`, S3/R2 storage keys, and `APP_PUBLIC_BASE_URL`.
- [ ] Start PostgreSQL and run `npx prisma migrate deploy` + initial `npm run prisma:seed` (then change default Super Admin password).
- [ ] Verify `/api/v1/health/ready` returns `{"status":"ready","database":"connected"}`.
- [ ] Schedule nightly `infra/scripts/backup-db.sh` cron job + off-host S3 backup copy and perform one staging restore drill (`infra/scripts/restore-db.sh`).

## Domain, HTTPS, Security & Monitoring
- [ ] Point DNS `A` / `CNAME` records (`nikkoocurtains.com`, `www.nikkoocurtains.com`) to production IP.
- [ ] Issue Let's Encrypt TLS certificates and confirm HTTP → HTTPS redirect + TLS 1.2/1.3 in `infra/nginx/nikkoo.conf`.
- [ ] Verify rate limiting on `/api/bookings` and `/api/v1/analytics/events` behind Nginx `X-Forwarded-For` (`trust proxy` enabled).
- [ ] Confirm `GET /api/v1/metrics` is accessible to Super Admin / Operations and wire uptime monitoring probe on `GET /api/v1/health/ready`.

## Notifications, Integrations & SEO Inspection
- [ ] Configure Meta WhatsApp Cloud API (`WHATSAPP_PHONE_NUMBER_ID`, `WHATSAPP_ACCESS_TOKEN`, `WHATSAPP_APP_SECRET`, `WHATSAPP_VERIFY_TOKEN`) and submit all 16 templates for Meta approval.
- [ ] Configure `RESEND_API_KEY` & verified `EMAIL_FROM` domain DNS records (`SPF`, `DKIM`, `DMARC`).
- [ ] Verify WhatsApp delivery webhook transitions `SENT → DELIVERED` on a live test send.
- [ ] Submit `https://nikkoocurtains.com/sitemap.xml` in Google Search Console and run URL Inspection on `/`, `/curtains`, `/roman-blinds`, `/wooden-blinds`, and `/book-consultation` to confirm search bots receive semantic crawler HTML.
