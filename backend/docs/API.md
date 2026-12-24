# Nikkoo Curtains — Backend REST API Reference

- **Base URL:** `http://localhost:4000`
- **API Version Prefix:** `/api/v1` (plus `/api/bookings` alias for Phase 4 booking endpoints)
- **Response Envelopes:**
  - Success: `{ "data": <object|array>, "meta": { "page": 1, "limit": 20, "total": 42, "totalPages": 3 } }`
  - Error: `{ "error": { "code": "<ERROR_CODE>", "message": "<human readable>", "details": <optional> } }`

## Roles & Authentication
- `POST /api/v1/auth/login` — Email + password (Argon2id), returns short-lived JWT `accessToken` + sets `HttpOnly; SameSite=Strict` `nikkoo_refresh_token` cookie.
- `POST /api/v1/auth/refresh` — Rotates refresh token cookie (with reuse revocation detection) and returns a new `accessToken`.
- `POST /api/v1/auth/logout` — Revokes refresh token and clears cookie.
- `GET /api/v1/auth/me` — Authenticated staff profile.

Staff Roles: `SUPER_ADMIN`, `SALES_MANAGER`, `SURVEYOR`, `INSTALLER`.

## Endpoints by Module

| Module | Endpoints | Access |
| :--- | :--- | :--- |
| **1. Health** | `GET /api/v1/health` | Public |
| **2. Auth** | `POST /auth/login`, `POST /auth/refresh`, `POST /auth/logout`, `GET /auth/me` | Public / Staff |
| **3. Team Members** | `GET /api/v1/team`, `POST /api/v1/team`, `PATCH /api/v1/team/:id` | `SUPER_ADMIN`, `SALES_MANAGER` (read) |
| **4. Customers** | `GET /api/v1/customers`, `GET /api/v1/customers/:id`, `POST /api/v1/customers`, `PATCH /api/v1/customers/:id` | Staff |
| **5. Leads** | `GET /api/v1/leads`, `POST /api/v1/leads`, `PATCH /api/v1/leads/:id` | `SUPER_ADMIN`, `SALES_MANAGER` |
| **6. Bookings** | `POST /api/bookings`, `POST /api/bookings/uploads`, `GET /api/bookings/reference/:reference` (also under `/api/v1/bookings`) | Public (rate-limited) |
| **7. Appointments** | `GET /api/v1/appointments`, `GET /api/v1/appointments/:id`, `PATCH /api/v1/appointments/:id/assign`, `PATCH /api/v1/appointments/:id/status` | Staff (surveyors scoped to own) |
| **8. Product Catalogue** | `GET /api/v1/catalog/categories`, `GET /api/v1/catalog/products`, `GET /api/v1/catalog/products/:idOrSlug` | Public |
| **9. Project Gallery** | `GET /api/v1/gallery`, `GET /api/v1/gallery/:idOrSlug`, `POST /api/v1/gallery` | Public read / Admin write |
| **10. Site Visits** | `GET /api/v1/site-visits`, `POST /api/v1/site-visits`, `GET /api/v1/site-visits/:id`, `PATCH /api/v1/site-visits/:id/submit` | `SUPER_ADMIN`, `SALES_MANAGER`, `SURVEYOR` |
| **11. Measurements** | `GET /api/v1/measurements`, `POST /api/v1/measurements`, `PATCH /api/v1/measurements/:id`, `DELETE /api/v1/measurements/:id` | `SUPER_ADMIN`, `SALES_MANAGER`, `SURVEYOR` |
| **12. Fabric Selections** | `GET /api/v1/fabric-selections`, `POST /api/v1/fabric-selections`, `PATCH /api/v1/fabric-selections/:id`, `DELETE /api/v1/fabric-selections/:id` | `SUPER_ADMIN`, `SALES_MANAGER`, `SURVEYOR` |
| **13. Quotations** | `GET /api/v1/quotations`, `POST /api/v1/quotations`, `GET /api/v1/quotations/:id`, `PATCH /api/v1/quotations/:id/status` | `SUPER_ADMIN`, `SALES_MANAGER` |
| **14. Orders** | `GET /api/v1/orders`, `POST /api/v1/orders/from-quotation/:quotationId`, `PATCH /api/v1/orders/:id/status`, `POST /api/v1/orders/:id/payments` | `SUPER_ADMIN`, `SALES_MANAGER`, `INSTALLER` |
| **15. Notifications** | `GET /api/v1/notifications`, `POST /api/v1/notifications/queue`, `POST /api/v1/notifications/:id/dispatch` | `SUPER_ADMIN`, `SALES_MANAGER` |
| **16. Audit Logs** | `GET /api/v1/audit-logs` | `SUPER_ADMIN` |

## Local PostgreSQL Migration & Seed Commands
```powershell
docker compose -f infra/docker-compose.yml up -d
cd backend
copy .env.example .env
npx prisma migrate deploy
npm run prisma:seed
npm run dev
```
