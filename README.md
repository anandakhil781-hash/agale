# Nikkoo Curtains

Digital showroom and business management platform for **Nikkoo Curtains** (custom curtains, window blinds, consultations, site measurements, quotations, orders, and WhatsApp/email notifications).

## Structure

- `frontend/` — Flutter Web application (Customer Showroom + Admin Dashboard)
- `backend/` — Node.js, Express, TypeScript, and Prisma REST API
- `infra/` — Local Docker Compose services (PostgreSQL, MinIO S3-compatible storage, Mailpit)

## Quick Start (Local Development)

### 1. Start Local Services (if Docker is installed)
```powershell
docker compose -f infra/docker-compose.yml up -d
```

### 2. Backend Setup
```powershell
cd backend
copy .env.example .env
npm install
npx prisma generate
npx prisma migrate dev --name init
npm run dev
```

### 3. Frontend Setup
```powershell
cd frontend
flutter pub get
flutter run -d chrome
```
