import { Router, type RequestHandler } from 'express';
import { requireRole, type StaffRole } from '../../middleware/auth.js';
import type { OperationsStore } from '../../services/operations.store.js';
import { forbidden } from '../../utils/app-error.js';
import { asyncHandler } from '../../utils/async-handler.js';
import { paginationQuerySchema } from '../../utils/pagination.js';
import {
  createFabricSelectionSchema,
  updateFabricSelectionSchema,
} from '../site-visits/operations.schemas.js';

function isFieldRole(role: StaffRole): boolean {
  return role === 'TEAM_MEMBER' || role === 'SURVEYOR';
}

export function createFabricSelectionsRouter(
  store: OperationsStore,
  authenticate: RequestHandler,
): Router {
  const router = Router();
  router.use(
    authenticate,
    requireRole('SUPER_ADMIN', 'SALES_MANAGER', 'TEAM_MEMBER', 'SURVEYOR'),
  );

  router.get(
    '/',
    asyncHandler(async (req, res) => {
      const pag = paginationQuerySchema.parse(req.query);
      const siteVisitId =
        typeof req.query.siteVisitId === 'string' ? req.query.siteVisitId : undefined;
      if (siteVisitId && isFieldRole(req.authUser!.role)) {
        const visit = await store.getSiteVisit(siteVisitId);
        if (visit.surveyorId !== req.authUser!.userId) {
          throw forbidden('Cannot view fabric selections for another team member visit');
        }
      }
      const result = await store.listFabricSelections({
        siteVisitId,
        page: pag.page,
        limit: pag.limit,
      });
      res.status(200).json({ data: result.items, meta: result.meta });
    }),
  );

  router.post(
    '/',
    asyncHandler(async (req, res) => {
      const input = createFabricSelectionSchema.parse(req.body);
      if (isFieldRole(req.authUser!.role)) {
        const visit = await store.getSiteVisit(input.siteVisitId);
        if (visit.surveyorId !== req.authUser!.userId) {
          throw forbidden('Cannot add fabric selections to another team member visit');
        }
      }
      const created = await store.createFabricSelection(input, req.authUser!.userId);
      res.status(201).json({ data: created });
    }),
  );

  router.patch(
    '/:id',
    asyncHandler(async (req, res) => {
      const existing = await store.getFabricSelection(String(req.params.id));
      if (isFieldRole(req.authUser!.role)) {
        const visit = await store.getSiteVisit(existing.siteVisitId);
        if (visit.surveyorId !== req.authUser!.userId) {
          throw forbidden('Cannot update fabric selections for another team member visit');
        }
      }
      const input = updateFabricSelectionSchema.parse(req.body);
      const updated = await store.updateFabricSelection(
        String(req.params.id),
        input,
        req.authUser!.userId,
      );
      res.status(200).json({ data: updated });
    }),
  );

  router.delete(
    '/:id',
    asyncHandler(async (req, res) => {
      const existing = await store.getFabricSelection(String(req.params.id));
      if (isFieldRole(req.authUser!.role)) {
        const visit = await store.getSiteVisit(existing.siteVisitId);
        if (visit.surveyorId !== req.authUser!.userId) {
          throw forbidden('Cannot delete fabric selections for another team member visit');
        }
      }
      await store.deleteFabricSelection(String(req.params.id), req.authUser!.userId);
      res.status(204).send();
    }),
  );

  return router;
}
