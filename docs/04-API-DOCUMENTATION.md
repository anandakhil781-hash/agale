# Nikkoo Curtains — Complete REST API Documentation

- **Versioned Prefix:** `/api/v1` (plus `/api/bookings` alias for customer consultations, and `/robots.txt`, `/sitemap.xml`, `/seo/render/*` at root)
- **Authentication:** Short-lived JWT Bearer `accessToken` in `Authorization: Bearer <token>` + `HttpOnly; SameSite=Strict` refresh cookie (`nikkoo_refresh_token`) with rotation & reuse detection.
- **Standard Envelopes:**
  - Success: `{ "data": <object|array>, "meta": { "page": 1, "limit": 20, "total": 42, "totalPages": 3 } }`
  - Error: `{ "error": { "code": "<ERROR_CODE>", "message": "<reason>", "details": <optional> } }`

## Endpoint Reference

### 1. Health, Monitoring & SEO
- `GET /api/v1/health` — Public liveness check.
- `GET /api/v1/health/ready` — Database connectivity readiness probe (`200 ready` / `503 degraded`).
- `GET /api/v1/metrics` (`SUPER_ADMIN`, `OPERATIONS`) — Request counters, client/server error counters, memory RSS/heap, recent sanitized error log.
- `GET /robots.txt`, `GET /sitemap.xml`, `GET /api/v1/seo/pages`, `GET /seo/render/:slug`, `GET /seo/render/products/:idOrSlug` — Crawler-friendly SEO metadata, JSON-LD, and semantic HTML.

### 2. Analytics
- `POST /api/v1/analytics/events` (Public, rate-limited) — Records `PAGE_VIEW`, `CATEGORY_VIEW`, `WHATSAPP_CLICK`, `BOOKING_FORM_START`, `BOOKING_SUBMISSION`.
- `GET /api/v1/analytics/summary?days=30` (`SUPER_ADMIN`, `SALES_MANAGER`, `OPERATIONS`) — Returns counts, category breakdown, `bookingConversionRatePercent`, and `visitToBookingRatePercent`.

### 3. Auth & Team
- `POST /api/v1/auth/login`, `POST /api/v1/auth/refresh`, `POST /api/v1/auth/logout`, `GET /api/v1/auth/me`
- `GET /api/v1/team`, `POST /api/v1/team`, `PATCH /api/v1/team/:id`, `GET /api/v1/team/:id/workload`

### 4. Customers, Leads & Bookings
- `GET /api/v1/customers`, `GET /api/v1/customers/:id`, `POST /api/v1/customers`, `PATCH /api/v1/customers/:id`
- `PATCH /api/v1/customers/:id/preferences` — Updates `whatsappOptIn`, `emailOptIn`, `preferredChannel` (`WHATSAPP` | `EMAIL`).
- `GET /api/v1/leads`, `GET /api/v1/leads/:id`, `POST /api/v1/leads`, `PATCH /api/v1/leads/:id`
- `POST /api/bookings`, `POST /api/bookings/uploads`, `GET /api/bookings/reference/:reference` (also under `/api/v1/bookings`)

### 5. Appointments, Calendar & Maps Integrations
- `GET /api/v1/appointments`, `GET /api/v1/appointments/:id` (field roles scoped strictly to assigned appointments)
- `PATCH /api/v1/appointments/:id/assign`, `PATCH /api/v1/appointments/:id/status`
- `GET /api/v1/appointments/:id/calendar.ics` — Single-appointment RFC 5545 `.ics` download.
- `GET /api/v1/appointments/:id/calendar-links` — Google Calendar, Outlook, and `.ics` deep links.
- `POST /api/v1/integrations/calendar/token` — Generates/retrieves the user's `calendarFeedToken`.
- `GET /api/v1/integrations/calendar/feed/:token.ics` — Token-authenticated multi-event team `.ics` calendar subscription feed.
- `GET /api/v1/integrations/maps/directions` — Google Maps directions URL for a saved `customerId` or `address`.

### 6. Product Catalogue & Project Gallery
- `GET /api/v1/catalog/categories`, `GET /api/v1/catalog/products`, `GET /api/v1/catalog/products/:idOrSlug`
- `GET /api/v1/gallery`, `GET /api/v1/gallery/:idOrSlug`, `POST /api/v1/gallery`

### 7. Field Visits, Measurements & Fabric Selections
- `GET /api/v1/site-visits/dashboard` (Field team today/upcoming/completed/pending buckets)
- `GET /api/v1/site-visits`, `POST /api/v1/site-visits`, `GET /api/v1/site-visits/:id`, `GET /api/v1/site-visits/by-appointment/:appointmentId`, `PATCH /api/v1/site-visits/:id`, `POST /api/v1/site-visits/:id/photos`, `PATCH /api/v1/site-visits/:id/submit`
- `GET/POST /api/v1/measurements`, `PATCH/DELETE /api/v1/measurements/:id` (units: `MM`, `CM`, `IN`, `FT`)
- `GET/POST /api/v1/fabric-selections`, `PATCH/DELETE /api/v1/fabric-selections/:id`

### 8. Quotations & Orders (Exact Decimal Math + PDF + Versions)
- `GET /api/v1/quotations`, `POST /api/v1/quotations`, `GET /api/v1/quotations/:id`, `PATCH /api/v1/quotations/:id` (`409 QUOTATION_IMMUTABLE` if already issued)
- `POST /api/v1/quotations/:id/revise`, `GET /api/v1/quotations/:id/revisions`
- `GET /api/v1/quotations/:id/pdf` — Returns A4 `application/pdf` buffer with separated taxable value, GST, and total.
- `POST /api/v1/quotations/:id/share` (`WHATSAPP` | `EMAIL`) & `PATCH /api/v1/quotations/:id/status`
- `GET /api/v1/orders`, `GET /api/v1/orders/:id`, `POST /api/v1/orders/from-quotation/:quotationId`
- `PATCH /api/v1/orders/:id/status`, `GET /api/v1/orders/:id/payments`, `POST /api/v1/orders/:id/payments`

### 9. Notifications & Webhooks
- `GET /api/v1/notifications`, `GET /api/v1/notifications/providers`, `GET /api/v1/notifications/templates`
- `POST /api/v1/notifications/queue`, `POST /api/v1/notifications/:id/dispatch`, `POST /api/v1/notifications/retry-due`, `POST /api/v1/notifications/sweep-reminders`
- `GET/POST /api/v1/notifications/webhooks/whatsapp` — Meta Cloud API verify challenge & HMAC-verified status callback (`SENT` → `DELIVERED` / `READ` / `FAILED`).
- `GET /api/v1/audit-logs` (`SUPER_ADMIN`)
