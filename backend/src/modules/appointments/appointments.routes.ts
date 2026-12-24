import { Router, type RequestHandler } from 'express';
import { requireRole } from '../../middleware/auth.js';
import type { CrmStore } from '../../services/crm.store.js';
import {
  buildCalendarFeedIcs,
  buildExternalCalendarLinks,
} from '../../services/integrations.service.js';
import { forbidden } from '../../utils/app-error.js';
import { asyncHandler } from '../../utils/async-handler.js';
import { paginationQuerySchema } from '../../utils/pagination.js';
import {
  assignAppointmentSchema,
  updateAppointmentStatusSchema,
} from '../team/crm.schemas.js';

export function createAppointmentsRouter(
  store: CrmStore,
  authenticate: RequestHandler,
): Router {
  const router = Router();
  router.use(
    authenticate,
    requireRole('SUPER_ADMIN', 'SALES_MANAGER', 'OPERATIONS', 'TEAM_MEMBER', 'SURVEYOR'),
  );

  router.get(
    '/',
    asyncHandler(async (req, res) => {
      const pag = paginationQuerySchema.parse(req.query);
      const isFieldMember =
        req.authUser!.role === 'TEAM_MEMBER' || req.authUser!.role === 'SURVEYOR';
      const assignedFilter = isFieldMember
        ? req.authUser!.userId
        : typeof req.query.assignedToId === 'string'
          ? req.query.assignedToId
          : undefined;

      const result = await store.listAppointments({
        page: pag.page,
        limit: pag.limit,
        status: typeof req.query.status === 'string' ? req.query.status : undefined,
        assignedToId: assignedFilter,
        dateFrom: typeof req.query.dateFrom === 'string' ? req.query.dateFrom : undefined,
        dateTo: typeof req.query.dateTo === 'string' ? req.query.dateTo : undefined,
      });
      res.status(200).json({ data: result.items, meta: result.meta });
    }),
  );

  router.get(
    '/:id',
    asyncHandler(async (req, res) => {
      const appointment = await store.getAppointment(String(req.params.id));
      const isFieldMember =
        req.authUser!.role === 'TEAM_MEMBER' || req.authUser!.role === 'SURVEYOR';
      if (isFieldMember && appointment.assignedToId !== req.authUser!.userId) {
        throw forbidden('Team members may only view appointments assigned to them');
      }
      res.status(200).json({ data: appointment });
    }),
  );

  router.get(
    '/:id/calendar.ics',
    asyncHandler(async (req, res) => {
      const appointment = await store.getAppointment(String(req.params.id));
      const isFieldMember =
        req.authUser!.role === 'TEAM_MEMBER' || req.authUser!.role === 'SURVEYOR';
      if (isFieldMember && appointment.assignedToId !== req.authUser!.userId) {
        throw forbidden('Team members may only export calendars for assigned appointments');
      }
      const ics = buildCalendarFeedIcs(
        `Nikkoo Appointment ${appointment.bookingReference}`,
        [appointment],
      );
      res.setHeader('Content-Type', 'text/calendar; charset=utf-8');
      res.setHeader(
        'Content-Disposition',
        `attachment; filename="${appointment.bookingReference}.ics"`,
      );
      res.status(200).send(ics);
    }),
  );

  router.get(
    '/:id/calendar-links',
    asyncHandler(async (req, res) => {
      const appointment = await store.getAppointment(String(req.params.id));
      const isFieldMember =
        req.authUser!.role === 'TEAM_MEMBER' || req.authUser!.role === 'SURVEYOR';
      if (isFieldMember && appointment.assignedToId !== req.authUser!.userId) {
        throw forbidden('Team members may only access links for assigned appointments');
      }
      const base =
        process.env.APP_PUBLIC_BASE_URL?.trim() || 'http://localhost:4000';
      res.status(200).json({
        data: buildExternalCalendarLinks(appointment, base),
      });
    }),
  );

  router.patch(
    '/:id/assign',
    requireRole('SUPER_ADMIN', 'SALES_MANAGER'),
    asyncHandler(async (req, res) => {
      const { assignedToId } = assignAppointmentSchema.parse(req.body);
      const updated = await store.assignAppointment(
        String(req.params.id),
        assignedToId,
        req.authUser!.userId,
      );
      res.status(200).json({ data: updated });
    }),
  );

  router.patch(
    '/:id/status',
    requireRole('SUPER_ADMIN', 'SALES_MANAGER', 'TEAM_MEMBER', 'SURVEYOR'),
    asyncHandler(async (req, res) => {
      const existing = await store.getAppointment(String(req.params.id));
      const isFieldMember =
        req.authUser!.role === 'TEAM_MEMBER' || req.authUser!.role === 'SURVEYOR';
      if (isFieldMember && existing.assignedToId !== req.authUser!.userId) {
        throw forbidden('Team members may only update appointments assigned to them');
      }
      const input = updateAppointmentStatusSchema.parse(req.body);
      const updated = await store.updateAppointmentStatus(
        String(req.params.id),
        input,
        req.authUser!.userId,
      );
      res.status(200).json({ data: updated });
    }),
  );

  return router;
}
