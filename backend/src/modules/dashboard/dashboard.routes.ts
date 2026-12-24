import { Router, type RequestHandler } from 'express';
import type { PrismaClient } from '@prisma/client';
import type { StaffRole } from '../../middleware/auth.js';
import type { CrmStore } from '../../services/crm.store.js';
import type { OperationsStore } from '../../services/operations.store.js';
import { asyncHandler } from '../../utils/async-handler.js';

export interface DashboardSummaryDto {
  totalLeads: number;
  newEnquiries: number;
  upcomingAppointments: number;
  completedVisits: number;
  pendingQuotations: number;
  approvedQuotations: number;
  activeOrders: number;
  pendingInstallations: number;
}

export interface DashboardService {
  getSummary(role: StaffRole, userId: string): Promise<DashboardSummaryDto>;
}

export class PrismaDashboardService implements DashboardService {
  constructor(private readonly prisma: PrismaClient) {}

  async getSummary(role: StaffRole, userId: string): Promise<DashboardSummaryDto> {
    const isFieldMember = role === 'TEAM_MEMBER' || role === 'SURVEYOR';
    const apptFilter = isFieldMember ? { assignedToId: userId } : {};
    const visitFilter = isFieldMember ? { surveyorId: userId } : {};

    const [
      totalLeads,
      newEnquiries,
      upcomingAppointments,
      completedVisits,
      pendingQuotations,
      approvedQuotations,
      activeOrders,
      pendingInstallations,
    ] = await Promise.all([
      isFieldMember ? Promise.resolve(0) : this.prisma.lead.count(),
      isFieldMember
        ? Promise.resolve(0)
        : this.prisma.lead.count({ where: { status: 'NEW' } }),
      this.prisma.consultationAppointment.count({
        where: {
          ...apptFilter,
          status: { in: ['REQUESTED', 'CONFIRMED', 'ASSIGNED', 'RESCHEDULED'] },
        },
      }),
      this.prisma.siteVisit.count({
        where: { ...visitFilter, status: 'SUBMITTED' },
      }),
      isFieldMember
        ? Promise.resolve(0)
        : this.prisma.quotation.count({
            where: { status: { in: ['DRAFT', 'SENT', 'VIEWED'] } },
          }),
      isFieldMember
        ? Promise.resolve(0)
        : this.prisma.quotation.count({ where: { status: 'APPROVED' } }),
      isFieldMember
        ? Promise.resolve(0)
        : this.prisma.order.count({
            where: { status: { notIn: ['COMPLETED', 'CLOSED', 'CANCELLED'] } },
          }),
      isFieldMember
        ? Promise.resolve(0)
        : this.prisma.order.count({
            where: {
              status: { in: ['READY_FOR_INSTALL', 'INSTALLATION_SCHEDULED'] },
            },
          }),
    ]);

    return {
      totalLeads,
      newEnquiries,
      upcomingAppointments,
      completedVisits,
      pendingQuotations,
      approvedQuotations,
      activeOrders,
      pendingInstallations,
    };
  }
}

export class InMemoryDashboardService implements DashboardService {
  constructor(
    private readonly crmStore: CrmStore,
    private readonly operationsStore: OperationsStore,
  ) {}

  async getSummary(role: StaffRole, userId: string): Promise<DashboardSummaryDto> {
    const isFieldMember = role === 'TEAM_MEMBER' || role === 'SURVEYOR';

    const [leads, appts, visits, quotes, orders] = await Promise.all([
      this.crmStore.listLeads({ page: 1, limit: 1000 }),
      this.crmStore.listAppointments({
        page: 1,
        limit: 1000,
        ...(isFieldMember ? { assignedToId: userId } : {}),
      }),
      this.operationsStore.listSiteVisits({
        page: 1,
        limit: 1000,
        ...(isFieldMember ? { surveyorId: userId } : {}),
      }),
      this.operationsStore.listQuotations({ page: 1, limit: 1000 }),
      this.operationsStore.listOrders({ page: 1, limit: 1000 }),
    ]);

    return {
      totalLeads: isFieldMember ? 0 : leads.meta.total,
      newEnquiries: isFieldMember
        ? 0
        : leads.items.filter((l) => l.status === 'NEW').length,
      upcomingAppointments: appts.items.filter((a) =>
        ['REQUESTED', 'CONFIRMED', 'ASSIGNED', 'RESCHEDULED'].includes(a.status),
      ).length,
      completedVisits: visits.items.filter((v) => v.status === 'SUBMITTED').length,
      pendingQuotations: isFieldMember
        ? 0
        : quotes.items.filter((q) => ['DRAFT', 'SENT', 'VIEWED'].includes(q.status))
            .length,
      approvedQuotations: isFieldMember
        ? 0
        : quotes.items.filter((q) => q.status === 'APPROVED').length,
      activeOrders: isFieldMember
        ? 0
        : orders.items.filter(
            (o) =>
              o.status !== 'COMPLETED' &&
              o.status !== 'CLOSED' &&
              o.status !== 'CANCELLED',
          ).length,
      pendingInstallations: isFieldMember
        ? 0
        : orders.items.filter((o) =>
            ['READY_FOR_INSTALL', 'INSTALLATION_SCHEDULED'].includes(o.status),
          ).length,
    };
  }
}

export function createDashboardRouter(
  service: DashboardService,
  authenticate: RequestHandler,
): Router {
  const router = Router();
  router.use(authenticate);

  router.get(
    '/summary',
    asyncHandler(async (req, res) => {
      const summary = await service.getSummary(
        req.authUser!.role,
        req.authUser!.userId,
      );
      res.status(200).json({ data: summary });
    }),
  );

  return router;
}
