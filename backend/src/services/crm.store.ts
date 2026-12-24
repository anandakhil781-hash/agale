import crypto from 'node:crypto';
import argon2 from 'argon2';
import type { PrismaClient } from '@prisma/client';
import type { StaffRole } from '../middleware/auth.js';
import type { AuditService } from './audit.service.js';
import type { NotificationGateway } from './notification.service.js';
import { AppError, notFound } from '../utils/app-error.js';
import type { PaginationMeta } from '../utils/pagination.js';
import { buildPaginationMeta } from '../utils/pagination.js';
import type {
  createCustomerSchema,
  createLeadSchema,
  createTeamMemberSchema,
  updateAppointmentStatusSchema,
  updateCustomerPreferencesSchema,
  updateCustomerSchema,
  updateLeadSchema,
  updateTeamMemberSchema,
} from '../modules/team/crm.schemas.js';
import { buildGoogleMapsDirectionsUrl } from './integrations.service.js';
import type { z } from 'zod';

export interface PaginatedResult<T> {
  items: T[];
  meta: PaginationMeta;
}

export interface TeamMemberDto {
  id: string;
  fullName: string;
  email: string;
  phone: string;
  role: StaffRole;
  isActive: boolean;
  lastLoginAt: string | null;
  createdAt: string;
}

export interface CustomerDto {
  id: string;
  fullName: string;
  phone: string;
  whatsappPhone: string | null;
  email: string | null;
  addressLine1: string | null;
  city: string | null;
  pincode: string | null;
  notes: string | null;
  whatsappOptIn: boolean;
  emailOptIn: boolean;
  preferredChannel: 'WHATSAPP' | 'EMAIL';
  consentAcceptedAt: string | null;
  mapDirectionsUrl: string | null;
  createdAt: string;
}

export interface LeadDto {
  id: string;
  customerId: string;
  customerName?: string;
  source: string;
  status: string;
  assignedToId: string | null;
  estimatedBudgetMinor: number | null;
  notes: string | null;
  lostReason: string | null;
  createdAt: string;
}

export interface LeadDetailDto extends LeadDto {
  customer: CustomerDto;
  appointments: AppointmentDto[];
  quotationCount: number;
  orderCount: number;
}

export interface TeamWorkloadDto {
  member: TeamMemberDto;
  appointments: AppointmentDto[];
}

export interface AppointmentDto {
  id: string;
  bookingReference: string;
  customerId: string;
  customerName?: string;
  customerPhone?: string | null;
  customerWhatsapp?: string | null;
  assignedToId: string | null;
  scheduledDate: string;
  timeSlot: string;
  propertyLocation: string;
  address: string;
  mapDirectionsUrl?: string;
  propertyType: string;
  homeStage: string;
  roomCount: number;
  productInterests: string[];
  customerPhotoKeys?: string[];
  siteVisitId?: string | null;
  siteVisitStatus?: string | null;
  status: string;
  customerNotes: string | null;
  internalNotes: string | null;
  createdAt: string;
}

export interface CrmStore {
  listTeam(query: {
    page: number;
    limit: number;
    role?: string;
    isActive?: boolean;
    search?: string;
  }): Promise<PaginatedResult<TeamMemberDto>>;
  createTeamMember(
    input: z.infer<typeof createTeamMemberSchema>,
    actorId: string,
  ): Promise<TeamMemberDto>;
  updateTeamMember(
    id: string,
    input: z.infer<typeof updateTeamMemberSchema>,
    actorId: string,
  ): Promise<TeamMemberDto>;
  getTeamWorkload(id: string): Promise<TeamWorkloadDto>;

  listCustomers(query: {
    page: number;
    limit: number;
    search?: string;
  }): Promise<PaginatedResult<CustomerDto>>;
  getCustomer(id: string): Promise<CustomerDto>;
  createCustomer(
    input: z.infer<typeof createCustomerSchema>,
    actorId: string,
  ): Promise<CustomerDto>;
  updateCustomer(
    id: string,
    input: z.infer<typeof updateCustomerSchema>,
    actorId: string,
  ): Promise<CustomerDto>;
  updateCustomerPreferences(
    id: string,
    input: z.infer<typeof updateCustomerPreferencesSchema>,
    actorId: string,
  ): Promise<CustomerDto>;
  getOrRotateCalendarFeedToken(userId: string): Promise<string>;
  findCalendarFeedByToken(token: string): Promise<{
    user: TeamMemberDto;
    appointments: AppointmentDto[];
  } | null>;

  listLeads(query: {
    page: number;
    limit: number;
    status?: string;
    source?: string;
    assignedToId?: string;
    search?: string;
    sortBy?: string;
    sortOrder?: 'asc' | 'desc';
  }): Promise<PaginatedResult<LeadDto>>;
  getLeadDetail(id: string): Promise<LeadDetailDto>;
  createLead(
    input: z.infer<typeof createLeadSchema>,
    actorId: string,
  ): Promise<LeadDto>;
  updateLead(
    id: string,
    input: z.infer<typeof updateLeadSchema>,
    actorId: string,
  ): Promise<LeadDto>;

  listAppointments(query: {
    page: number;
    limit: number;
    status?: string;
    assignedToId?: string;
    dateFrom?: string;
    dateTo?: string;
  }): Promise<PaginatedResult<AppointmentDto>>;
  getAppointment(id: string): Promise<AppointmentDto>;
  assignAppointment(id: string, assignedToId: string, actorId: string): Promise<AppointmentDto>;
  updateAppointmentStatus(
    id: string,
    input: z.infer<typeof updateAppointmentStatusSchema>,
    actorId: string,
  ): Promise<AppointmentDto>;
}

export class PrismaCrmStore implements CrmStore {
  constructor(
    private readonly prisma: PrismaClient,
    private readonly audit: AuditService,
    private readonly notifications: NotificationGateway,
  ) {}

  async listTeam(query: {
    page: number;
    limit: number;
    role?: string;
    isActive?: boolean;
    search?: string;
  }): Promise<PaginatedResult<TeamMemberDto>> {
    const where = {
      ...(query.role ? { role: query.role as StaffRole } : {}),
      ...(query.isActive !== undefined ? { isActive: query.isActive } : {}),
      ...(query.search
        ? {
            OR: [
              { fullName: { contains: query.search, mode: 'insensitive' as const } },
              { email: { contains: query.search, mode: 'insensitive' as const } },
            ],
          }
        : {}),
    };

    const [total, rows] = await Promise.all([
      this.prisma.user.count({ where }),
      this.prisma.user.findMany({
        where,
        orderBy: { createdAt: 'desc' },
        skip: (query.page - 1) * query.limit,
        take: query.limit,
      }),
    ]);

    return {
      items: rows.map((u) => ({
        id: u.id,
        fullName: u.fullName,
        email: u.email,
        phone: u.phone,
        role: u.role as StaffRole,
        isActive: u.isActive,
        lastLoginAt: u.lastLoginAt?.toISOString() ?? null,
        createdAt: u.createdAt.toISOString(),
      })),
      meta: buildPaginationMeta(total, query.page, query.limit),
    };
  }

  async createTeamMember(
    input: z.infer<typeof createTeamMemberSchema>,
    actorId: string,
  ): Promise<TeamMemberDto> {
    const existing = await this.prisma.user.findFirst({
      where: { OR: [{ email: input.email }, { phone: input.phone }] },
    });
    if (existing) {
      throw new AppError(409, 'CONFLICT', 'A team member with this email or phone already exists');
    }

    const passwordHash = await argon2.hash(input.password);
    const created = await this.prisma.user.create({
      data: {
        fullName: input.fullName,
        email: input.email,
        phone: input.phone,
        passwordHash,
        role: input.role,
      },
    });

    await this.audit.record({
      actorId,
      action: 'TEAM_MEMBER_CREATED',
      entityType: 'User',
      entityId: created.id,
      changes: { role: created.role, email: created.email },
    });

    return {
      id: created.id,
      fullName: created.fullName,
      email: created.email,
      phone: created.phone,
      role: created.role as StaffRole,
      isActive: created.isActive,
      lastLoginAt: null,
      createdAt: created.createdAt.toISOString(),
    };
  }

  async updateTeamMember(
    id: string,
    input: z.infer<typeof updateTeamMemberSchema>,
    actorId: string,
  ): Promise<TeamMemberDto> {
    const existing = await this.prisma.user.findUnique({ where: { id } });
    if (!existing) throw notFound('Team member not found');

    const updated = await this.prisma.user.update({
      where: { id },
      data: input,
    });

    await this.audit.record({
      actorId,
      action: 'TEAM_MEMBER_UPDATED',
      entityType: 'User',
      entityId: updated.id,
      changes: input,
    });

    return {
      id: updated.id,
      fullName: updated.fullName,
      email: updated.email,
      phone: updated.phone,
      role: updated.role as StaffRole,
      isActive: updated.isActive,
      lastLoginAt: updated.lastLoginAt?.toISOString() ?? null,
      createdAt: updated.createdAt.toISOString(),
    };
  }

  async listCustomers(query: {
    page: number;
    limit: number;
    search?: string;
  }): Promise<PaginatedResult<CustomerDto>> {
    const where = query.search
      ? {
          OR: [
            { fullName: { contains: query.search, mode: 'insensitive' as const } },
            { phone: { contains: query.search } },
            { city: { contains: query.search, mode: 'insensitive' as const } },
          ],
        }
      : {};

    const [total, rows] = await Promise.all([
      this.prisma.customer.count({ where }),
      this.prisma.customer.findMany({
        where,
        orderBy: { createdAt: 'desc' },
        skip: (query.page - 1) * query.limit,
        take: query.limit,
      }),
    ]);

    return {
      items: rows.map((c) => this._mapCustomer(c)),
      meta: buildPaginationMeta(total, query.page, query.limit),
    };
  }

  private _mapCustomer(c: {
    id: string;
    fullName: string;
    phone: string;
    whatsappPhone: string | null;
    email: string | null;
    addressLine1: string | null;
    city: string | null;
    pincode: string | null;
    notes: string | null;
    whatsappOptIn: boolean;
    emailOptIn: boolean;
    preferredChannel: string;
    consentAcceptedAt: Date | null;
    createdAt: Date;
  }): CustomerDto {
    return {
      id: c.id,
      fullName: c.fullName,
      phone: c.phone,
      whatsappPhone: c.whatsappPhone,
      email: c.email,
      addressLine1: c.addressLine1,
      city: c.city,
      pincode: c.pincode,
      notes: c.notes,
      whatsappOptIn: c.whatsappOptIn,
      emailOptIn: c.emailOptIn,
      preferredChannel: (c.preferredChannel === 'EMAIL' ? 'EMAIL' : 'WHATSAPP'),
      consentAcceptedAt: c.consentAcceptedAt?.toISOString() ?? null,
      mapDirectionsUrl: buildGoogleMapsDirectionsUrl([c.addressLine1, c.city, c.pincode]),
      createdAt: c.createdAt.toISOString(),
    };
  }

  async getCustomer(id: string): Promise<CustomerDto> {
    const c = await this.prisma.customer.findUnique({ where: { id } });
    if (!c) throw notFound('Customer not found');
    return this._mapCustomer(c);
  }

  async createCustomer(
    input: z.infer<typeof createCustomerSchema>,
    actorId: string,
  ): Promise<CustomerDto> {
    const existing = await this.prisma.customer.findUnique({
      where: { phone: input.phone },
    });
    if (existing) {
      throw new AppError(409, 'CONFLICT', 'Customer with this phone number already exists');
    }

    const consented = Boolean(input.whatsappOptIn || input.emailOptIn);
    const c = await this.prisma.customer.create({
      data: {
        ...input,
        consentAcceptedAt: consented ? new Date() : null,
        communicationUpdatedAt: new Date(),
      },
    });
    await this.audit.record({
      actorId,
      action: 'CUSTOMER_CREATED',
      entityType: 'Customer',
      entityId: c.id,
    });
    return this._mapCustomer(c);
  }

  async updateCustomer(
    id: string,
    input: z.infer<typeof updateCustomerSchema>,
    actorId: string,
  ): Promise<CustomerDto> {
    const existing = await this.prisma.customer.findUnique({ where: { id } });
    if (!existing) throw notFound('Customer not found');
    const c = await this.prisma.customer.update({ where: { id }, data: input });
    await this.audit.record({
      actorId,
      action: 'CUSTOMER_UPDATED',
      entityType: 'Customer',
      entityId: c.id,
      changes: input,
    });
    return this._mapCustomer(c);
  }

  async updateCustomerPreferences(
    id: string,
    input: z.infer<typeof updateCustomerPreferencesSchema>,
    actorId: string,
  ): Promise<CustomerDto> {
    const existing = await this.prisma.customer.findUnique({ where: { id } });
    if (!existing) throw notFound('Customer not found');
    const now = new Date();
    const hasOptIn = input.whatsappOptIn || input.emailOptIn;
    const c = await this.prisma.customer.update({
      where: { id },
      data: {
        whatsappOptIn: input.whatsappOptIn,
        emailOptIn: input.emailOptIn,
        preferredChannel: input.preferredChannel,
        communicationUpdatedAt: now,
        ...(hasOptIn && !existing.consentAcceptedAt ? { consentAcceptedAt: now } : {}),
      },
    });
    await this.audit.record({
      actorId,
      action: 'CUSTOMER_PREFERENCES_UPDATED',
      entityType: 'Customer',
      entityId: id,
      changes: input,
    });
    return this._mapCustomer(c);
  }

  async getOrRotateCalendarFeedToken(userId: string): Promise<string> {
    const existing = await this.prisma.user.findUnique({ where: { id: userId } });
    if (!existing || !existing.isActive) throw notFound('Team member not found');
    if (existing.calendarFeedToken) return existing.calendarFeedToken;
    const token = crypto.randomBytes(24).toString('hex');
    await this.prisma.user.update({
      where: { id: userId },
      data: { calendarFeedToken: token },
    });
    return token;
  }

  async findCalendarFeedByToken(token: string) {
    const user = await this.prisma.user.findUnique({
      where: { calendarFeedToken: token },
    });
    if (!user || !user.isActive) return null;
    const isField = user.role === 'TEAM_MEMBER' || user.role === 'SURVEYOR';
    const appts = await this.prisma.consultationAppointment.findMany({
      where: {
        status: { not: 'CANCELLED' },
        ...(isField ? { assignedToId: user.id } : {}),
      },
      include: { customer: true, siteVisit: { select: { id: true, status: true } } },
      orderBy: { scheduledDate: 'asc' },
    });
    return {
      user: {
        id: user.id,
        fullName: user.fullName,
        email: user.email,
        phone: user.phone,
        role: user.role as StaffRole,
        isActive: user.isActive,
        lastLoginAt: user.lastLoginAt?.toISOString() ?? null,
        createdAt: user.createdAt.toISOString(),
      },
      appointments: appts.map((a) => this._mapAppointment(a)),
    };
  }

  async listLeads(query: {
    page: number;
    limit: number;
    status?: string;
    source?: string;
    assignedToId?: string;
    search?: string;
    sortBy?: string;
    sortOrder?: 'asc' | 'desc';
  }): Promise<PaginatedResult<LeadDto>> {
    const where = {
      ...(query.status ? { status: query.status as never } : {}),
      ...(query.source ? { source: query.source as never } : {}),
      ...(query.assignedToId ? { assignedToId: query.assignedToId } : {}),
      ...(query.search
        ? {
            customer: {
              OR: [
                { fullName: { contains: query.search, mode: 'insensitive' as const } },
                { phone: { contains: query.search } },
              ],
            },
          }
        : {}),
    };

    const dir = query.sortOrder ?? 'desc';
    const orderBy =
      query.sortBy === 'estimatedBudgetMinor'
        ? { estimatedBudgetMinor: dir }
        : query.sortBy === 'status'
          ? { status: dir }
          : { createdAt: dir };

    const [total, rows] = await Promise.all([
      this.prisma.lead.count({ where }),
      this.prisma.lead.findMany({
        where,
        include: { customer: true },
        orderBy,
        skip: (query.page - 1) * query.limit,
        take: query.limit,
      }),
    ]);

    return {
      items: rows.map((l) => ({
        id: l.id,
        customerId: l.customerId,
        customerName: l.customer.fullName,
        source: l.source,
        status: l.status,
        assignedToId: l.assignedToId,
        estimatedBudgetMinor: l.estimatedBudgetMinor,
        notes: l.notes,
        lostReason: l.lostReason,
        createdAt: l.createdAt.toISOString(),
      })),
      meta: buildPaginationMeta(total, query.page, query.limit),
    };
  }

  async getLeadDetail(id: string): Promise<LeadDetailDto> {
    const lead = await this.prisma.lead.findUnique({
      where: { id },
      include: {
        customer: {
          include: {
            consultations: { orderBy: { scheduledDate: 'desc' } },
            _count: { select: { quotations: true, orders: true } },
          },
        },
      },
    });
    if (!lead) throw notFound('Lead not found');

    return {
      id: lead.id,
      customerId: lead.customerId,
      customerName: lead.customer.fullName,
      source: lead.source,
      status: lead.status,
      assignedToId: lead.assignedToId,
      estimatedBudgetMinor: lead.estimatedBudgetMinor,
      notes: lead.notes,
      lostReason: lead.lostReason,
      createdAt: lead.createdAt.toISOString(),
      customer: {
        ...this._mapCustomer(lead.customer),
      },
      appointments: lead.customer.consultations.map((a) => this._mapAppointment(a)),
      quotationCount: lead.customer._count.quotations,
      orderCount: lead.customer._count.orders,
    };
  }

  async getTeamWorkload(id: string): Promise<TeamWorkloadDto> {
    const user = await this.prisma.user.findUnique({ where: { id } });
    if (!user) throw notFound('Team member not found');

    const appts = await this.prisma.consultationAppointment.findMany({
      where: { assignedToId: id },
      include: { customer: true },
      orderBy: { scheduledDate: 'asc' },
    });

    return {
      member: {
        id: user.id,
        fullName: user.fullName,
        email: user.email,
        phone: user.phone,
        role: user.role as StaffRole,
        isActive: user.isActive,
        lastLoginAt: user.lastLoginAt?.toISOString() ?? null,
        createdAt: user.createdAt.toISOString(),
      },
      appointments: appts.map((a) => this._mapAppointment(a)),
    };
  }

  async createLead(
    input: z.infer<typeof createLeadSchema>,
    actorId: string,
  ): Promise<LeadDto> {
    const customer = await this.prisma.customer.findUnique({
      where: { id: input.customerId },
    });
    if (!customer) throw notFound('Customer not found');

    const l = await this.prisma.lead.create({
      data: {
        customerId: input.customerId,
        source: input.source,
        assignedToId: input.assignedToId ?? null,
        estimatedBudgetMinor: input.estimatedBudgetMinor ?? null,
        notes: input.notes ?? null,
      },
      include: { customer: true },
    });

    await this.notifications.queue({
      customerId: l.customerId,
      audience: 'INTERNAL',
      channel: 'WHATSAPP',
      templateKey: 'internal_new_lead',
      recipient: process.env.OPS_ALERT_WHATSAPP?.trim() || 'ops-team@nikkoo.internal',
      entityType: 'Lead',
      entityId: l.id,
      payload: {
        customerName: l.customer.fullName,
        propertyLocation: l.customer.city ?? '-',
        source: l.source,
        productInterests: '-',
      },
    });

    await this.audit.record({
      actorId,
      action: 'LEAD_CREATED',
      entityType: 'Lead',
      entityId: l.id,
    });

    return {
      id: l.id,
      customerId: l.customerId,
      customerName: l.customer.fullName,
      source: l.source,
      status: l.status,
      assignedToId: l.assignedToId,
      estimatedBudgetMinor: l.estimatedBudgetMinor,
      notes: l.notes,
      lostReason: l.lostReason,
      createdAt: l.createdAt.toISOString(),
    };
  }

  async updateLead(
    id: string,
    input: z.infer<typeof updateLeadSchema>,
    actorId: string,
  ): Promise<LeadDto> {
    const existing = await this.prisma.lead.findUnique({ where: { id } });
    if (!existing) throw notFound('Lead not found');

    const l = await this.prisma.lead.update({
      where: { id },
      data: input,
      include: { customer: true },
    });

    await this.audit.record({
      actorId,
      action: 'LEAD_UPDATED',
      entityType: 'Lead',
      entityId: l.id,
      changes: input,
    });

    return {
      id: l.id,
      customerId: l.customerId,
      customerName: l.customer.fullName,
      source: l.source,
      status: l.status,
      assignedToId: l.assignedToId,
      estimatedBudgetMinor: l.estimatedBudgetMinor,
      notes: l.notes,
      lostReason: l.lostReason,
      createdAt: l.createdAt.toISOString(),
    };
  }

  async listAppointments(query: {
    page: number;
    limit: number;
    status?: string;
    assignedToId?: string;
    dateFrom?: string;
    dateTo?: string;
  }): Promise<PaginatedResult<AppointmentDto>> {
    const where = {
      ...(query.status ? { status: query.status as never } : {}),
      ...(query.assignedToId ? { assignedToId: query.assignedToId } : {}),
      ...(query.dateFrom || query.dateTo
        ? {
            scheduledDate: {
              ...(query.dateFrom ? { gte: new Date(`${query.dateFrom}T00:00:00.000Z`) } : {}),
              ...(query.dateTo ? { lte: new Date(`${query.dateTo}T23:59:59.999Z`) } : {}),
            },
          }
        : {}),
    };

    const [total, rows] = await Promise.all([
      this.prisma.consultationAppointment.count({ where }),
      this.prisma.consultationAppointment.findMany({
        where,
        include: { customer: true, siteVisit: { select: { id: true, status: true } } },
        orderBy: { scheduledDate: 'asc' },
        skip: (query.page - 1) * query.limit,
        take: query.limit,
      }),
    ]);

    return {
      items: rows.map((a) => this._mapAppointment(a)),
      meta: buildPaginationMeta(total, query.page, query.limit),
    };
  }

  async getAppointment(id: string): Promise<AppointmentDto> {
    const a = await this.prisma.consultationAppointment.findUnique({
      where: { id },
      include: { customer: true, siteVisit: { select: { id: true, status: true } } },
    });
    if (!a) throw notFound('Appointment not found');
    return this._mapAppointment(a);
  }

  async assignAppointment(
    id: string,
    assignedToId: string,
    actorId: string,
  ): Promise<AppointmentDto> {
    const [existing, assignee] = await Promise.all([
      this.prisma.consultationAppointment.findUnique({
        where: { id },
        include: { customer: true },
      }),
      this.prisma.user.findUnique({ where: { id: assignedToId } }),
    ]);
    if (!existing) throw notFound('Appointment not found');
    if (!assignee || !assignee.isActive) throw notFound('Assignee user not found or inactive');

    const updated = await this.prisma.consultationAppointment.update({
      where: { id },
      data: {
        assignedToId,
        status: 'ASSIGNED',
      },
      include: { customer: true, siteVisit: { select: { id: true, status: true } } },
    });

    const mappedUpdated = this._mapAppointment(updated);

    await this.notifications.queue({
      customerId: updated.customerId,
      audience: 'INTERNAL',
      channel: 'WHATSAPP',
      templateKey: 'internal_team_assignment',
      recipient: assignee.phone,
      entityType: 'ConsultationAppointment',
      entityId: updated.id,
      payload: {
        bookingReference: updated.bookingReference,
        specialistName: assignee.fullName,
        scheduledDate: mappedUpdated.scheduledDate,
        timeSlot: mappedUpdated.timeSlot,
        address: `${mappedUpdated.address}, ${mappedUpdated.propertyLocation}`,
        mapDirectionsUrl: mappedUpdated.mapDirectionsUrl ?? '',
      },
    });

    await this.audit.record({
      actorId,
      action: 'APPOINTMENT_ASSIGNED',
      entityType: 'ConsultationAppointment',
      entityId: updated.id,
      changes: { assignedToId },
    });

    return mappedUpdated;
  }

  async updateAppointmentStatus(
    id: string,
    input: z.infer<typeof updateAppointmentStatusSchema>,
    actorId: string,
  ): Promise<AppointmentDto> {
    const existing = await this.prisma.consultationAppointment.findUnique({
      where: { id },
      include: { customer: true },
    });
    if (!existing) throw notFound('Appointment not found');

    const updated = await this.prisma.consultationAppointment.update({
      where: { id },
      data: {
        status: input.status,
        ...(input.scheduledDate
          ? { scheduledDate: new Date(`${input.scheduledDate}T00:00:00.000Z`) }
          : {}),
        ...(input.timeSlot ? { timeSlot: input.timeSlot } : {}),
        ...(input.internalNotes !== undefined ? { internalNotes: input.internalNotes } : {}),
      },
      include: { customer: true, siteVisit: { select: { id: true, status: true } } },
    });

    if (input.status === 'CONFIRMED' || input.status === 'RESCHEDULED') {
      const templateKey =
        input.status === 'RESCHEDULED'
          ? 'appointment_rescheduling'
          : 'appointment_confirmation';
      const channel =
        updated.customer.preferredChannel === 'EMAIL' && updated.customer.email
          ? 'EMAIL'
          : 'WHATSAPP';
      const recipient =
        channel === 'EMAIL'
          ? updated.customer.email!
          : updated.customer.whatsappPhone ?? updated.customer.phone;
      const optedIn =
        channel === 'EMAIL'
          ? updated.customer.emailOptIn
          : updated.customer.whatsappOptIn;
      await this.notifications.queue({
        customerId: updated.customerId,
        audience: 'CUSTOMER',
        channel,
        templateKey,
        recipient,
        entityType: 'ConsultationAppointment',
        entityId: updated.id,
        customerOptedIn: optedIn,
        payload: {
          customerName: updated.customer.fullName,
          bookingReference: updated.bookingReference,
          scheduledDate: updated.scheduledDate.toISOString().slice(0, 10),
          timeSlot: updated.timeSlot,
          address: `${updated.address}, ${updated.propertyLocation}`,
        },
      });
    }

    await this.audit.record({
      actorId,
      action: 'APPOINTMENT_STATUS_UPDATED',
      entityType: 'ConsultationAppointment',
      entityId: updated.id,
      changes: input,
    });

    return this._mapAppointment(updated);
  }

  private _mapAppointment(a: {
    id: string;
    bookingReference: string;
    customerId: string;
    assignedToId: string | null;
    scheduledDate: Date;
    timeSlot: string;
    propertyLocation: string;
    address: string;
    propertyType: string;
    homeStage: string;
    roomCount: number;
    productInterests: string[];
    roomPhotoKeys?: string[];
    status: string;
    customerNotes: string | null;
    internalNotes: string | null;
    createdAt: Date;
    customer?: { fullName: string; phone?: string; whatsappPhone?: string | null };
    siteVisit?: { id: string; status: string } | null;
  }): AppointmentDto {
    const query = encodeURIComponent(`${a.address}, ${a.propertyLocation}`);
    return {
      id: a.id,
      bookingReference: a.bookingReference,
      customerId: a.customerId,
      customerName: a.customer?.fullName,
      customerPhone: a.customer?.phone ?? null,
      customerWhatsapp: a.customer?.whatsappPhone ?? a.customer?.phone ?? null,
      assignedToId: a.assignedToId,
      scheduledDate: a.scheduledDate.toISOString().slice(0, 10),
      timeSlot: a.timeSlot,
      propertyLocation: a.propertyLocation,
      address: a.address,
      mapDirectionsUrl: `https://www.google.com/maps/search/?api=1&query=${query}`,
      propertyType: a.propertyType,
      homeStage: a.homeStage,
      roomCount: a.roomCount,
      productInterests: a.productInterests,
      customerPhotoKeys: a.roomPhotoKeys ?? [],
      siteVisitId: a.siteVisit?.id ?? null,
      siteVisitStatus: a.siteVisit?.status ?? null,
      status: a.status,
      customerNotes: a.customerNotes,
      internalNotes: a.internalNotes,
      createdAt: a.createdAt.toISOString(),
    };
  }
}

export class InMemoryCrmStore implements CrmStore {
  public readonly team: TeamMemberDto[] = [];
  public readonly customers: CustomerDto[] = [];
  public readonly leads: LeadDto[] = [];
  public readonly appointments: AppointmentDto[] = [];
  private readonly calendarTokens = new Map<string, string>();

  constructor(
    private readonly audit: AuditService,
    private readonly notifications: NotificationGateway,
  ) {}

  async listTeam(query: {
    page: number;
    limit: number;
    role?: string;
    isActive?: boolean;
    search?: string;
  }): Promise<PaginatedResult<TeamMemberDto>> {
    const filtered = this.team.filter((m) => {
      if (query.role && m.role !== query.role) return false;
      if (query.isActive !== undefined && m.isActive !== query.isActive) return false;
      if (
        query.search &&
        !m.fullName.toLowerCase().includes(query.search.toLowerCase()) &&
        !m.email.toLowerCase().includes(query.search.toLowerCase())
      ) {
        return false;
      }
      return true;
    });
    const start = (query.page - 1) * query.limit;
    return {
      items: filtered.slice(start, start + query.limit),
      meta: buildPaginationMeta(filtered.length, query.page, query.limit),
    };
  }

  async createTeamMember(
    input: z.infer<typeof createTeamMemberSchema>,
    actorId: string,
  ): Promise<TeamMemberDto> {
    if (this.team.some((m) => m.email === input.email || m.phone === input.phone)) {
      throw new AppError(409, 'CONFLICT', 'A team member with this email or phone already exists');
    }
    const created: TeamMemberDto = {
      id: crypto.randomUUID(),
      fullName: input.fullName,
      email: input.email,
      phone: input.phone,
      role: input.role,
      isActive: true,
      lastLoginAt: null,
      createdAt: new Date().toISOString(),
    };
    this.team.unshift(created);
    await this.audit.record({
      actorId,
      action: 'TEAM_MEMBER_CREATED',
      entityType: 'User',
      entityId: created.id,
      changes: { role: created.role, email: created.email },
    });
    return created;
  }

  async updateTeamMember(
    id: string,
    input: z.infer<typeof updateTeamMemberSchema>,
    actorId: string,
  ): Promise<TeamMemberDto> {
    const idx = this.team.findIndex((m) => m.id === id);
    if (idx < 0) throw notFound('Team member not found');
    const updated: TeamMemberDto = {
      ...this.team[idx],
      ...(input.fullName !== undefined ? { fullName: input.fullName } : {}),
      ...(input.role !== undefined ? { role: input.role } : {}),
      ...(input.isActive !== undefined ? { isActive: input.isActive } : {}),
    };
    this.team[idx] = updated;
    await this.audit.record({
      actorId,
      action: 'TEAM_MEMBER_UPDATED',
      entityType: 'User',
      entityId: id,
      changes: input,
    });
    return updated;
  }

  async listCustomers(query: {
    page: number;
    limit: number;
    search?: string;
  }): Promise<PaginatedResult<CustomerDto>> {
    const filtered = this.customers.filter((c) => {
      if (!query.search) return true;
      const s = query.search.toLowerCase();
      return (
        c.fullName.toLowerCase().includes(s) ||
        c.phone.includes(s) ||
        (c.city?.toLowerCase().includes(s) ?? false)
      );
    });
    const start = (query.page - 1) * query.limit;
    return {
      items: filtered.slice(start, start + query.limit),
      meta: buildPaginationMeta(filtered.length, query.page, query.limit),
    };
  }

  async getCustomer(id: string): Promise<CustomerDto> {
    const c = this.customers.find((item) => item.id === id);
    if (!c) throw notFound('Customer not found');
    return c;
  }

  async createCustomer(
    input: z.infer<typeof createCustomerSchema>,
    actorId: string,
  ): Promise<CustomerDto> {
    if (this.customers.some((c) => c.phone === input.phone)) {
      throw new AppError(409, 'CONFLICT', 'Customer with this phone number already exists');
    }
    const consented = Boolean(input.whatsappOptIn || input.emailOptIn);
    const created: CustomerDto = {
      id: crypto.randomUUID(),
      fullName: input.fullName,
      phone: input.phone,
      whatsappPhone: input.whatsappPhone ?? null,
      email: input.email ?? null,
      addressLine1: input.addressLine1 ?? null,
      city: input.city ?? null,
      pincode: input.pincode ?? null,
      notes: input.notes ?? null,
      whatsappOptIn: input.whatsappOptIn ?? false,
      emailOptIn: input.emailOptIn ?? false,
      preferredChannel: input.preferredChannel ?? 'WHATSAPP',
      consentAcceptedAt: consented ? new Date().toISOString() : null,
      mapDirectionsUrl: buildGoogleMapsDirectionsUrl([
        input.addressLine1,
        input.city,
        input.pincode,
      ]),
      createdAt: new Date().toISOString(),
    };
    this.customers.unshift(created);
    await this.audit.record({
      actorId,
      action: 'CUSTOMER_CREATED',
      entityType: 'Customer',
      entityId: created.id,
    });
    return created;
  }

  async updateCustomer(
    id: string,
    input: z.infer<typeof updateCustomerSchema>,
    actorId: string,
  ): Promise<CustomerDto> {
    const idx = this.customers.findIndex((c) => c.id === id);
    if (idx < 0) throw notFound('Customer not found');
    const merged = { ...this.customers[idx], ...input };
    const updated: CustomerDto = {
      ...merged,
      mapDirectionsUrl: buildGoogleMapsDirectionsUrl([
        merged.addressLine1,
        merged.city,
        merged.pincode,
      ]),
    };
    this.customers[idx] = updated;
    await this.audit.record({
      actorId,
      action: 'CUSTOMER_UPDATED',
      entityType: 'Customer',
      entityId: id,
      changes: input,
    });
    return updated;
  }

  async updateCustomerPreferences(
    id: string,
    input: z.infer<typeof updateCustomerPreferencesSchema>,
    actorId: string,
  ): Promise<CustomerDto> {
    const idx = this.customers.findIndex((c) => c.id === id);
    if (idx < 0) throw notFound('Customer not found');
    const current = this.customers[idx];
    const hasOptIn = input.whatsappOptIn || input.emailOptIn;
    const updated: CustomerDto = {
      ...current,
      whatsappOptIn: input.whatsappOptIn,
      emailOptIn: input.emailOptIn,
      preferredChannel: input.preferredChannel,
      consentAcceptedAt:
        hasOptIn && current.consentAcceptedAt == null
          ? new Date().toISOString()
          : current.consentAcceptedAt,
    };
    this.customers[idx] = updated;
    await this.audit.record({
      actorId,
      action: 'CUSTOMER_PREFERENCES_UPDATED',
      entityType: 'Customer',
      entityId: id,
      changes: input,
    });
    return updated;
  }

  async getOrRotateCalendarFeedToken(userId: string): Promise<string> {
    const member = this.team.find((m) => m.id === userId && m.isActive);
    if (!member) throw notFound('Team member not found');
    for (const [token, uid] of this.calendarTokens.entries()) {
      if (uid === userId) return token;
    }
    const token = crypto.randomBytes(24).toString('hex');
    this.calendarTokens.set(token, userId);
    return token;
  }

  async findCalendarFeedByToken(token: string) {
    const userId = this.calendarTokens.get(token);
    if (!userId) return null;
    const user = this.team.find((m) => m.id === userId && m.isActive);
    if (!user) return null;
    const isField = user.role === 'TEAM_MEMBER' || user.role === 'SURVEYOR';
    const appts = this.appointments.filter((a) => {
      if (a.status === 'CANCELLED') return false;
      if (isField && a.assignedToId !== user.id) return false;
      return true;
    });
    return { user, appointments: appts };
  }

  async listLeads(query: {
    page: number;
    limit: number;
    status?: string;
    source?: string;
    assignedToId?: string;
    search?: string;
    sortBy?: string;
    sortOrder?: 'asc' | 'desc';
  }): Promise<PaginatedResult<LeadDto>> {
    const filtered = this.leads.filter((l) => {
      if (query.status && l.status !== query.status) return false;
      if (query.source && l.source !== query.source) return false;
      if (query.assignedToId && l.assignedToId !== query.assignedToId) return false;
      if (
        query.search &&
        !(l.customerName?.toLowerCase().includes(query.search.toLowerCase()) ?? false)
      ) {
        return false;
      }
      return true;
    });

    const dir = query.sortOrder === 'asc' ? 1 : -1;
    filtered.sort((a, b) => {
      if (query.sortBy === 'estimatedBudgetMinor') {
        return ((a.estimatedBudgetMinor ?? 0) - (b.estimatedBudgetMinor ?? 0)) * dir;
      }
      if (query.sortBy === 'status') {
        return a.status.localeCompare(b.status) * dir;
      }
      return a.createdAt.localeCompare(b.createdAt) * dir;
    });

    const start = (query.page - 1) * query.limit;
    return {
      items: filtered.slice(start, start + query.limit),
      meta: buildPaginationMeta(filtered.length, query.page, query.limit),
    };
  }

  async getLeadDetail(id: string): Promise<LeadDetailDto> {
    const lead = this.leads.find((l) => l.id === id);
    if (!lead) throw notFound('Lead not found');
    const customer = await this.getCustomer(lead.customerId);
    const appointments = this.appointments.filter((a) => a.customerId === customer.id);
    return {
      ...lead,
      customer,
      appointments,
      quotationCount: 0,
      orderCount: 0,
    };
  }

  async getTeamWorkload(id: string): Promise<TeamWorkloadDto> {
    const member = this.team.find((m) => m.id === id);
    if (!member) throw notFound('Team member not found');
    return {
      member,
      appointments: this.appointments.filter((a) => a.assignedToId === id),
    };
  }

  async createLead(
    input: z.infer<typeof createLeadSchema>,
    actorId: string,
  ): Promise<LeadDto> {
    const customer = await this.getCustomer(input.customerId);
    const created: LeadDto = {
      id: crypto.randomUUID(),
      customerId: customer.id,
      customerName: customer.fullName,
      source: input.source,
      status: 'NEW',
      assignedToId: input.assignedToId ?? null,
      estimatedBudgetMinor: input.estimatedBudgetMinor ?? null,
      notes: input.notes ?? null,
      lostReason: null,
      createdAt: new Date().toISOString(),
    };
    this.leads.unshift(created);
    await this.notifications.queue({
      customerId: customer.id,
      audience: 'INTERNAL',
      channel: 'WHATSAPP',
      templateKey: 'internal_new_lead',
      recipient: process.env.OPS_ALERT_WHATSAPP?.trim() || 'ops-team@nikkoo.internal',
      entityType: 'Lead',
      entityId: created.id,
      payload: {
        customerName: customer.fullName,
        propertyLocation: customer.city ?? '-',
        source: created.source,
        productInterests: '-',
      },
    });
    await this.audit.record({
      actorId,
      action: 'LEAD_CREATED',
      entityType: 'Lead',
      entityId: created.id,
    });
    return created;
  }

  async updateLead(
    id: string,
    input: z.infer<typeof updateLeadSchema>,
    actorId: string,
  ): Promise<LeadDto> {
    const idx = this.leads.findIndex((l) => l.id === id);
    if (idx < 0) throw notFound('Lead not found');
    const updated = { ...this.leads[idx], ...input };
    this.leads[idx] = updated;
    await this.audit.record({
      actorId,
      action: 'LEAD_UPDATED',
      entityType: 'Lead',
      entityId: id,
      changes: input,
    });
    return updated;
  }

  async listAppointments(query: {
    page: number;
    limit: number;
    status?: string;
    assignedToId?: string;
    dateFrom?: string;
    dateTo?: string;
  }): Promise<PaginatedResult<AppointmentDto>> {
    const filtered = this.appointments.filter((a) => {
      if (query.status && a.status !== query.status) return false;
      if (query.assignedToId && a.assignedToId !== query.assignedToId) return false;
      if (query.dateFrom && a.scheduledDate < query.dateFrom) return false;
      if (query.dateTo && a.scheduledDate > query.dateTo) return false;
      return true;
    });
    const start = (query.page - 1) * query.limit;
    return {
      items: filtered.slice(start, start + query.limit),
      meta: buildPaginationMeta(filtered.length, query.page, query.limit),
    };
  }

  async getAppointment(id: string): Promise<AppointmentDto> {
    const found = this.appointments.find((a) => a.id === id);
    if (!found) throw notFound('Appointment not found');
    return found;
  }

  async assignAppointment(
    id: string,
    assignedToId: string,
    actorId: string,
  ): Promise<AppointmentDto> {
    const idx = this.appointments.findIndex((a) => a.id === id);
    if (idx < 0) throw notFound('Appointment not found');
    const assignee = this.team.find((m) => m.id === assignedToId && m.isActive);
    if (!assignee) throw notFound('Assignee user not found or inactive');

    const updated: AppointmentDto = {
      ...this.appointments[idx],
      assignedToId,
      status: 'ASSIGNED',
    };
    const mapDirectionsUrl =
      updated.mapDirectionsUrl ??
      buildGoogleMapsDirectionsUrl([updated.address, updated.propertyLocation]) ??
      undefined;
    updated.mapDirectionsUrl = mapDirectionsUrl;
    this.appointments[idx] = updated;

    await this.notifications.queue({
      customerId: updated.customerId,
      audience: 'INTERNAL',
      channel: 'WHATSAPP',
      templateKey: 'internal_team_assignment',
      recipient: assignee.phone,
      entityType: 'ConsultationAppointment',
      entityId: updated.id,
      payload: {
        bookingReference: updated.bookingReference,
        specialistName: assignee.fullName,
        scheduledDate: updated.scheduledDate,
        timeSlot: updated.timeSlot,
        address: `${updated.address}, ${updated.propertyLocation}`,
        mapDirectionsUrl: mapDirectionsUrl ?? '',
      },
    });
    await this.audit.record({
      actorId,
      action: 'APPOINTMENT_ASSIGNED',
      entityType: 'ConsultationAppointment',
      entityId: id,
      changes: { assignedToId },
    });
    return updated;
  }

  async updateAppointmentStatus(
    id: string,
    input: z.infer<typeof updateAppointmentStatusSchema>,
    actorId: string,
  ): Promise<AppointmentDto> {
    const idx = this.appointments.findIndex((a) => a.id === id);
    if (idx < 0) throw notFound('Appointment not found');
    const updated: AppointmentDto = {
      ...this.appointments[idx],
      status: input.status,
      ...(input.scheduledDate ? { scheduledDate: input.scheduledDate } : {}),
      ...(input.timeSlot ? { timeSlot: input.timeSlot } : {}),
      ...(input.internalNotes !== undefined ? { internalNotes: input.internalNotes } : {}),
    };
    this.appointments[idx] = updated;

    if (input.status === 'CONFIRMED' || input.status === 'RESCHEDULED') {
      const cust = this.customers.find((c) => c.id === updated.customerId);
      const templateKey =
        input.status === 'RESCHEDULED'
          ? 'appointment_rescheduling'
          : 'appointment_confirmation';
      const channel =
        cust?.preferredChannel === 'EMAIL' && cust.email ? 'EMAIL' : 'WHATSAPP';
      const recipient =
        channel === 'EMAIL'
          ? cust!.email!
          : updated.customerWhatsapp ?? cust?.whatsappPhone ?? cust?.phone ?? '+919800000000';
      const optedIn = cust
        ? channel === 'EMAIL'
          ? cust.emailOptIn
          : cust.whatsappOptIn
        : undefined;

      await this.notifications.queue({
        customerId: updated.customerId,
        audience: 'CUSTOMER',
        channel,
        templateKey,
        recipient,
        entityType: 'ConsultationAppointment',
        entityId: updated.id,
        customerOptedIn: optedIn,
        payload: {
          customerName: cust?.fullName ?? updated.customerName ?? 'Customer',
          bookingReference: updated.bookingReference,
          scheduledDate: updated.scheduledDate,
          timeSlot: updated.timeSlot,
          address: `${updated.address}, ${updated.propertyLocation}`,
        },
      });
    }

    await this.audit.record({
      actorId,
      action: 'APPOINTMENT_STATUS_UPDATED',
      entityType: 'ConsultationAppointment',
      entityId: id,
      changes: input,
    });
    return updated;
  }
}
