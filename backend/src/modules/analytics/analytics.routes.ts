import { Router, type RequestHandler } from 'express';
import rateLimit from 'express-rate-limit';
import { z } from 'zod';
import { requireRole } from '../../middleware/auth.js';
import type { AnalyticsService } from '../../services/analytics.service.js';
import { asyncHandler } from '../../utils/async-handler.js';

const recordEventSchema = z.object({
  eventType: z.enum([
    'PAGE_VIEW',
    'CATEGORY_VIEW',
    'WHATSAPP_CLICK',
    'BOOKING_FORM_START',
    'BOOKING_SUBMISSION',
  ]),
  path: z.string().trim().min(1).max(200),
  categorySlug: z.string().trim().max(80).nullable().optional(),
  sessionId: z.string().trim().max(80).nullable().optional(),
  referrer: z.string().trim().max(250).nullable().optional(),
  metadata: z.record(z.unknown()).nullable().optional(),
});

export function createAnalyticsRouter(
  service: AnalyticsService,
  authenticate: RequestHandler,
  enableRateLimit = true,
): Router {
  const router = Router();

  const intakeLimiter = enableRateLimit
    ? rateLimit({
        windowMs: 60 * 1000,
        limit: 120,
        standardHeaders: 'draft-7',
        legacyHeaders: false,
      })
    : (_req: unknown, _res: unknown, next: () => void) => next();

  router.post(
    '/events',
    intakeLimiter as RequestHandler,
    asyncHandler(async (req, res) => {
      const input = recordEventSchema.parse(req.body);
      const result = await service.recordEvent(input);
      res.status(201).json({ data: result });
    }),
  );

  router.get(
    '/summary',
    authenticate,
    requireRole('SUPER_ADMIN', 'SALES_MANAGER', 'OPERATIONS'),
    asyncHandler(async (req, res) => {
      const daysRaw = Number(req.query.days ?? 30);
      const days = Number.isFinite(daysRaw)
        ? Math.min(365, Math.max(1, Math.trunc(daysRaw)))
        : 30;
      const summary = await service.getSummary(days);
      res.status(200).json({ data: summary });
    }),
  );

  return router;
}
