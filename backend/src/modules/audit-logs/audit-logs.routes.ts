import { Router, type RequestHandler } from 'express';
import { requireRole } from '../../middleware/auth.js';
import type { OperationsStore } from '../../services/operations.store.js';
import { asyncHandler } from '../../utils/async-handler.js';
import { paginationQuerySchema } from '../../utils/pagination.js';

export function createAuditLogsRouter(
  store: OperationsStore,
  authenticate: RequestHandler,
): Router {
  const router = Router();
  router.use(authenticate, requireRole('SUPER_ADMIN'));

  router.get(
    '/',
    asyncHandler(async (req, res) => {
      const pag = paginationQuerySchema.parse(req.query);
      const result = await store.listAuditLogs({
        page: pag.page,
        limit: pag.limit,
        entityType:
          typeof req.query.entityType === 'string' ? req.query.entityType : undefined,
        actorId: typeof req.query.actorId === 'string' ? req.query.actorId : undefined,
        action: typeof req.query.action === 'string' ? req.query.action : undefined,
      });
      res.status(200).json({ data: result.items, meta: result.meta });
    }),
  );

  return router;
}
