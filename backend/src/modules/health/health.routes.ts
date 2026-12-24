import { Router, type RequestHandler } from 'express';
import { requireRole } from '../../middleware/auth.js';
import { HealthService } from '../../services/health.service.js';
import type { MonitoringService } from '../../services/monitoring.service.js';
import { asyncHandler } from '../../utils/async-handler.js';

export function createHealthRouter(
  environment: string,
  options?: {
    monitoring?: MonitoringService;
    checkDatabaseReady?: () => Promise<boolean>;
    authenticate?: RequestHandler;
  },
): Router {
  const router = Router();
  const service = new HealthService(environment);
  const controller = new HealthControllerAdapter(service);

  router.get('/health', controller.getHealth);

  router.get(
    '/health/ready',
    asyncHandler(async (_req, res) => {
      const dbOk = options?.checkDatabaseReady
        ? await options.checkDatabaseReady()
        : true;
      res.status(dbOk ? 200 : 503).json({
        data: {
          service: 'nikkoo-curtains-api',
          status: dbOk ? 'ready' : 'degraded',
          database: dbOk ? 'connected' : 'unreachable',
          timestamp: new Date().toISOString(),
        },
      });
    }),
  );

  if (options?.monitoring && options.authenticate) {
    router.get(
      '/metrics',
      options.authenticate,
      requireRole('SUPER_ADMIN', 'OPERATIONS'),
      (_req, res) => {
        res.status(200).json({ data: options.monitoring!.getMetricsSnapshot() });
      },
    );
  }

  return router;
}

import { HealthController } from './health.controller.js';
class HealthControllerAdapter extends HealthController {}
