import { Router, type RequestHandler } from 'express';
import { requireRole } from '../../middleware/auth.js';
import type { CrmStore } from '../../services/crm.store.js';
import type { OperationsStore } from '../../services/operations.store.js';
import { generateQuotationPdfBuffer } from '../../services/quotation-pdf.service.js';
import { asyncHandler } from '../../utils/async-handler.js';
import { paginationQuerySchema } from '../../utils/pagination.js';
import {
  createQuotationSchema,
  reviseQuotationSchema,
  shareQuotationSchema,
  updateQuotationSchema,
  updateQuotationStatusSchema,
} from '../site-visits/operations.schemas.js';

export function createQuotationsRouter(
  store: OperationsStore,
  crmStore: CrmStore,
  authenticate: RequestHandler,
): Router {
  const router = Router();
  router.use(authenticate, requireRole('SUPER_ADMIN', 'SALES_MANAGER'));

  router.get(
    '/',
    asyncHandler(async (req, res) => {
      const pag = paginationQuerySchema.parse(req.query);
      const result = await store.listQuotations({
        page: pag.page,
        limit: pag.limit,
        status: typeof req.query.status === 'string' ? req.query.status : undefined,
        customerId:
          typeof req.query.customerId === 'string' ? req.query.customerId : undefined,
        search: typeof req.query.search === 'string' ? req.query.search : undefined,
      });
      res.status(200).json({ data: result.items, meta: result.meta });
    }),
  );

  router.post(
    '/',
    asyncHandler(async (req, res) => {
      const input = createQuotationSchema.parse(req.body);
      const created = await store.createQuotation(input, req.authUser!.userId);
      res.status(201).json({ data: created });
    }),
  );

  router.get(
    '/:id',
    asyncHandler(async (req, res) => {
      const quotation = await store.getQuotation(String(req.params.id));
      res.status(200).json({ data: quotation });
    }),
  );

  router.patch(
    '/:id',
    asyncHandler(async (req, res) => {
      const input = updateQuotationSchema.parse(req.body);
      const updated = await store.updateQuotation(
        String(req.params.id),
        input,
        req.authUser!.userId,
      );
      res.status(200).json({ data: updated });
    }),
  );

  router.post(
    '/:id/revise',
    asyncHandler(async (req, res) => {
      const input = reviseQuotationSchema.parse(req.body);
      const revised = await store.reviseQuotation(
        String(req.params.id),
        input,
        req.authUser!.userId,
      );
      res.status(201).json({ data: revised });
    }),
  );

  router.get(
    '/:id/revisions',
    asyncHandler(async (req, res) => {
      const revisions = await store.listQuotationRevisions(String(req.params.id));
      res.status(200).json({ data: revisions });
    }),
  );

  router.get(
    '/:id/pdf',
    asyncHandler(async (req, res) => {
      const quotation = await store.getQuotation(String(req.params.id));
      let customerInfo: {
        fullName: string;
        phone?: string | null;
        email?: string | null;
        address?: string | null;
      } = { fullName: `Customer ${quotation.customerId}` };
      try {
        const customer = await crmStore.getCustomer(quotation.customerId);
        customerInfo = {
          fullName: customer.fullName,
          phone: customer.phone,
          email: customer.email,
          address: [customer.addressLine1, customer.city].filter(Boolean).join(', '),
        };
      } catch {
        // Fallback when in-memory test quotation uses synthetic customerId
      }

      const pdfBuffer = await generateQuotationPdfBuffer(quotation, customerInfo);
      res.setHeader('Content-Type', 'application/pdf');
      res.setHeader(
        'Content-Disposition',
        `inline; filename="${quotation.quoteNumber}-v${quotation.version}.pdf"`,
      );
      res.status(200).send(pdfBuffer);
    }),
  );

  router.post(
    '/:id/share',
    asyncHandler(async (req, res) => {
      const input = shareQuotationSchema.parse(req.body);
      const quotation = await store.getQuotation(String(req.params.id));
      const customer = await crmStore.getCustomer(quotation.customerId);
      const shared = await store.shareQuotation({
        id: quotation.id,
        channel: input.channel,
        customer,
        recipient: input.recipient,
        message: input.message,
        actorId: req.authUser!.userId,
      });
      res.status(200).json({ data: shared });
    }),
  );

  router.patch(
    '/:id/status',
    asyncHandler(async (req, res) => {
      const input = updateQuotationStatusSchema.parse(req.body);
      const updated = await store.updateQuotationStatus(
        String(req.params.id),
        input,
        req.authUser!.userId,
      );
      res.status(200).json({ data: updated });
    }),
  );

  return router;
}
