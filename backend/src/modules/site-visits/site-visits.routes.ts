import { Router, type RequestHandler } from 'express';
import multer from 'multer';
import { requireRole, type StaffRole } from '../../middleware/auth.js';
import type { CrmStore } from '../../services/crm.store.js';
import type { OperationsStore } from '../../services/operations.store.js';
import type { UploadStorageService } from '../../services/upload-storage.service.js';
import { badRequest, forbidden } from '../../utils/app-error.js';
import { asyncHandler } from '../../utils/async-handler.js';
import { paginationQuerySchema } from '../../utils/pagination.js';
import {
  createSiteVisitSchema,
  submitSiteVisitSchema,
  updateSiteVisitSchema,
} from './operations.schemas.js';

function isFieldMemberRole(role: StaffRole): boolean {
  return role === 'TEAM_MEMBER' || role === 'SURVEYOR';
}

export function createSiteVisitsRouter(
  store: OperationsStore,
  crmStore: CrmStore,
  storageService: UploadStorageService,
  authenticate: RequestHandler,
): Router {
  const router = Router();
  router.use(
    authenticate,
    requireRole('SUPER_ADMIN', 'SALES_MANAGER', 'TEAM_MEMBER', 'SURVEYOR'),
  );

  const upload = multer({
    storage: multer.memoryStorage(),
    limits: { files: 5, fileSize: 5 * 1024 * 1024 },
  });

  router.get(
    '/dashboard',
    asyncHandler(async (req, res) => {
      const todayIso = new Date().toISOString().slice(0, 10);
      const isField = isFieldMemberRole(req.authUser!.role);
      const apptsRes = await crmStore.listAppointments({
        page: 1,
        limit: 200,
        assignedToId: isField ? req.authUser!.userId : undefined,
      });
      const visitsRes = await store.listSiteVisits({
        page: 1,
        limit: 200,
        surveyorId: isField ? req.authUser!.userId : undefined,
      });
      const visitByAppt = new Map(visitsRes.items.map((v) => [v.appointmentId, v]));

      const enriched = apptsRes.items.map((a) => {
        const v = visitByAppt.get(a.id);
        return {
          ...a,
          siteVisitId: v?.id ?? a.siteVisitId ?? null,
          siteVisitStatus: v?.status ?? a.siteVisitStatus ?? null,
        };
      });

      const todaysAppointments = enriched.filter(
        (a) => a.scheduledDate === todayIso && a.status !== 'CANCELLED',
      );
      const upcomingAppointments = enriched.filter(
        (a) =>
          a.scheduledDate >= todayIso &&
          ['REQUESTED', 'CONFIRMED', 'ASSIGNED', 'RESCHEDULED'].includes(a.status),
      );
      const completedAppointments = enriched.filter(
        (a) => a.status === 'COMPLETED' || a.siteVisitStatus === 'SUBMITTED',
      );
      const pendingVisitUpdates = enriched.filter(
        (a) =>
          a.status !== 'CANCELLED' &&
          a.status !== 'COMPLETED' &&
          a.siteVisitStatus !== 'SUBMITTED',
      );

      res.status(200).json({
        data: {
          counts: {
            todaysAppointments: todaysAppointments.length,
            upcomingAppointments: upcomingAppointments.length,
            completedAppointments: completedAppointments.length,
            pendingVisitUpdates: pendingVisitUpdates.length,
          },
          todaysAppointments,
          upcomingAppointments,
          completedAppointments,
          pendingVisitUpdates,
        },
      });
    }),
  );

  router.get(
    '/',
    asyncHandler(async (req, res) => {
      const pag = paginationQuerySchema.parse(req.query);
      const surveyorId = isFieldMemberRole(req.authUser!.role)
        ? req.authUser!.userId
        : typeof req.query.surveyorId === 'string'
          ? req.query.surveyorId
          : undefined;

      const result = await store.listSiteVisits({
        page: pag.page,
        limit: pag.limit,
        status: typeof req.query.status === 'string' ? req.query.status : undefined,
        surveyorId,
      });
      res.status(200).json({ data: result.items, meta: result.meta });
    }),
  );

  router.get(
    '/by-appointment/:appointmentId',
    asyncHandler(async (req, res) => {
      const appointmentId = String(req.params.appointmentId);
      const appt = await crmStore.getAppointment(appointmentId);
      if (isFieldMemberRole(req.authUser!.role) && appt.assignedToId !== req.authUser!.userId) {
        throw forbidden('Team members may only access appointments assigned to them');
      }
      const visit = await store.findSiteVisitByAppointmentId(appointmentId);
      res.status(200).json({ data: visit });
    }),
  );

  router.post(
    '/',
    asyncHandler(async (req, res) => {
      const input = createSiteVisitSchema.parse(req.body);
      const appt = await crmStore.getAppointment(input.appointmentId);
      if (isFieldMemberRole(req.authUser!.role) && appt.assignedToId !== req.authUser!.userId) {
        throw forbidden('You can only start site visits for appointments assigned to you');
      }
      const visit = await store.createSiteVisit(input, req.authUser!.userId);
      res.status(201).json({ data: visit });
    }),
  );

  router.get(
    '/:id',
    asyncHandler(async (req, res) => {
      const visit = await store.getSiteVisit(String(req.params.id));
      if (isFieldMemberRole(req.authUser!.role) && visit.surveyorId !== req.authUser!.userId) {
        throw forbidden('Team members may only view their own site visit records');
      }
      res.status(200).json({ data: visit });
    }),
  );

  router.patch(
    '/:id',
    asyncHandler(async (req, res) => {
      const existing = await store.getSiteVisit(String(req.params.id));
      if (isFieldMemberRole(req.authUser!.role) && existing.surveyorId !== req.authUser!.userId) {
        throw forbidden('Team members may only update their own site visit records');
      }
      const input = updateSiteVisitSchema.parse(req.body);
      const updated = await store.updateSiteVisit(
        String(req.params.id),
        input,
        req.authUser!.userId,
      );
      res.status(200).json({ data: updated });
    }),
  );

  router.post(
    '/:id/photos',
    upload.array('photos', 5),
    asyncHandler(async (req, res) => {
      const existing = await store.getSiteVisit(String(req.params.id));
      if (isFieldMemberRole(req.authUser!.role) && existing.surveyorId !== req.authUser!.userId) {
        throw forbidden('Team members may only upload photos to their own site visits');
      }
      const files = (req.files as Express.Multer.File[] | undefined) ?? [];
      if (files.length === 0) {
        throw badRequest('At least one image file is required');
      }
      const saved = await Promise.all(
        files.map((f) => storageService.saveBookingPhoto(f.buffer, f.mimetype)),
      );
      const updated = await store.addSiteVisitPhotos(
        String(req.params.id),
        saved.map((s) => s.objectKey),
        req.authUser!.userId,
      );
      res.status(201).json({ data: updated });
    }),
  );

  router.patch(
    '/:id/submit',
    asyncHandler(async (req, res) => {
      const existing = await store.getSiteVisit(String(req.params.id));
      if (isFieldMemberRole(req.authUser!.role) && existing.surveyorId !== req.authUser!.userId) {
        throw forbidden('Team members may only submit their own site visit records');
      }
      const input = submitSiteVisitSchema.parse(req.body ?? {});
      const visit = await store.submitSiteVisit(
        String(req.params.id),
        input,
        req.authUser!.userId,
      );
      res.status(200).json({ data: visit });
    }),
  );

  return router;
}
