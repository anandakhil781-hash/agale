import { Router, type RequestHandler } from 'express';
import { requireRole } from '../../middleware/auth.js';
import type { CrmStore } from '../../services/crm.store.js';
import { asyncHandler } from '../../utils/async-handler.js';
import { paginationQuerySchema } from '../../utils/pagination.js';
import { createLeadSchema, updateLeadSchema } from '../team/crm.schemas.js';

export function createLeadsRouter(
  store: CrmStore,
  authenticate: RequestHandler,
): Router {
  const router = Router();
  router.use(authenticate, requireRole('SUPER_ADMIN', 'SALES_MANAGER'));

  router.get(
    '/',
    asyncHandler(async (req, res) => {
      const pag = paginationQuerySchema.parse(req.query);
      const result = await store.listLeads({
        page: pag.page,
        limit: pag.limit,
        status: typeof req.query.status === 'string' ? req.query.status : undefined,
        source: typeof req.query.source === 'string' ? req.query.source : undefined,
        assignedToId:
          typeof req.query.assignedToId === 'string' ? req.query.assignedToId : undefined,
        search: pag.search,
        sortBy: pag.sortBy,
        sortOrder: pag.sortOrder,
      });
      res.status(200).json({ data: result.items, meta: result.meta });
    }),
  );

  router.get(
    '/:id',
    asyncHandler(async (req, res) => {
      const detail = await store.getLeadDetail(String(req.params.id));
      res.status(200).json({ data: detail });
    }),
  );

  router.post(
    '/',
    asyncHandler(async (req, res) => {
      const input = createLeadSchema.parse(req.body);
      const lead = await store.createLead(input, req.authUser!.userId);
      res.status(201).json({ data: lead });
    }),
  );

  router.patch(
    '/:id',
    asyncHandler(async (req, res) => {
      const input = updateLeadSchema.parse(req.body);
      const lead = await store.updateLead(
        String(req.params.id),
        input,
        req.authUser!.userId,
      );
      res.status(200).json({ data: lead });
    }),
  );

  return router;
}
