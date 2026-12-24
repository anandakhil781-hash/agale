import { Router, type RequestHandler } from 'express';
import { requireRole } from '../../middleware/auth.js';
import type { CrmStore } from '../../services/crm.store.js';
import { asyncHandler } from '../../utils/async-handler.js';
import { paginationQuerySchema } from '../../utils/pagination.js';
import {
  createTeamMemberSchema,
  updateTeamMemberSchema,
} from './crm.schemas.js';

export function createTeamRouter(store: CrmStore, authenticate: RequestHandler): Router {
  const router = Router();
  router.use(authenticate);

  router.get(
    '/',
    requireRole('SUPER_ADMIN', 'SALES_MANAGER', 'OPERATIONS'),
    asyncHandler(async (req, res) => {
      const pag = paginationQuerySchema.parse(req.query);
      const role = typeof req.query.role === 'string' ? req.query.role : undefined;
      const isActive =
        req.query.isActive === 'true'
          ? true
          : req.query.isActive === 'false'
            ? false
            : undefined;

      const result = await store.listTeam({
        page: pag.page,
        limit: pag.limit,
        role,
        isActive,
        search: pag.search,
      });
      res.status(200).json({ data: result.items, meta: result.meta });
    }),
  );

  router.get(
    '/:id/workload',
    requireRole('SUPER_ADMIN', 'SALES_MANAGER', 'OPERATIONS'),
    asyncHandler(async (req, res) => {
      const workload = await store.getTeamWorkload(String(req.params.id));
      res.status(200).json({ data: workload });
    }),
  );

  router.post(
    '/',
    requireRole('SUPER_ADMIN'),
    asyncHandler(async (req, res) => {
      const input = createTeamMemberSchema.parse(req.body);
      const member = await store.createTeamMember(input, req.authUser!.userId);
      res.status(201).json({ data: member });
    }),
  );

  router.patch(
    '/:id',
    requireRole('SUPER_ADMIN'),
    asyncHandler(async (req, res) => {
      const input = updateTeamMemberSchema.parse(req.body);
      const member = await store.updateTeamMember(
        String(req.params.id),
        input,
        req.authUser!.userId,
      );
      res.status(200).json({ data: member });
    }),
  );

  return router;
}
