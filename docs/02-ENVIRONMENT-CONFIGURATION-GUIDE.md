# Nikkoo Curtains — Environment Configuration Guide

All secrets must be stored exclusively in environment variables or a secret manager (`.env` and `.env.production` are git-ignored and must never be committed).

## Backend Environment Variables (`backend/.env` / `backend/.env.production`)

| Variable | Required | Default / Example | Purpose |
| :--- | :--- | :--- | :--- |
| `NODE_ENV` | Yes | `production` | Enables proxy trust, masked 500 error responses, and production security defaults. |
| `PORT` | No | `4000` | HTTP port bound by the Express API server. |
| `CORS_ORIGIN` | Yes | `https://nikkoocurtains.com` | Comma-separated allowed frontend origins with credentials enabled. |
| `DATABASE_URL` | Yes | `postgresql://nikkoo:...@postgres:5432/nikkoo_curtains?schema=public` | PostgreSQL connection string used by Prisma ORM. |
| `JWT_ACCESS_SECRET` | Yes | 32+ random characters | Signs short-lived staff JWT access tokens. |
| `JWT_REFRESH_SECRET` | Yes | 32+ random characters | Signs/rotates `HttpOnly` refresh cookies. |
| `JWT_ACCESS_TTL` | No | `15m` | Short-lived access token lifetime. |
| `JWT_REFRESH_TTL_DAYS` | No | `30` | Refresh token session lifetime in days. |
| `STORAGE_ENDPOINT` | Yes (prod) | `https://s3.ap-south-1.amazonaws.com` | S3-compatible object storage endpoint for photos. |
| `STORAGE_REGION` | Yes (prod) | `ap-south-1` | Object storage region. |
| `STORAGE_BUCKET` | Yes (prod) | `nikkoo-assets-prod` | Bucket storing customer booking photos and site-visit images. |
| `STORAGE_ACCESS_KEY` | Yes (prod) | *(secret)* | Storage IAM/access key ID. |
| `STORAGE_SECRET_KEY` | Yes (prod) | *(secret)* | Storage IAM/secret access key. |
| `WHATSAPP_API_URL` | No | `https://graph.facebook.com/v22.0` | Official Meta WhatsApp Business Cloud API base URL. |
| `WHATSAPP_PHONE_NUMBER_ID` | Optional | *(Meta ID)* | Required alongside `WHATSAPP_ACCESS_TOKEN` for live WhatsApp sends; returns `503 PROVIDER_NOT_CONFIGURED` if omitted. |
| `WHATSAPP_ACCESS_TOKEN` | Optional | *(secret)* | Meta Graph API permanent system-user token. |
| `WHATSAPP_APP_SECRET` | Yes (if WA enabled) | *(secret)* | Verifies `X-Hub-Signature-256` HMAC signatures on delivery webhooks. |
| `WHATSAPP_VERIFY_TOKEN` | Yes (if WA enabled) | *(random string)* | Matches `hub.verify_token` on Meta webhook subscription handshake. |
| `RESEND_API_KEY` | Optional | *(secret)* | Enables live transactional email dispatch via Resend; returns `503` if omitted. |
| `EMAIL_FROM` | No | `Nikkoo Curtains <no-reply@nikkoocurtains.com>` | Verified sender identity. |
| `APP_PUBLIC_BASE_URL` | Yes | `https://nikkoocurtains.com` | Used to construct calendar `.ics` feed URLs and links. |
| `SITE_PUBLIC_URL` | No | `https://nikkoocurtains.com` | Canonical domain for `sitemap.xml`, `robots.txt`, and SEO JSON-LD. |
| `OPS_ALERT_WHATSAPP` | Recommended | `+9198...` | Internal WhatsApp recipient for operational/lead alerts. |

## Frontend Build-Time Configuration (`flutter build web --release`)
Pass environment values via `--dart-define`:
```sh
flutter build web --release \
  --dart-define=NIKKOO_API_URL=https://nikkoocurtains.com/api/v1 \
  --dart-define=NIKKOO_ENV=production
```
Never embed API keys or backend secrets inside Flutter Web `--dart-define` flags.
