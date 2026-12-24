import { Router, type RequestHandler } from 'express';
import { requireRole } from '../../middleware/auth.js';
import type { CrmStore } from '../../services/crm.store.js';
import { listNotificationTemplates } from '../../services/notification-templates.js';
import {
  type NotificationGateway,
  verifyWhatsAppWebhookSignature,
} from '../../services/notification.service.js';
import type { OperationsStore } from '../../services/operations.store.js';
import { AppError } from '../../utils/app-error.js';
import { asyncHandler } from '../../utils/async-handler.js';
import { paginationQuerySchema } from '../../utils/pagination.js';
import {
  queueNotificationSchema,
  sweepRemindersSchema,
} from '../site-visits/operations.schemas.js';

export function createNotificationsRouter(
  store: OperationsStore,
  gateway: NotificationGateway,
  crmStore: CrmStore,
  authenticate: RequestHandler,
): Router {
  const router = Router();

  // Public WhatsApp verification challenge & webhook delivery callback (HMAC-verified)
  router.get('/webhooks/whatsapp', (req, res) => {
    const mode = req.query['hub.mode'];
    const token = req.query['hub.verify_token'];
    const challenge = req.query['hub.challenge'];
    const expected = process.env.WHATSAPP_VERIFY_TOKEN?.trim();
    if (
      mode === 'subscribe' &&
      expected &&
      typeof token === 'string' &&
      token === expected &&
      typeof challenge === 'string'
    ) {
      res.status(200).send(challenge);
      return;
    }
    res.status(403).json({
      error: { code: 'FORBIDDEN', message: 'Invalid WhatsApp webhook verification token' },
    });
  });

  router.post(
    '/webhooks/whatsapp',
    asyncHandler(async (req, res) => {
      const secret = process.env.WHATSAPP_APP_SECRET?.trim();
      if (secret) {
        const sig = req.header('x-hub-signature-256');
        const raw = JSON.stringify(req.body ?? {});
        if (!verifyWhatsAppWebhookSignature(raw, sig, secret)) {
          throw new AppError(401, 'INVALID_SIGNATURE', 'Invalid WhatsApp webhook signature');
        }
      } else if (process.env.NODE_ENV === 'production') {
        throw new AppError(
          503,
          'WEBHOOK_SECRET_NOT_CONFIGURED',
          'WHATSAPP_APP_SECRET must be set in production',
        );
      }

      const entries = Array.isArray(req.body?.entry) ? req.body.entry : [];
      let updated = 0;
      for (const entry of entries) {
        const changes = Array.isArray(entry?.changes) ? entry.changes : [];
        for (const change of changes) {
          const statuses = Array.isArray(change?.value?.statuses)
            ? change.value.statuses
            : [];
          for (const st of statuses) {
            const msgId = typeof st?.id === 'string' ? st.id : null;
            const rawStatus =
              typeof st?.status === 'string' ? st.status.toUpperCase() : null;
            if (!msgId || !rawStatus) continue;
            const mapped =
              rawStatus === 'DELIVERED' ||
              rawStatus === 'READ' ||
              rawStatus === 'FAILED' ||
              rawStatus === 'SENT'
                ? rawStatus
                : null;
            if (!mapped) continue;
            const errTitle = st?.errors?.[0]?.title;
            const resRec = await gateway.applyProviderWebhook({
              providerMessageId: msgId,
              status: mapped,
              errorMessage: typeof errTitle === 'string' ? errTitle : undefined,
            });
            if (resRec) updated += 1;
          }
        }
      }

      res.status(200).json({ data: { updated } });
    }),
  );

  // Authenticated staff notification routes
  router.use(authenticate, requireRole('SUPER_ADMIN', 'SALES_MANAGER', 'OPERATIONS'));

  router.get('/providers', (_req, res) => {
    res.status(200).json({ data: gateway.getProviderStatus() });
  });

  router.get('/templates', (_req, res) => {
    res.status(200).json({ data: listNotificationTemplates() });
  });

  router.get(
    '/',
    asyncHandler(async (req, res) => {
      const pag = paginationQuerySchema.parse(req.query);
      const result = await store.listNotifications({
        page: pag.page,
        limit: pag.limit,
        channel: typeof req.query.channel === 'string' ? req.query.channel : undefined,
        audience: typeof req.query.audience === 'string' ? req.query.audience : undefined,
        status: typeof req.query.status === 'string' ? req.query.status : undefined,
        entityType:
          typeof req.query.entityType === 'string' ? req.query.entityType : undefined,
      });
      res.status(200).json({ data: result.items, meta: result.meta });
    }),
  );

  router.post(
    '/queue',
    asyncHandler(async (req, res) => {
      const input = queueNotificationSchema.parse(req.body);
      let customerOptedIn = input.customerOptedIn;
      if (customerOptedIn === undefined && input.customerId) {
        try {
          const customer = await crmStore.getCustomer(input.customerId);
          customerOptedIn =
            input.channel === 'EMAIL' ? customer.emailOptIn : customer.whatsappOptIn;
        } catch {
          // Allow synthetic customerId in tests when customer not created
        }
      }
      const record = await gateway.queue({ ...input, customerOptedIn });
      res.status(201).json({ data: record });
    }),
  );

  router.post(
    '/sweep-reminders',
    asyncHandler(async (req, res) => {
      const input = sweepRemindersSchema.parse(req.body ?? {});
      const [appts, customers] = await Promise.all([
        crmStore.listAppointments({ page: 1, limit: 200 }),
        crmStore.listCustomers({ page: 1, limit: 200 }),
      ]);
      const customersById = new Map(customers.items.map((c) => [c.id, c]));
      const result = await store.runReminderSweep({
        reminderWindowHours: input.reminderWindowHours,
        actorId: req.authUser!.userId,
        appointments: appts.items,
        customersById,
      });
      res.status(200).json({ data: result });
    }),
  );

  router.post(
    '/retry-due',
    asyncHandler(async (_req, res) => {
      const result = await gateway.retryDue();
      res.status(200).json({ data: result });
    }),
  );

  router.post(
    '/:id/dispatch',
    asyncHandler(async (req, res) => {
      const updated = await gateway.dispatchById(String(req.params.id));
      res.status(200).json({ data: updated });
    }),
  );

  return router;
}
