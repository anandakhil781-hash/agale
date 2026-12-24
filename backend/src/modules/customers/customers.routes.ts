import { Router, type RequestHandler } from 'express';
import { requireRole } from '../../middleware/auth.js';
import type { CrmStore } from '../../services/crm.store.js';
import { asyncHandler } from '../../utils/async-handler.js';
import { paginationQuerySchema } from '../../utils/pagination.js';
import {
  createCustomerSchema,
  updateCustomerPreferencesSchema,
  updateCustomerSchema,
} from '../team/crm.schemas.js';

export function createCustomersRouter(
  store: CrmStore,
  authenticate: RequestHandler,
): Router {
  const router = Router();
  router.use(authenticate, requireRole('SUPER_ADMIN', 'SALES_MANAGER', 'SURVEYOR'));

  router.get(
    '/',
    asyncHandler(async (req, res) => {
      const pag = paginationQuerySchema.parse(req.query);
      const result = await store.listCustomers({
        page: pag.page,
        limit: pag.limit,
        search: pag.search,
      });
      res.status(200).json({ data: result.items, meta: result.meta });
    }),
  );

  router.get(
    '/:id',
    asyncHandler(async (req, res) => {
      const customer = await store.getCustomer(String(req.params.id));
      res.status(200).json({ data: customer });
    }),
  );

  router.post(
    '/',
    requireRole('SUPER_ADMIN', 'SALES_MANAGER'),
    asyncHandler(async (req, res) => {
      const input = createCustomerSchema.parse(req.body);
      const customer = await store.createCustomer(input, req.authUser!.userId);
      res.status(201).json({ data: customer });
    }),
  );

  router.patch(
    '/:id',
    requireRole('SUPER_ADMIN', 'SALES_MANAGER'),
    asyncHandler(async (req, res) => {
      const input = updateCustomerSchema.parse(req.body);
      const customer = await store.updateCustomer(
        String(req.params.id),
        input,
        req.authUser!.userId,
      );
      res.status(200).json({ data: customer });
    }),
  );

  router.patch(
    '/:id/preferences',
    requireRole('SUPER_ADMIN', 'SALES_MANAGER', 'SURVEYOR'),
    asyncHandler(async (req, res) => {
      const input = updateCustomerPreferencesSchema.parse(req.body);
      const customer = await store.updateCustomerPreferences(
        String(req.params.id),
        input,
        req.authUser!.userId,
      );
      res.status(200).json({ data: customer });
    }),
  );

  return router;
}
