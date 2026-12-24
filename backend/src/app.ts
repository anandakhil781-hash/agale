import cookieParser from 'cookie-parser';
import cors from 'cors';
import express, { type Express } from 'express';
import helmet from 'helmet';
import { createAuthMiddleware } from './middleware/auth.js';
import { createErrorHandler } from './middleware/error-handler.js';
import { notFoundHandler } from './middleware/not-found.js';
import { requestLogger } from './middleware/request-logger.js';
import { createAnalyticsRouter } from './modules/analytics/analytics.routes.js';
import { createAppointmentsRouter } from './modules/appointments/appointments.routes.js';
import { createAuditLogsRouter } from './modules/audit-logs/audit-logs.routes.js';
import { createAuthRouter } from './modules/auth/auth.routes.js';
import { type AuthRepository, InMemoryAuthRepository } from './modules/auth/auth.service.js';
import {
  type BookingRepository,
  InMemoryBookingRepository,
} from './modules/bookings/booking.repository.js';
import { createBookingsRouter } from './modules/bookings/booking.routes.js';
import {
  type CatalogRepository,
  InMemoryCatalogRepository,
} from './modules/catalog/catalog.repository.js';
import { createCatalogRouter } from './modules/catalog/catalog.routes.js';
import { createCustomersRouter } from './modules/customers/customers.routes.js';
import {
  createDashboardRouter,
  type DashboardService,
  InMemoryDashboardService,
} from './modules/dashboard/dashboard.routes.js';
import { createFabricSelectionsRouter } from './modules/fabric-selections/fabric-selections.routes.js';
import { createGalleryRouter } from './modules/gallery/gallery.routes.js';
import { createHealthRouter } from './modules/health/health.routes.js';
import { createIntegrationsRouter } from './modules/integrations/integrations.routes.js';
import { createLeadsRouter } from './modules/leads/leads.routes.js';
import { createMeasurementsRouter } from './modules/measurements/measurements.routes.js';
import { createNotificationsRouter } from './modules/notifications/notifications.routes.js';
import { createOrdersRouter } from './modules/orders/orders.routes.js';
import { createQuotationsRouter } from './modules/quotations/quotations.routes.js';
import { createSeoRouter } from './modules/seo/seo.routes.js';
import { createSiteVisitsRouter } from './modules/site-visits/site-visits.routes.js';
import { createTeamRouter } from './modules/team/team.routes.js';
import {
  type AnalyticsService,
  InMemoryAnalyticsService,
} from './services/analytics.service.js';
import {
  type AuditEntryInput,
  type AuditService,
  InMemoryAuditService,
} from './services/audit.service.js';
import { type CrmStore, InMemoryCrmStore } from './services/crm.store.js';
import { MonitoringService } from './services/monitoring.service.js';
import {
  InMemoryNotificationGateway,
  type NotificationGateway,
  type QueueNotificationInput,
} from './services/notification.service.js';
import {
  InMemoryOperationsStore,
  type OperationsStore,
} from './services/operations.store.js';
import {
  InMemoryUploadStorageService,
  type UploadStorageService,
} from './services/upload-storage.service.js';

export interface AppOptions {
  corsOrigin: string;
  environment?: string;
  enableLogging?: boolean;
  enableRateLimit?: boolean;
  jwtAccessSecret?: string;
  jwtAccessTtl?: string;
  jwtRefreshTtlDays?: number;
  authRepository?: AuthRepository;
  catalogRepository?: CatalogRepository;
  bookingRepository?: BookingRepository;
  uploadStorageService?: UploadStorageService;
  auditService?: AuditService;
  notificationGateway?: NotificationGateway;
  crmStore?: CrmStore;
  operationsStore?: OperationsStore;
  dashboardService?: DashboardService;
  analyticsService?: AnalyticsService;
  monitoringService?: MonitoringService;
  checkDatabaseReady?: () => Promise<boolean>;
}

export function createApp(options: AppOptions): Express {
  const app = express();
  const environment = options.environment ?? process.env.NODE_ENV ?? 'development';
  const accessSecret =
    options.jwtAccessSecret ??
    (environment === 'test' ? 'test_only_ephemeral_access_secret_32chars' : '');

  if (!accessSecret || accessSecret.length < 32) {
    throw new Error('jwtAccessSecret (at least 32 characters) must be configured');
  }

  const auditService = options.auditService ?? new InMemoryAuditService();
  const notificationGateway =
    options.notificationGateway ?? new InMemoryNotificationGateway();
  const authRepository = options.authRepository ?? new InMemoryAuthRepository();
  const catalogRepository = options.catalogRepository ?? new InMemoryCatalogRepository();
  const bookingRepository = options.bookingRepository ?? new InMemoryBookingRepository();
  const uploadStorageService =
    options.uploadStorageService ?? new InMemoryUploadStorageService();
  const crmStore =
    options.crmStore ?? new InMemoryCrmStore(auditService, notificationGateway);
  const operationsStore =
    options.operationsStore ??
    new InMemoryOperationsStore(
      auditService instanceof InMemoryAuditService
        ? auditService
        : { entries: [], record: (e: AuditEntryInput) => auditService.record(e) },
      notificationGateway,
    );
  const dashboardService =
    options.dashboardService ??
    new InMemoryDashboardService(crmStore, operationsStore);
  const analyticsService =
    options.analyticsService ?? new InMemoryAnalyticsService();
  const monitoringService =
    options.monitoringService ?? new MonitoringService();

  const authenticate = createAuthMiddleware(accessSecret);

  if (environment === 'production') {
    app.set('trust proxy', 1);
  }
  app.use(helmet());
  app.use(
    cors({
      origin: options.corsOrigin.split(',').map((origin) => origin.trim()),
      credentials: true,
    }),
  );
  app.use(express.json({ limit: '1mb' }));
  app.use(cookieParser());
  app.use((req, res, next) => {
    res.on('finish', () => {
      monitoringService.recordRequestCompleted(res.statusCode);
    });
    next();
  });

  if (options.enableLogging !== false) {
    app.use(requestLogger);
  }

  const bookingsRouter = createBookingsRouter({
    repository: bookingRepository,
    storageService: uploadStorageService,
    enableRateLimit: options.enableRateLimit,
  });

  // Public SEO endpoints (robots.txt, sitemap.xml, crawler pre-rendered pages)
  app.use('/', createSeoRouter(catalogRepository));

  // Public + Phase 4 booking paths
  app.use('/api/bookings', bookingsRouter);
  app.use('/api/v1/bookings', bookingsRouter);

  // Versioned /api/v1 business modules
  app.use(
    '/api/v1',
    createHealthRouter(environment, {
      monitoring: monitoringService,
      checkDatabaseReady: options.checkDatabaseReady,
      authenticate,
    }),
  );
  app.use(
    '/api/v1/analytics',
    createAnalyticsRouter(
      analyticsService,
      authenticate,
      options.enableRateLimit,
    ),
  );
  app.use(
    '/api/v1/auth',
    createAuthRouter({
      repository: authRepository,
      accessSecret,
      accessTtl: options.jwtAccessTtl,
      refreshTtlDays: options.jwtRefreshTtlDays,
      enableRateLimit: options.enableRateLimit,
    }),
  );
  app.use('/api/v1/team', createTeamRouter(crmStore, authenticate));
  app.use('/api/v1/dashboard', createDashboardRouter(dashboardService, authenticate));
  app.use('/api/v1/customers', createCustomersRouter(crmStore, authenticate));
  app.use('/api/v1/leads', createLeadsRouter(crmStore, authenticate));
  app.use('/api/v1/appointments', createAppointmentsRouter(crmStore, authenticate));
  app.use('/api/v1/catalog', createCatalogRouter(catalogRepository));
  app.use('/api/v1/gallery', createGalleryRouter(catalogRepository, authenticate));
  app.use(
    '/api/v1/site-visits',
    createSiteVisitsRouter(operationsStore, crmStore, uploadStorageService, authenticate),
  );
  app.use('/api/v1/measurements', createMeasurementsRouter(operationsStore, authenticate));
  app.use(
    '/api/v1/fabric-selections',
    createFabricSelectionsRouter(operationsStore, authenticate),
  );
  app.use(
    '/api/v1/quotations',
    createQuotationsRouter(operationsStore, crmStore, authenticate),
  );
  app.use('/api/v1/orders', createOrdersRouter(operationsStore, authenticate));
  app.use(
    '/api/v1/notifications',
    createNotificationsRouter(
      operationsStore,
      notificationGateway,
      crmStore,
      authenticate,
    ),
  );
  app.use('/api/v1/integrations', createIntegrationsRouter(crmStore, authenticate));
  app.use('/api/v1/audit-logs', createAuditLogsRouter(operationsStore, authenticate));

  app.use(notFoundHandler);
  app.use(createErrorHandler(monitoringService));
  return app;
}
