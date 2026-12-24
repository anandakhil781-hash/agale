import { Router, type RequestHandler } from 'express';
import { requireRole } from '../../middleware/auth.js';
import type { CrmStore } from '../../services/crm.store.js';
import {
  buildCalendarFeedIcs,
  buildGoogleMapsDirectionsUrl,
} from '../../services/integrations.service.js';
import { badRequest, notFound } from '../../utils/app-error.js';
import { asyncHandler } from '../../utils/async-handler.js';

export function createIntegrationsRouter(
  crmStore: CrmStore,
  authenticate: RequestHandler,
): Router {
  const router = Router();

  // Publicly accessible ONLY with a valid per-user cryptographic calendarFeedToken
  router.get(
    '/calendar/feed/:token.ics',
    asyncHandler(async (req, res) => {
      const token = String(req.params.token ?? '').trim();
      const feed = token ? await crmStore.findCalendarFeedByToken(token) : null;
      if (!feed) {
        throw notFound('Authorised calendar feed token not found or inactive');
      }

      const ics = buildCalendarFeedIcs(
        `Nikkoo Curtains — ${feed.user.fullName}`,
        feed.appointments,
      );
      res.setHeader('Content-Type', 'text/calendar; charset=utf-8');
      res.setHeader(
        'Content-Disposition',
        `inline; filename="nikkoo-schedule-${feed.user.id.slice(0, 8)}.ics"`,
      );
      res.status(200).send(ics);
    }),
  );

  // Generate/retrieve the current authenticated staff member's calendar subscription feed URL
  router.post(
    '/calendar/token',
    authenticate,
    requireRole('SUPER_ADMIN', 'SALES_MANAGER', 'OPERATIONS', 'TEAM_MEMBER', 'SURVEYOR'),
    asyncHandler(async (req, res) => {
      const token = await crmStore.getOrRotateCalendarFeedToken(req.authUser!.userId);
      const base = (
        process.env.APP_PUBLIC_BASE_URL?.trim() || 'http://localhost:4000'
      ).replace(/\/+$/, '');
      const feedPath = `/api/v1/integrations/calendar/feed/${token}.ics`;
      res.status(200).json({
        data: {
          token,
          feedPath,
          feedUrl: `${base}${feedPath}`,
        },
      });
    }),
  );

  // Build verified Google Maps directions URL from a saved customer or raw address
  router.get(
    '/maps/directions',
    authenticate,
    asyncHandler(async (req, res) => {
      const customerId =
        typeof req.query.customerId === 'string' ? req.query.customerId : undefined;
      const addressQuery =
        typeof req.query.address === 'string' ? req.query.address : undefined;

      let url: string | null = null;
      if (customerId) {
        const customer = await crmStore.getCustomer(customerId);
        url = customer.mapDirectionsUrl;
      } else if (addressQuery) {
        url = buildGoogleMapsDirectionsUrl([addressQuery]);
      }

      if (!url) {
        throw badRequest('Provide a saved customerId with an address or an address query');
      }

      res.status(200).json({ data: { mapDirectionsUrl: url } });
    }),
  );

  return router;
}
