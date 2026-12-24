import { Router, type RequestHandler } from 'express';
import { requireRole } from '../../middleware/auth.js';
import type { OperationsStore } from '../../services/operations.store.js';
import { asyncHandler } from '../../utils/async-handler.js';
import { paginationQuerySchema } from '../../utils/pagination.js';
import {
  recordPaymentSchema,
  updateOrderStatusSchema,
} from '../site-visits/operations.schemas.js';

export function createOrdersRouter(
  store: OperationsStore,
  authenticate: RequestHandler,
): Router {
  const router = Router();
  router.use(
    authenticate,
    requireRole('SUPER_ADMIN', 'OPERATIONS', 'SALES_MANAGER', 'INSTALLER'),
  );

  router.get(
    '/',
    asyncHandler(async (req, res) => {
      const pag = paginationQuerySchema.parse(req.query);
      const installerFilter =
        req.authUser!.role === 'INSTALLER'
          ? req.authUser!.userId
          : typeof req.query.installerId === 'string'
            ? req.query.installerId
            : undefined;

      const result = await store.listOrders({
        page: pag.page,
        limit: pag.limit,
        status: typeof req.query.status === 'string' ? req.query.status : undefined,
        installerId: installerFilter,
        customerId:
          typeof req.query.customerId === 'string' ? req.query.customerId : undefined,
      });
      res.status(200).json({ data: result.items, meta: result.meta });
    }),
  );

  router.get(
    '/:id',
    asyncHandler(async (req, res) => {
      const order = await store.getOrder(String(req.params.id));
      res.status(200).json({ data: order });
    }),
  );

  router.get(
    '/:id/payments',
    asyncHandler(async (req, res) => {
      const payments = await store.listOrderPayments(String(req.params.id));
      res.status(200).json({ data: payments });
    }),
  );

  router.post(
    '/from-quotation/:quotationId',
    requireRole('SUPER_ADMIN', 'OPERATIONS', 'SALES_MANAGER'),
    asyncHandler(async (req, res) => {
      const order = await store.createOrderFromQuotation(
        String(req.params.quotationId),
        req.authUser!.userId,
      );
      res.status(201).json({ data: order });
    }),
  );

  router.patch(
    '/:id/status',
    requireRole('SUPER_ADMIN', 'OPERATIONS', 'INSTALLER'),
    asyncHandler(async (req, res) => {
      const input = updateOrderStatusSchema.parse(req.body);
      const updated = await store.updateOrderStatus(
        String(req.params.id),
        input,
        req.authUser!.userId,
      );
      res.status(200).json({ data: updated });
    }),
  );

  router.post(
    '/:id/payments',
    requireRole('SUPER_ADMIN', 'OPERATIONS', 'SALES_MANAGER'),
    asyncHandler(async (req, res) => {
      const input = recordPaymentSchema.parse(req.body);
      const result = await store.recordPayment(
        String(req.params.id),
        input,
        req.authUser!.userId,
      );
      res.status(201).json({ data: result });
    }),
  );

  return router;
}
