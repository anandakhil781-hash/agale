import { getEnv } from './config/env.js';
import { prisma } from './config/prisma.js';
import { createApp } from './app.js';
import { PrismaAuthRepository } from './modules/auth/auth.service.js';
import { PrismaBookingRepository } from './modules/bookings/booking.repository.js';
import { PrismaCatalogRepository } from './modules/catalog/catalog.repository.js';
import { PrismaDashboardService } from './modules/dashboard/dashboard.routes.js';
import { PrismaAnalyticsService } from './services/analytics.service.js';
import { PrismaAuditService } from './services/audit.service.js';
import { PrismaCrmStore } from './services/crm.store.js';
import { PrismaNotificationGateway } from './services/notification.service.js';
import { PrismaOperationsStore } from './services/operations.store.js';
import { LocalUploadStorageService } from './services/upload-storage.service.js';
import { logger } from './utils/logger.js';

async function bootstrap(): Promise<void> {
  const env = getEnv();
  await prisma.$connect();

  const auditService = new PrismaAuditService(prisma);
  const notificationGateway = new PrismaNotificationGateway(prisma);

  const app = createApp({
    corsOrigin: env.CORS_ORIGIN,
    environment: env.NODE_ENV,
    jwtAccessSecret: env.JWT_ACCESS_SECRET,
    jwtAccessTtl: env.JWT_ACCESS_TTL,
    jwtRefreshTtlDays: env.JWT_REFRESH_TTL_DAYS,
    authRepository: new PrismaAuthRepository(prisma),
    catalogRepository: new PrismaCatalogRepository(prisma),
    bookingRepository: new PrismaBookingRepository(prisma),
    uploadStorageService: new LocalUploadStorageService(),
    auditService,
    notificationGateway,
    crmStore: new PrismaCrmStore(prisma, auditService, notificationGateway),
    operationsStore: new PrismaOperationsStore(prisma, auditService, notificationGateway),
    dashboardService: new PrismaDashboardService(prisma),
    analyticsService: new PrismaAnalyticsService(prisma),
    checkDatabaseReady: async () => {
      try {
        await prisma.$queryRaw`SELECT 1`;
        return true;
      } catch {
        return false;
      }
    },
  });

  const server = app.listen(env.PORT, () => {
    logger.info({ port: env.PORT, env: env.NODE_ENV }, 'Nikkoo Curtains API listening');
  });

  const shutdown = async (signal: string) => {
    logger.info({ signal }, 'Shutting down gracefully');
    server.close(async () => {
      await prisma.$disconnect();
      process.exit(0);
    });
  };

  process.on('SIGINT', () => void shutdown('SIGINT'));
  process.on('SIGTERM', () => void shutdown('SIGTERM'));
}

void bootstrap();
