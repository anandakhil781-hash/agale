import crypto from 'node:crypto';
import type { Prisma, PrismaClient } from '@prisma/client';
import type { z } from 'zod';
import type { AuditLogRecord, AuditService } from './audit.service.js';
import type {
  NotificationGateway,
  NotificationRecord,
} from './notification.service.js';
import { AppError, badRequest, notFound } from '../utils/app-error.js';
import { buildPaginationMeta, type PaginationMeta } from '../utils/pagination.js';
import { calculateQuotationTotals, decimalToMinor } from '../utils/money.js';
import {
  convertToMm,
  type createFabricSelectionSchema,
  type createMeasurementSchema,
  type createQuotationSchema,
  type createSiteVisitSchema,
  type MeasurementUnitValue,
  type recordPaymentSchema,
  type reviseQuotationSchema,
  type submitSiteVisitSchema,
  type updateFabricSelectionSchema,
  type updateMeasurementSchema,
  type updateOrderStatusSchema,
  type updateQuotationSchema,
  type updateQuotationStatusSchema,
  type updateSiteVisitSchema,
} from '../modules/site-visits/operations.schemas.js';

const ISSUED_QUOTATION_STATUSES = new Set(['SENT', 'VIEWED', 'APPROVED', 'REJECTED']);

function resolveChargeMinor(minor?: number, decimal?: string | number): number {
  if (decimal !== undefined) return decimalToMinor(decimal);
  return minor ?? 0;
}

function resolveGstPercent(gstRatePercent?: number, taxRatePercent?: number): number {
  return gstRatePercent ?? taxRatePercent ?? 18;
}

function resolveValidUntilDate(validUntil?: string | null, validDays = 15): Date | null {
  if (validUntil === null) return null;
  if (validUntil) return new Date(`${validUntil}T00:00:00.000Z`);
  return new Date(Date.now() + validDays * 24 * 60 * 60 * 1000);
}

function buildShareMessage(q: {
  quoteNumber: string;
  version: number;
  totalMinor: number;
  validUntil: string | null;
}, customMessage?: string): string {
  if (customMessage && customMessage.trim().length > 0) return customMessage.trim();
  const inr = (q.totalMinor / 100).toFixed(2);
  const validity = q.validUntil ? ` Valid until ${q.validUntil}.` : '';
  return `Namaste from Nikkoo Curtains! Here is your quotation ${q.quoteNumber} (v${q.version}) for INR ${inr} (incl. GST).${validity} Please reply to confirm or request revisions.`;
}

function normalizeDimensions(input: {
  unit?: MeasurementUnitValue;
  widthValue?: number;
  heightValue?: number;
  widthMm?: number;
  heightMm?: number;
}) {
  const unit = input.unit ?? 'MM';
  const widthValue = input.widthValue ?? input.widthMm ?? 0;
  const heightValue = input.heightValue ?? input.heightMm ?? 0;
  const widthMm = input.widthMm ?? convertToMm(widthValue, unit);
  const heightMm = input.heightMm ?? convertToMm(heightValue, unit);
  return { unit, widthValue, heightValue, widthMm, heightMm };
}

export interface SiteVisitDto {
  id: string;
  appointmentId: string;
  surveyorId: string;
  status: string;
  arrivedAt: string | null;
  completedAt: string | null;
  customerPreferences: string | null;
  budgetExpectation: string | null;
  summaryNotes: string | null;
  sitePhotoKeys: string[];
  visitedAt: string;
  measurementCount: number;
  fabricSelectionCount: number;
}

export interface MeasurementDto {
  id: string;
  siteVisitId: string;
  roomName: string;
  windowLabel: string;
  productRequirement: string;
  widthValue: number;
  heightValue: number;
  unit: string;
  widthMm: number;
  heightMm: number;
  mountType: string;
  preferredProductId: string | null;
  preferredVariantId: string | null;
  motorized: boolean;
  fullnessRatio: number | null;
  notes: string | null;
  photoKeys: string[];
}

export interface FabricSelectionDto {
  id: string;
  siteVisitId: string;
  measurementId: string | null;
  productId: string | null;
  productVariantId: string | null;
  roomName: string;
  fabricName: string | null;
  colourPreference: string | null;
  finishPreference: string | null;
  liningType: string;
  trackOrRodType: string | null;
  pleatStyle: string | null;
  notes: string | null;
}

export interface QuotationItemDto {
  id: string;
  measurementId: string | null;
  productVariantId: string | null;
  productName: string | null;
  fabricSelectionNote: string | null;
  roomName: string | null;
  windowLabel: string | null;
  description: string;
  quantity: number;
  widthMm: number | null;
  heightMm: number | null;
  unitPriceMinor: number;
  lineTotalMinor: number;
}

export interface QuotationDto {
  id: string;
  quotationGroupId: string;
  parentQuotationId: string | null;
  revisionReason: string | null;
  quoteNumber: string;
  version: number;
  customerId: string;
  siteVisitId: string | null;
  status: string;
  subtotalMinor: number;
  installationChargeMinor: number;
  additionalChargeMinor: number;
  discountMinor: number;
  taxableValueMinor: number;
  gstRatePercent: number;
  taxMinor: number;
  totalMinor: number;
  validUntil: string | null;
  termsAndConditions: string | null;
  sharedAt: string | null;
  sharedChannel: string | null;
  notes: string | null;
  items: QuotationItemDto[];
  createdAt: string;
}

export interface QuotationShareResultDto {
  quotation: QuotationDto;
  channel: 'WHATSAPP' | 'EMAIL';
  recipient: string;
  whatsappUrl: string;
  mailtoUrl: string;
  pdfPath: string;
}

export interface OrderDto {
  id: string;
  orderNumber: string;
  quotationId: string;
  customerId: string;
  installerId: string | null;
  status: string;
  totalMinor: number;
  paidMinor: number;
  remainingBalanceMinor: number;
  installationDate: string | null;
  installedAt: string | null;
  handoverAt: string | null;
  handoverReceivedBy: string | null;
  handoverNotes: string | null;
  notes: string | null;
  createdAt: string;
}

export interface PaymentRecordDto {
  id: string;
  orderId: string;
  amountMinor: number;
  method: string;
  reference: string | null;
  paidAt: string;
}

export interface OperationsStore {
  listSiteVisits(query: {
    page: number;
    limit: number;
    status?: string;
    surveyorId?: string;
  }): Promise<{ items: SiteVisitDto[]; meta: PaginationMeta }>;
  createSiteVisit(
    input: z.infer<typeof createSiteVisitSchema>,
    surveyorId: string,
  ): Promise<SiteVisitDto>;
  getSiteVisit(id: string): Promise<SiteVisitDto>;
  findSiteVisitByAppointmentId(appointmentId: string): Promise<SiteVisitDto | null>;
  updateSiteVisit(
    id: string,
    input: z.infer<typeof updateSiteVisitSchema>,
    actorId: string,
  ): Promise<SiteVisitDto>;
  addSiteVisitPhotos(
    id: string,
    photoKeys: string[],
    actorId: string,
  ): Promise<SiteVisitDto>;
  submitSiteVisit(
    id: string,
    input: z.infer<typeof submitSiteVisitSchema>,
    actorId: string,
  ): Promise<SiteVisitDto>;

  listMeasurements(query: {
    siteVisitId?: string;
    page: number;
    limit: number;
  }): Promise<{ items: MeasurementDto[]; meta: PaginationMeta }>;
  getMeasurement(id: string): Promise<MeasurementDto>;
  createMeasurement(
    input: z.infer<typeof createMeasurementSchema>,
    actorId: string,
  ): Promise<MeasurementDto>;
  updateMeasurement(
    id: string,
    input: z.infer<typeof updateMeasurementSchema>,
    actorId: string,
  ): Promise<MeasurementDto>;
  deleteMeasurement(id: string, actorId: string): Promise<void>;

  listFabricSelections(query: {
    siteVisitId?: string;
    page: number;
    limit: number;
  }): Promise<{ items: FabricSelectionDto[]; meta: PaginationMeta }>;
  getFabricSelection(id: string): Promise<FabricSelectionDto>;
  createFabricSelection(
    input: z.infer<typeof createFabricSelectionSchema>,
    actorId: string,
  ): Promise<FabricSelectionDto>;
  updateFabricSelection(
    id: string,
    input: z.infer<typeof updateFabricSelectionSchema>,
    actorId: string,
  ): Promise<FabricSelectionDto>;
  deleteFabricSelection(id: string, actorId: string): Promise<void>;

  listQuotations(query: {
    page: number;
    limit: number;
    status?: string;
    customerId?: string;
    search?: string;
  }): Promise<{ items: QuotationDto[]; meta: PaginationMeta }>;
  createQuotation(
    input: z.infer<typeof createQuotationSchema>,
    actorId: string,
  ): Promise<QuotationDto>;
  getQuotation(id: string): Promise<QuotationDto>;
  updateQuotation(
    id: string,
    input: z.infer<typeof updateQuotationSchema>,
    actorId: string,
  ): Promise<QuotationDto>;
  reviseQuotation(
    id: string,
    input: z.infer<typeof reviseQuotationSchema>,
    actorId: string,
  ): Promise<QuotationDto>;
  listQuotationRevisions(id: string): Promise<QuotationDto[]>;
  shareQuotation(params: {
    id: string;
    channel: 'WHATSAPP' | 'EMAIL';
    customer: {
      fullName: string;
      phone?: string | null;
      whatsappPhone?: string | null;
      email?: string | null;
    };
    recipient?: string;
    message?: string;
    actorId: string;
  }): Promise<QuotationShareResultDto>;
  updateQuotationStatus(
    id: string,
    input: z.infer<typeof updateQuotationStatusSchema>,
    actorId: string,
  ): Promise<QuotationDto>;

  listOrders(query: {
    page: number;
    limit: number;
    status?: string;
    installerId?: string;
    customerId?: string;
  }): Promise<{ items: OrderDto[]; meta: PaginationMeta }>;
  getOrder(id: string): Promise<OrderDto>;
  listOrderPayments(orderId: string): Promise<PaymentRecordDto[]>;
  createOrderFromQuotation(quotationId: string, actorId: string): Promise<OrderDto>;
  updateOrderStatus(
    id: string,
    input: z.infer<typeof updateOrderStatusSchema>,
    actorId: string,
  ): Promise<OrderDto>;
  recordPayment(
    orderId: string,
    input: z.infer<typeof recordPaymentSchema>,
    actorId: string,
  ): Promise<{ payment: PaymentRecordDto; order: OrderDto }>;

  listNotifications(query: {
    page: number;
    limit: number;
    channel?: string;
    audience?: string;
    status?: string;
    entityType?: string;
  }): Promise<{ items: NotificationRecord[]; meta: PaginationMeta }>;

  runReminderSweep(params: {
    reminderWindowHours: number;
    actorId: string;
    appointments?: Array<{
      id: string;
      bookingReference: string;
      customerId: string;
      customerName?: string;
      customerPhone?: string | null;
      customerWhatsapp?: string | null;
      assignedToId: string | null;
      scheduledDate: string;
      timeSlot: string;
      address: string;
      propertyLocation: string;
      status: string;
    }>;
    customersById?: Map<
      string,
      {
        fullName: string;
        phone: string;
        whatsappPhone: string | null;
        email: string | null;
        whatsappOptIn?: boolean;
        emailOptIn?: boolean;
        preferredChannel?: 'WHATSAPP' | 'EMAIL';
      }
    >;
  }): Promise<{ queuedCount: number }>;

  listAuditLogs(query: {
    page: number;
    limit: number;
    entityType?: string;
    actorId?: string;
    action?: string;
  }): Promise<{ items: AuditLogRecord[]; meta: PaginationMeta }>;
}

export class PrismaOperationsStore implements OperationsStore {
  constructor(
    private readonly prisma: PrismaClient,
    private readonly audit: AuditService,
    private readonly notifications: NotificationGateway,
  ) {}

  async listSiteVisits(query: {
    page: number;
    limit: number;
    status?: string;
    surveyorId?: string;
  }) {
    const where = {
      ...(query.status ? { status: query.status as never } : {}),
      ...(query.surveyorId ? { surveyorId: query.surveyorId } : {}),
    };
    const [total, rows] = await Promise.all([
      this.prisma.siteVisit.count({ where }),
      this.prisma.siteVisit.findMany({
        where,
        include: { _count: { select: { measurements: true, fabricSelections: true } } },
        orderBy: { visitedAt: 'desc' },
        skip: (query.page - 1) * query.limit,
        take: query.limit,
      }),
    ]);

    return {
      items: rows.map((v) => ({
        id: v.id,
        appointmentId: v.appointmentId,
        surveyorId: v.surveyorId,
        status: v.status,
        arrivedAt: v.arrivedAt?.toISOString() ?? null,
        completedAt: v.completedAt?.toISOString() ?? null,
        customerPreferences: v.customerPreferences,
        budgetExpectation: v.budgetExpectation,
        summaryNotes: v.summaryNotes,
        sitePhotoKeys: v.sitePhotoKeys,
        visitedAt: v.visitedAt.toISOString(),
        measurementCount: v._count.measurements,
        fabricSelectionCount: v._count.fabricSelections,
      })),
      meta: buildPaginationMeta(total, query.page, query.limit),
    };
  }

  async createSiteVisit(
    input: z.infer<typeof createSiteVisitSchema>,
    surveyorId: string,
  ): Promise<SiteVisitDto> {
    const appt = await this.prisma.consultationAppointment.findUnique({
      where: { id: input.appointmentId },
    });
    if (!appt) throw notFound('Appointment not found');

    const existing = await this.prisma.siteVisit.findUnique({
      where: { appointmentId: input.appointmentId },
    });
    if (existing) {
      throw new AppError(409, 'CONFLICT', 'Site visit already exists for this appointment');
    }

    const arrivedAt = input.markArrived ? new Date() : null;
    const created = await this.prisma.siteVisit.create({
      data: {
        appointmentId: input.appointmentId,
        surveyorId,
        arrivedAt,
        customerPreferences: input.customerPreferences ?? null,
        budgetExpectation: input.budgetExpectation ?? null,
        summaryNotes: input.summaryNotes ?? null,
      },
    });
    await this.audit.record({
      actorId: surveyorId,
      action: 'SITE_VISIT_CREATED',
      entityType: 'SiteVisit',
      entityId: created.id,
    });
    return {
      id: created.id,
      appointmentId: created.appointmentId,
      surveyorId: created.surveyorId,
      status: created.status,
      arrivedAt: created.arrivedAt?.toISOString() ?? null,
      completedAt: null,
      customerPreferences: created.customerPreferences,
      budgetExpectation: created.budgetExpectation,
      summaryNotes: created.summaryNotes,
      sitePhotoKeys: created.sitePhotoKeys,
      visitedAt: created.visitedAt.toISOString(),
      measurementCount: 0,
      fabricSelectionCount: 0,
    };
  }

  async getSiteVisit(id: string): Promise<SiteVisitDto> {
    const v = await this.prisma.siteVisit.findUnique({
      where: { id },
      include: { _count: { select: { measurements: true, fabricSelections: true } } },
    });
    if (!v) throw notFound('Site visit not found');
    return {
      id: v.id,
      appointmentId: v.appointmentId,
      surveyorId: v.surveyorId,
      status: v.status,
      arrivedAt: v.arrivedAt?.toISOString() ?? null,
      completedAt: v.completedAt?.toISOString() ?? null,
      customerPreferences: v.customerPreferences,
      budgetExpectation: v.budgetExpectation,
      summaryNotes: v.summaryNotes,
      sitePhotoKeys: v.sitePhotoKeys,
      visitedAt: v.visitedAt.toISOString(),
      measurementCount: v._count.measurements,
      fabricSelectionCount: v._count.fabricSelections,
    };
  }

  async findSiteVisitByAppointmentId(appointmentId: string): Promise<SiteVisitDto | null> {
    const v = await this.prisma.siteVisit.findUnique({
      where: { appointmentId },
      include: { _count: { select: { measurements: true, fabricSelections: true } } },
    });
    if (!v) return null;
    return {
      id: v.id,
      appointmentId: v.appointmentId,
      surveyorId: v.surveyorId,
      status: v.status,
      arrivedAt: v.arrivedAt?.toISOString() ?? null,
      completedAt: v.completedAt?.toISOString() ?? null,
      customerPreferences: v.customerPreferences,
      budgetExpectation: v.budgetExpectation,
      summaryNotes: v.summaryNotes,
      sitePhotoKeys: v.sitePhotoKeys,
      visitedAt: v.visitedAt.toISOString(),
      measurementCount: v._count.measurements,
      fabricSelectionCount: v._count.fabricSelections,
    };
  }

  async updateSiteVisit(
    id: string,
    input: z.infer<typeof updateSiteVisitSchema>,
    actorId: string,
  ): Promise<SiteVisitDto> {
    const existing = await this.prisma.siteVisit.findUnique({ where: { id } });
    if (!existing) throw notFound('Site visit not found');

    const updated = await this.prisma.siteVisit.update({
      where: { id },
      data: {
        ...(input.markArrived && !existing.arrivedAt ? { arrivedAt: new Date() } : {}),
        ...(input.customerPreferences !== undefined
          ? { customerPreferences: input.customerPreferences }
          : {}),
        ...(input.budgetExpectation !== undefined
          ? { budgetExpectation: input.budgetExpectation }
          : {}),
        ...(input.summaryNotes !== undefined ? { summaryNotes: input.summaryNotes } : {}),
      },
      include: { _count: { select: { measurements: true, fabricSelections: true } } },
    });

    await this.audit.record({
      actorId,
      action: 'SITE_VISIT_UPDATED',
      entityType: 'SiteVisit',
      entityId: id,
    });

    return {
      id: updated.id,
      appointmentId: updated.appointmentId,
      surveyorId: updated.surveyorId,
      status: updated.status,
      arrivedAt: updated.arrivedAt?.toISOString() ?? null,
      completedAt: updated.completedAt?.toISOString() ?? null,
      customerPreferences: updated.customerPreferences,
      budgetExpectation: updated.budgetExpectation,
      summaryNotes: updated.summaryNotes,
      sitePhotoKeys: updated.sitePhotoKeys,
      visitedAt: updated.visitedAt.toISOString(),
      measurementCount: updated._count.measurements,
      fabricSelectionCount: updated._count.fabricSelections,
    };
  }

  async addSiteVisitPhotos(
    id: string,
    photoKeys: string[],
    actorId: string,
  ): Promise<SiteVisitDto> {
    const existing = await this.prisma.siteVisit.findUnique({ where: { id } });
    if (!existing) throw notFound('Site visit not found');

    const updated = await this.prisma.siteVisit.update({
      where: { id },
      data: { sitePhotoKeys: [...existing.sitePhotoKeys, ...photoKeys].slice(0, 15) },
      include: { _count: { select: { measurements: true, fabricSelections: true } } },
    });

    await this.audit.record({
      actorId,
      action: 'SITE_VISIT_PHOTOS_ADDED',
      entityType: 'SiteVisit',
      entityId: id,
      changes: { count: photoKeys.length },
    });

    return {
      id: updated.id,
      appointmentId: updated.appointmentId,
      surveyorId: updated.surveyorId,
      status: updated.status,
      arrivedAt: updated.arrivedAt?.toISOString() ?? null,
      completedAt: updated.completedAt?.toISOString() ?? null,
      customerPreferences: updated.customerPreferences,
      budgetExpectation: updated.budgetExpectation,
      summaryNotes: updated.summaryNotes,
      sitePhotoKeys: updated.sitePhotoKeys,
      visitedAt: updated.visitedAt.toISOString(),
      measurementCount: updated._count.measurements,
      fabricSelectionCount: updated._count.fabricSelections,
    };
  }

  async submitSiteVisit(
    id: string,
    input: z.infer<typeof submitSiteVisitSchema>,
    actorId: string,
  ): Promise<SiteVisitDto> {
    const visit = await this.prisma.siteVisit.findUnique({
      where: { id },
      include: { appointment: true },
    });
    if (!visit) throw notFound('Site visit not found');

    const updated = await this.prisma.$transaction(async (tx) => {
      const v = await tx.siteVisit.update({
        where: { id },
        data: {
          status: 'SUBMITTED',
          completedAt: new Date(),
          ...(visit.arrivedAt ? {} : { arrivedAt: new Date() }),
          ...(input.customerPreferences !== undefined
            ? { customerPreferences: input.customerPreferences }
            : {}),
          ...(input.budgetExpectation !== undefined
            ? { budgetExpectation: input.budgetExpectation }
            : {}),
          ...(input.summaryNotes !== undefined ? { summaryNotes: input.summaryNotes } : {}),
        },
        include: { _count: { select: { measurements: true, fabricSelections: true } } },
      });

      await tx.consultationAppointment.update({
        where: { id: visit.appointmentId },
        data: { status: 'COMPLETED' },
      });

      if (visit.appointment.leadId) {
        await tx.lead.update({
          where: { id: visit.appointment.leadId },
          data: { status: 'VISITED' },
        });
      }
      return v;
    });

    await this.audit.record({
      actorId,
      action: 'SITE_VISIT_SUBMITTED',
      entityType: 'SiteVisit',
      entityId: id,
    });

    return {
      id: updated.id,
      appointmentId: updated.appointmentId,
      surveyorId: updated.surveyorId,
      status: updated.status,
      arrivedAt: updated.arrivedAt?.toISOString() ?? null,
      completedAt: updated.completedAt?.toISOString() ?? null,
      customerPreferences: updated.customerPreferences,
      budgetExpectation: updated.budgetExpectation,
      summaryNotes: updated.summaryNotes,
      sitePhotoKeys: updated.sitePhotoKeys,
      visitedAt: updated.visitedAt.toISOString(),
      measurementCount: updated._count.measurements,
      fabricSelectionCount: updated._count.fabricSelections,
    };
  }

  async listMeasurements(query: { siteVisitId?: string; page: number; limit: number }) {
    const where = query.siteVisitId ? { siteVisitId: query.siteVisitId } : {};
    const [total, rows] = await Promise.all([
      this.prisma.roomMeasurement.count({ where }),
      this.prisma.roomMeasurement.findMany({
        where,
        orderBy: { createdAt: 'asc' },
        skip: (query.page - 1) * query.limit,
        take: query.limit,
      }),
    ]);
    return {
      items: rows.map((m) => ({
        id: m.id,
        siteVisitId: m.siteVisitId,
        roomName: m.roomName,
        windowLabel: m.windowLabel,
        productRequirement: m.productRequirement,
        widthValue: m.widthValue,
        heightValue: m.heightValue,
        unit: m.unit,
        widthMm: m.widthMm,
        heightMm: m.heightMm,
        mountType: m.mountType,
        preferredProductId: m.preferredProductId,
        preferredVariantId: m.preferredVariantId,
        motorized: m.motorized,
        fullnessRatio: m.fullnessRatio,
        notes: m.notes,
        photoKeys: m.photoKeys,
      })),
      meta: buildPaginationMeta(total, query.page, query.limit),
    };
  }

  async getMeasurement(id: string): Promise<MeasurementDto> {
    const m = await this.prisma.roomMeasurement.findUnique({ where: { id } });
    if (!m) throw notFound('Measurement not found');
    return {
      id: m.id,
      siteVisitId: m.siteVisitId,
      roomName: m.roomName,
      windowLabel: m.windowLabel,
      productRequirement: m.productRequirement,
      widthValue: m.widthValue,
      heightValue: m.heightValue,
      unit: m.unit,
      widthMm: m.widthMm,
      heightMm: m.heightMm,
      mountType: m.mountType,
      preferredProductId: m.preferredProductId,
      preferredVariantId: m.preferredVariantId,
      motorized: m.motorized,
      fullnessRatio: m.fullnessRatio,
      notes: m.notes,
      photoKeys: m.photoKeys,
    };
  }

  async createMeasurement(input: z.infer<typeof createMeasurementSchema>, actorId: string) {
    const visit = await this.prisma.siteVisit.findUnique({ where: { id: input.siteVisitId } });
    if (!visit) throw notFound('Site visit not found');

    const dims = normalizeDimensions(input);
    const m = await this.prisma.roomMeasurement.create({
      data: {
        siteVisitId: input.siteVisitId,
        roomName: input.roomName,
        windowLabel: input.windowLabel,
        productRequirement: input.productRequirement,
        widthValue: dims.widthValue,
        heightValue: dims.heightValue,
        unit: dims.unit,
        widthMm: dims.widthMm,
        heightMm: dims.heightMm,
        mountType: input.mountType,
        preferredProductId: input.preferredProductId ?? null,
        preferredVariantId: input.preferredVariantId ?? null,
        motorized: input.motorized,
        fullnessRatio: input.fullnessRatio ?? null,
        notes: input.notes ?? null,
        photoKeys: input.photoKeys,
      },
    });
    await this.audit.record({
      actorId,
      action: 'MEASUREMENT_CREATED',
      entityType: 'RoomMeasurement',
      entityId: m.id,
    });
    return this.getMeasurement(m.id);
  }

  async updateMeasurement(
    id: string,
    input: z.infer<typeof updateMeasurementSchema>,
    actorId: string,
  ) {
    const existing = await this.prisma.roomMeasurement.findUnique({ where: { id } });
    if (!existing) throw notFound('Measurement not found');

    const unit = input.unit ?? (existing.unit as MeasurementUnitValue);
    const widthValue = input.widthValue ?? existing.widthValue;
    const heightValue = input.heightValue ?? existing.heightValue;
    const dims = normalizeDimensions({
      unit,
      widthValue,
      heightValue,
      widthMm: input.widthMm,
      heightMm: input.heightMm,
    });

    await this.prisma.roomMeasurement.update({
      where: { id },
      data: {
        ...(input.roomName !== undefined ? { roomName: input.roomName } : {}),
        ...(input.windowLabel !== undefined ? { windowLabel: input.windowLabel } : {}),
        ...(input.productRequirement !== undefined
          ? { productRequirement: input.productRequirement }
          : {}),
        unit: dims.unit,
        widthValue: dims.widthValue,
        heightValue: dims.heightValue,
        widthMm: dims.widthMm,
        heightMm: dims.heightMm,
        ...(input.mountType !== undefined ? { mountType: input.mountType } : {}),
        ...(input.motorized !== undefined ? { motorized: input.motorized } : {}),
        ...(input.fullnessRatio !== undefined ? { fullnessRatio: input.fullnessRatio } : {}),
        ...(input.notes !== undefined ? { notes: input.notes } : {}),
      },
    });
    await this.audit.record({
      actorId,
      action: 'MEASUREMENT_UPDATED',
      entityType: 'RoomMeasurement',
      entityId: id,
    });
    return this.getMeasurement(id);
  }

  async deleteMeasurement(id: string, actorId: string) {
    const existing = await this.prisma.roomMeasurement.findUnique({ where: { id } });
    if (!existing) throw notFound('Measurement not found');
    await this.prisma.roomMeasurement.delete({ where: { id } });
    await this.audit.record({
      actorId,
      action: 'MEASUREMENT_DELETED',
      entityType: 'RoomMeasurement',
      entityId: id,
    });
  }

  async listFabricSelections(query: { siteVisitId?: string; page: number; limit: number }) {
    const where = query.siteVisitId ? { siteVisitId: query.siteVisitId } : {};
    const [total, rows] = await Promise.all([
      this.prisma.fabricSelection.count({ where }),
      this.prisma.fabricSelection.findMany({
        where,
        orderBy: { createdAt: 'asc' },
        skip: (query.page - 1) * query.limit,
        take: query.limit,
      }),
    ]);
    return {
      items: rows.map((f) => ({
        id: f.id,
        siteVisitId: f.siteVisitId,
        measurementId: f.measurementId,
        productId: f.productId,
        productVariantId: f.productVariantId,
        roomName: f.roomName,
        fabricName: f.fabricName,
        colourPreference: f.colourPreference,
        finishPreference: f.finishPreference,
        liningType: f.liningType,
        trackOrRodType: f.trackOrRodType,
        pleatStyle: f.pleatStyle,
        notes: f.notes,
      })),
      meta: buildPaginationMeta(total, query.page, query.limit),
    };
  }

  async getFabricSelection(id: string): Promise<FabricSelectionDto> {
    const f = await this.prisma.fabricSelection.findUnique({ where: { id } });
    if (!f) throw notFound('Fabric selection not found');
    return {
      id: f.id,
      siteVisitId: f.siteVisitId,
      measurementId: f.measurementId,
      productId: f.productId,
      productVariantId: f.productVariantId,
      roomName: f.roomName,
      fabricName: f.fabricName,
      colourPreference: f.colourPreference,
      finishPreference: f.finishPreference,
      liningType: f.liningType,
      trackOrRodType: f.trackOrRodType,
      pleatStyle: f.pleatStyle,
      notes: f.notes,
    };
  }

  async createFabricSelection(
    input: z.infer<typeof createFabricSelectionSchema>,
    actorId: string,
  ) {
    const visit = await this.prisma.siteVisit.findUnique({ where: { id: input.siteVisitId } });
    if (!visit) throw notFound('Site visit not found');

    const f = await this.prisma.fabricSelection.create({
      data: {
        siteVisitId: input.siteVisitId,
        measurementId: input.measurementId ?? null,
        productId: input.productId ?? null,
        productVariantId: input.productVariantId ?? null,
        roomName: input.roomName,
        fabricName: input.fabricName ?? null,
        colourPreference: input.colourPreference ?? null,
        finishPreference: input.finishPreference ?? null,
        liningType: input.liningType,
        trackOrRodType: input.trackOrRodType ?? null,
        pleatStyle: input.pleatStyle ?? null,
        notes: input.notes ?? null,
      },
    });
    await this.audit.record({
      actorId,
      action: 'FABRIC_SELECTION_CREATED',
      entityType: 'FabricSelection',
      entityId: f.id,
    });
    return this.getFabricSelection(f.id);
  }

  async updateFabricSelection(
    id: string,
    input: z.infer<typeof updateFabricSelectionSchema>,
    actorId: string,
  ) {
    const existing = await this.prisma.fabricSelection.findUnique({ where: { id } });
    if (!existing) throw notFound('Fabric selection not found');
    await this.prisma.fabricSelection.update({ where: { id }, data: input });
    await this.audit.record({
      actorId,
      action: 'FABRIC_SELECTION_UPDATED',
      entityType: 'FabricSelection',
      entityId: id,
    });
    return this.getFabricSelection(id);
  }

  async deleteFabricSelection(id: string, actorId: string) {
    const existing = await this.prisma.fabricSelection.findUnique({ where: { id } });
    if (!existing) throw notFound('Fabric selection not found');
    await this.prisma.fabricSelection.delete({ where: { id } });
    await this.audit.record({
      actorId,
      action: 'FABRIC_SELECTION_DELETED',
      entityType: 'FabricSelection',
      entityId: id,
    });
  }

  async listQuotations(query: {
    page: number;
    limit: number;
    status?: string;
    customerId?: string;
    search?: string;
  }) {
    const where: Prisma.QuotationWhereInput = {
      ...(query.status ? { status: query.status as never } : {}),
      ...(query.customerId ? { customerId: query.customerId } : {}),
      ...(query.search
        ? {
            OR: [
              { quoteNumber: { contains: query.search, mode: 'insensitive' } },
              { notes: { contains: query.search, mode: 'insensitive' } },
            ],
          }
        : {}),
    };
    const [total, rows] = await Promise.all([
      this.prisma.quotation.count({ where }),
      this.prisma.quotation.findMany({
        where,
        include: { items: true },
        orderBy: [{ createdAt: 'desc' }, { version: 'desc' }],
        skip: (query.page - 1) * query.limit,
        take: query.limit,
      }),
    ]);

    return {
      items: rows.map((q) => this._mapQuotation(q)),
      meta: buildPaginationMeta(total, query.page, query.limit),
    };
  }

  async createQuotation(input: z.infer<typeof createQuotationSchema>, actorId: string) {
    const customer = await this.prisma.customer.findUnique({ where: { id: input.customerId } });
    if (!customer) throw notFound('Customer not found');

    const installationChargeMinor = resolveChargeMinor(
      input.installationChargeMinor,
      input.installationChargeDecimal,
    );
    const additionalChargeMinor = resolveChargeMinor(
      input.additionalChargeMinor,
      input.additionalChargeDecimal,
    );
    const discountMinor = resolveChargeMinor(input.discountMinor, input.discountDecimal);
    const gstRatePercent = resolveGstPercent(input.gstRatePercent, input.taxRatePercent);

    const totals = calculateQuotationTotals({
      items: input.items,
      installationChargeMinor,
      additionalChargeMinor,
      discountMinor,
      gstRatePercent,
    });

    const quoteNumber = `NK-Q-${new Date().getUTCFullYear()}-${crypto
      .randomBytes(2)
      .toString('hex')
      .toUpperCase()}`;
    const id = crypto.randomUUID();

    const q = await this.prisma.quotation.create({
      data: {
        id,
        quotationGroupId: id,
        quoteNumber,
        version: 1,
        customerId: input.customerId,
        siteVisitId: input.siteVisitId ?? null,
        createdById: actorId,
        subtotalMinor: totals.subtotalMinor,
        installationChargeMinor: totals.installationChargeMinor,
        additionalChargeMinor: totals.additionalChargeMinor,
        discountMinor: totals.discountMinor,
        taxableValueMinor: totals.taxableValueMinor,
        gstRatePercent: totals.gstRatePercent,
        taxMinor: totals.taxMinor,
        totalMinor: totals.totalMinor,
        validUntil: resolveValidUntilDate(input.validUntil, input.validDays),
        termsAndConditions: input.termsAndConditions ?? null,
        notes: input.notes ?? null,
        items: {
          create: input.items.map((i, idx) => ({
            measurementId: i.measurementId ?? null,
            productVariantId: i.productVariantId ?? null,
            productName: i.productName ?? null,
            fabricSelectionNote: i.fabricSelectionNote ?? null,
            roomName: i.roomName ?? null,
            windowLabel: i.windowLabel ?? null,
            description: i.description,
            quantity: i.quantity,
            widthMm: i.widthMm ?? null,
            heightMm: i.heightMm ?? null,
            unitPriceMinor: totals.items[idx].unitPriceMinor,
            lineTotalMinor: totals.items[idx].lineTotalMinor,
          })),
        },
      },
      include: { items: true },
    });

    await this.notifications.queue({
      customerId: input.customerId,
      audience: 'INTERNAL',
      channel: 'WHATSAPP',
      templateKey: 'internal_quotation_pending',
      recipient: process.env.OPS_ALERT_WHATSAPP?.trim() || 'ops-team@nikkoo.internal',
      entityType: 'Quotation',
      entityId: q.id,
      payload: {
        quoteNumber: q.quoteNumber,
        version: q.version,
        totalInr: (q.totalMinor / 100).toFixed(2),
        status: q.status,
      },
    });

    await this.audit.record({
      actorId,
      action: 'QUOTATION_CREATED',
      entityType: 'Quotation',
      entityId: q.id,
      changes: { quoteNumber: q.quoteNumber, version: q.version, totalMinor: q.totalMinor },
    });

    return this._mapQuotation(q);
  }

  async getQuotation(id: string) {
    const q = await this.prisma.quotation.findUnique({
      where: { id },
      include: { items: true },
    });
    if (!q) throw notFound('Quotation not found');
    return this._mapQuotation(q);
  }

  async updateQuotation(
    id: string,
    input: z.infer<typeof updateQuotationSchema>,
    actorId: string,
  ) {
    const existing = await this.prisma.quotation.findUnique({
      where: { id },
      include: { items: true },
    });
    if (!existing) throw notFound('Quotation not found');
    if (ISSUED_QUOTATION_STATUSES.has(existing.status)) {
      throw new AppError(
        409,
        'QUOTATION_IMMUTABLE',
        'Issued quotation cannot be overwritten; create a revised version instead.',
      );
    }

    const nextItems = input.items ?? existing.items;
    const installationChargeMinor =
      input.installationChargeMinor !== undefined ||
      input.installationChargeDecimal !== undefined
        ? resolveChargeMinor(input.installationChargeMinor, input.installationChargeDecimal)
        : existing.installationChargeMinor;
    const additionalChargeMinor =
      input.additionalChargeMinor !== undefined ||
      input.additionalChargeDecimal !== undefined
        ? resolveChargeMinor(input.additionalChargeMinor, input.additionalChargeDecimal)
        : existing.additionalChargeMinor;
    const discountMinor =
      input.discountMinor !== undefined || input.discountDecimal !== undefined
        ? resolveChargeMinor(input.discountMinor, input.discountDecimal)
        : existing.discountMinor;
    const gstRatePercent =
      input.gstRatePercent !== undefined || input.taxRatePercent !== undefined
        ? resolveGstPercent(input.gstRatePercent, input.taxRatePercent)
        : existing.gstRatePercent;

    const totals = calculateQuotationTotals({
      items: nextItems,
      installationChargeMinor,
      additionalChargeMinor,
      discountMinor,
      gstRatePercent,
    });

    const updated = await this.prisma.$transaction(async (tx) => {
      if (input.items) {
        await tx.quotationItem.deleteMany({ where: { quotationId: id } });
      }
      return tx.quotation.update({
        where: { id },
        data: {
          ...(input.siteVisitId !== undefined ? { siteVisitId: input.siteVisitId } : {}),
          subtotalMinor: totals.subtotalMinor,
          installationChargeMinor: totals.installationChargeMinor,
          additionalChargeMinor: totals.additionalChargeMinor,
          discountMinor: totals.discountMinor,
          taxableValueMinor: totals.taxableValueMinor,
          gstRatePercent: totals.gstRatePercent,
          taxMinor: totals.taxMinor,
          totalMinor: totals.totalMinor,
          ...(input.validUntil !== undefined || input.validDays !== undefined
            ? { validUntil: resolveValidUntilDate(input.validUntil, input.validDays) }
            : {}),
          ...(input.termsAndConditions !== undefined
            ? { termsAndConditions: input.termsAndConditions }
            : {}),
          ...(input.notes !== undefined ? { notes: input.notes } : {}),
          ...(input.items
            ? {
                items: {
                  create: input.items.map((i, idx) => ({
                    measurementId: i.measurementId ?? null,
                    productVariantId: i.productVariantId ?? null,
                    productName: i.productName ?? null,
                    fabricSelectionNote: i.fabricSelectionNote ?? null,
                    roomName: i.roomName ?? null,
                    windowLabel: i.windowLabel ?? null,
                    description: i.description,
                    quantity: i.quantity,
                    widthMm: i.widthMm ?? null,
                    heightMm: i.heightMm ?? null,
                    unitPriceMinor: totals.items[idx].unitPriceMinor,
                    lineTotalMinor: totals.items[idx].lineTotalMinor,
                  })),
                },
              }
            : {}),
        },
        include: { items: true },
      });
    });

    await this.audit.record({
      actorId,
      action: 'QUOTATION_UPDATED',
      entityType: 'Quotation',
      entityId: id,
      changes: { totalMinor: updated.totalMinor },
    });

    return this._mapQuotation(updated);
  }

  async reviseQuotation(
    id: string,
    input: z.infer<typeof reviseQuotationSchema>,
    actorId: string,
  ) {
    const source = await this.prisma.quotation.findUnique({
      where: { id },
      include: { items: true },
    });
    if (!source) throw notFound('Quotation not found');

    const groupId = source.quotationGroupId ?? source.id;
    const latestInGroup = await this.prisma.quotation.findFirst({
      where: { quotationGroupId: groupId },
      orderBy: { version: 'desc' },
    });
    const nextVersion = (latestInGroup?.version ?? source.version) + 1;

    const itemsToUse = input.items ?? source.items;
    const installationChargeMinor =
      input.installationChargeMinor !== undefined ||
      input.installationChargeDecimal !== undefined
        ? resolveChargeMinor(input.installationChargeMinor, input.installationChargeDecimal)
        : source.installationChargeMinor;
    const additionalChargeMinor =
      input.additionalChargeMinor !== undefined ||
      input.additionalChargeDecimal !== undefined
        ? resolveChargeMinor(input.additionalChargeMinor, input.additionalChargeDecimal)
        : source.additionalChargeMinor;
    const discountMinor =
      input.discountMinor !== undefined || input.discountDecimal !== undefined
        ? resolveChargeMinor(input.discountMinor, input.discountDecimal)
        : source.discountMinor;
    const gstRatePercent =
      input.gstRatePercent !== undefined || input.taxRatePercent !== undefined
        ? resolveGstPercent(input.gstRatePercent, input.taxRatePercent)
        : source.gstRatePercent;

    const totals = calculateQuotationTotals({
      items: itemsToUse,
      installationChargeMinor,
      additionalChargeMinor,
      discountMinor,
      gstRatePercent,
    });

    const validUntil =
      input.validUntil || input.validDays
        ? resolveValidUntilDate(input.validUntil, input.validDays)
        : source.validUntil;

    const revised = await this.prisma.quotation.create({
      data: {
        quotationGroupId: groupId,
        parentQuotationId: source.id,
        revisionReason: input.revisionReason,
        quoteNumber: source.quoteNumber,
        version: nextVersion,
        customerId: source.customerId,
        siteVisitId: source.siteVisitId,
        createdById: actorId,
        status: 'DRAFT',
        subtotalMinor: totals.subtotalMinor,
        installationChargeMinor: totals.installationChargeMinor,
        additionalChargeMinor: totals.additionalChargeMinor,
        discountMinor: totals.discountMinor,
        taxableValueMinor: totals.taxableValueMinor,
        gstRatePercent: totals.gstRatePercent,
        taxMinor: totals.taxMinor,
        totalMinor: totals.totalMinor,
        validUntil,
        termsAndConditions:
          input.termsAndConditions !== undefined
            ? input.termsAndConditions
            : source.termsAndConditions,
        notes: input.notes !== undefined ? input.notes : source.notes,
        items: {
          create: itemsToUse.map((i, idx) => ({
            measurementId: i.measurementId ?? null,
            productVariantId: i.productVariantId ?? null,
            productName: i.productName ?? null,
            fabricSelectionNote: i.fabricSelectionNote ?? null,
            roomName: i.roomName ?? null,
            windowLabel: i.windowLabel ?? null,
            description: i.description,
            quantity: i.quantity,
            widthMm: i.widthMm ?? null,
            heightMm: i.heightMm ?? null,
            unitPriceMinor: totals.items[idx].unitPriceMinor,
            lineTotalMinor: totals.items[idx].lineTotalMinor,
          })),
        },
      },
      include: { items: true },
    });

    await this.audit.record({
      actorId,
      action: 'QUOTATION_REVISED',
      entityType: 'Quotation',
      entityId: revised.id,
      changes: {
        parentQuotationId: source.id,
        version: revised.version,
        revisionReason: input.revisionReason,
      },
    });

    return this._mapQuotation(revised);
  }

  async listQuotationRevisions(id: string) {
    const q = await this.prisma.quotation.findUnique({ where: { id } });
    if (!q) throw notFound('Quotation not found');
    const groupId = q.quotationGroupId ?? q.id;
    const rows = await this.prisma.quotation.findMany({
      where: { quotationGroupId: groupId },
      include: { items: true },
      orderBy: { version: 'desc' },
    });
    return rows.map((row) => this._mapQuotation(row));
  }

  async shareQuotation(params: {
    id: string;
    channel: 'WHATSAPP' | 'EMAIL';
    customer: {
      fullName: string;
      phone?: string | null;
      whatsappPhone?: string | null;
      email?: string | null;
    };
    recipient?: string;
    message?: string;
    actorId: string;
  }): Promise<QuotationShareResultDto> {
    const existing = await this.prisma.quotation.findUnique({
      where: { id: params.id },
      include: { items: true },
    });
    if (!existing) throw notFound('Quotation not found');

    const recipient =
      params.recipient ??
      (params.channel === 'WHATSAPP'
        ? params.customer.whatsappPhone ?? params.customer.phone ?? ''
        : params.customer.email ?? '');

    if (!recipient) {
      throw badRequest(
        params.channel === 'WHATSAPP'
          ? 'Customer WhatsApp or phone number is missing'
          : 'Customer email address is missing',
      );
    }

    const now = new Date();
    const updated = await this.prisma.quotation.update({
      where: { id: params.id },
      data: {
        ...(existing.status === 'DRAFT' ? { status: 'SENT', sentAt: now } : {}),
        ...(existing.publicTokenHash
          ? {}
          : {
              publicTokenHash: crypto
                .createHash('sha256')
                .update(crypto.randomBytes(32))
                .digest('hex'),
            }),
        sharedAt: now,
        sharedChannel: params.channel,
      },
      include: { items: true },
    });

    const dto = this._mapQuotation(updated);

    await this.notifications.queue({
      customerId: existing.customerId,
      audience: 'CUSTOMER',
      channel: params.channel,
      templateKey: 'quotation_shared',
      recipient,
      entityType: 'Quotation',
      entityId: dto.id,
      payload: {
        customerName: params.customer.fullName,
        quoteNumber: dto.quoteNumber,
        version: dto.version,
        totalMinor: dto.totalMinor,
        totalInr: (dto.totalMinor / 100).toFixed(2),
        validUntil: dto.validUntil ?? '-',
      },
    });

    await this.audit.record({
      actorId: params.actorId,
      action: 'QUOTATION_SHARED',
      entityType: 'Quotation',
      entityId: dto.id,
      changes: { channel: params.channel, recipient },
    });

    const msg = buildShareMessage(dto, params.message);
    const digits = (
      params.channel === 'WHATSAPP'
        ? recipient
        : params.customer.whatsappPhone ?? params.customer.phone ?? ''
    ).replace(/\D/g, '');
    const normalizedPhone = digits.length === 10 ? `91${digits}` : digits;
    const emailTarget =
      params.channel === 'EMAIL' ? recipient : params.customer.email ?? '';
    const subject = `Nikkoo Curtains Quotation ${dto.quoteNumber} (v${dto.version})`;

    return {
      quotation: dto,
      channel: params.channel,
      recipient,
      whatsappUrl: normalizedPhone
        ? `https://wa.me/${normalizedPhone}?text=${encodeURIComponent(msg)}`
        : `https://wa.me/?text=${encodeURIComponent(msg)}`,
      mailtoUrl: `mailto:${encodeURIComponent(emailTarget)}?subject=${encodeURIComponent(subject)}&body=${encodeURIComponent(msg)}`,
      pdfPath: `/api/v1/quotations/${dto.id}/pdf`,
    };
  }

  async updateQuotationStatus(
    id: string,
    input: z.infer<typeof updateQuotationStatusSchema>,
    actorId: string,
  ) {
    const existing = await this.prisma.quotation.findUnique({
      where: { id },
      include: { customer: true },
    });
    if (!existing) throw notFound('Quotation not found');

    const updateData: Prisma.QuotationUpdateInput = { status: input.status };
    if (input.status === 'SENT' && !existing.sentAt) {
      updateData.sentAt = new Date();
      updateData.publicTokenHash = crypto
        .createHash('sha256')
        .update(crypto.randomBytes(32))
        .digest('hex');
    }
    if (input.status === 'APPROVED') {
      updateData.approvedAt = new Date();
    }

    const updated = await this.prisma.quotation.update({
      where: { id },
      data: updateData,
      include: { items: true },
    });

    if (input.status === 'SENT') {
      await this.notifications.queue({
        customerId: existing.customerId,
        channel: 'WHATSAPP',
        templateKey: 'quotation_ready',
        recipient: existing.customer.whatsappPhone ?? existing.customer.phone,
        entityType: 'Quotation',
        entityId: updated.id,
        payload: { quoteNumber: updated.quoteNumber, totalMinor: updated.totalMinor },
      });
    }

    await this.audit.record({
      actorId,
      action: 'QUOTATION_STATUS_UPDATED',
      entityType: 'Quotation',
      entityId: id,
      changes: { status: input.status },
    });

    return this._mapQuotation(updated);
  }

  async listOrders(query: {
    page: number;
    limit: number;
    status?: string;
    installerId?: string;
    customerId?: string;
  }) {
    const where = {
      ...(query.status ? { status: query.status as never } : {}),
      ...(query.installerId ? { installerId: query.installerId } : {}),
      ...(query.customerId ? { customerId: query.customerId } : {}),
    };
    const [total, rows] = await Promise.all([
      this.prisma.order.count({ where }),
      this.prisma.order.findMany({
        where,
        orderBy: { createdAt: 'desc' },
        skip: (query.page - 1) * query.limit,
        take: query.limit,
      }),
    ]);

    return {
      items: rows.map((o) => this._mapOrder(o)),
      meta: buildPaginationMeta(total, query.page, query.limit),
    };
  }

  async getOrder(id: string): Promise<OrderDto> {
    const o = await this.prisma.order.findUnique({ where: { id } });
    if (!o) throw notFound('Order not found');
    return this._mapOrder(o);
  }

  async listOrderPayments(orderId: string): Promise<PaymentRecordDto[]> {
    const order = await this.prisma.order.findUnique({ where: { id: orderId } });
    if (!order) throw notFound('Order not found');
    const rows = await this.prisma.paymentRecord.findMany({
      where: { orderId },
      orderBy: { paidAt: 'desc' },
    });
    return rows.map((p) => ({
      id: p.id,
      orderId: p.orderId,
      amountMinor: p.amountMinor,
      method: p.method,
      reference: p.reference,
      paidAt: p.paidAt.toISOString(),
    }));
  }

  async createOrderFromQuotation(quotationId: string, actorId: string): Promise<OrderDto> {
    const quotation = await this.prisma.quotation.findUnique({
      where: { id: quotationId },
      include: { items: true, order: true, customer: true },
    });
    if (!quotation) throw notFound('Quotation not found');
    if (quotation.status !== 'APPROVED') {
      throw badRequest('Only APPROVED quotations can be converted to orders');
    }
    if (quotation.order) {
      throw new AppError(409, 'CONFLICT', 'Order already exists for this quotation');
    }

    const orderNumber = `NK-O-${new Date().getUTCFullYear()}-${crypto
      .randomBytes(2)
      .toString('hex')
      .toUpperCase()}`;

    const created = await this.prisma.$transaction(async (tx) => {
      const order = await tx.order.create({
        data: {
          orderNumber,
          quotationId: quotation.id,
          customerId: quotation.customerId,
          totalMinor: quotation.totalMinor,
          items: {
            create: quotation.items.map((item) => ({
              productVariantId: item.productVariantId,
              description: item.description,
              quantity: item.quantity,
              widthMm: item.widthMm,
              heightMm: item.heightMm,
              unitPriceMinor: item.unitPriceMinor,
              lineTotalMinor: item.lineTotalMinor,
            })),
          },
        },
      });

      await tx.lead.updateMany({
        where: { customerId: quotation.customerId, status: { not: 'WON' } },
        data: { status: 'WON' },
      });

      return order;
    });

    const totalInr = (created.totalMinor / 100).toFixed(2);
    const channel =
      quotation.customer.preferredChannel === 'EMAIL' && quotation.customer.email
        ? 'EMAIL'
        : 'WHATSAPP';
    const recipient =
      channel === 'EMAIL'
        ? quotation.customer.email!
        : quotation.customer.whatsappPhone ?? quotation.customer.phone;
    const optedIn =
      channel === 'EMAIL'
        ? quotation.customer.emailOptIn
        : quotation.customer.whatsappOptIn;

    await this.notifications.queue({
      customerId: quotation.customerId,
      audience: 'CUSTOMER',
      channel,
      templateKey: 'order_confirmation',
      recipient,
      entityType: 'Order',
      entityId: created.id,
      customerOptedIn: optedIn,
      payload: {
        customerName: quotation.customer.fullName,
        orderNumber: created.orderNumber,
        totalInr,
      },
    });

    await this.notifications.queue({
      customerId: quotation.customerId,
      audience: 'INTERNAL',
      channel: 'WHATSAPP',
      templateKey: 'internal_order_approval',
      recipient: process.env.OPS_ALERT_WHATSAPP?.trim() || 'ops-team@nikkoo.internal',
      entityType: 'Order',
      entityId: created.id,
      payload: {
        orderNumber: created.orderNumber,
        quoteNumber: quotation.quoteNumber,
        totalInr,
      },
    });

    await this.audit.record({
      actorId,
      action: 'ORDER_CREATED',
      entityType: 'Order',
      entityId: created.id,
      changes: { orderNumber: created.orderNumber, quotationId },
    });

    return this._mapOrder(created);
  }

  async updateOrderStatus(
    id: string,
    input: z.infer<typeof updateOrderStatusSchema>,
    actorId: string,
  ): Promise<OrderDto> {
    const existing = await this.prisma.order.findUnique({
      where: { id },
      include: { customer: true },
    });
    if (!existing) throw notFound('Order not found');

    const now = new Date();
    const isInstallDone =
      input.status === 'INSTALLATION_COMPLETED' || input.status === 'INSTALLED';
    const isHandoverDone = input.status === 'CLOSED' || input.status === 'COMPLETED';

    const updated = await this.prisma.order.update({
      where: { id },
      data: {
        status: input.status,
        ...(input.installerId !== undefined ? { installerId: input.installerId } : {}),
        ...(input.installationDate
          ? { installationDate: new Date(`${input.installationDate}T00:00:00.000Z`) }
          : {}),
        ...(isInstallDone && !existing.installedAt ? { installedAt: now } : {}),
        ...(isHandoverDone && !existing.handoverAt ? { handoverAt: now } : {}),
        ...(input.handoverReceivedBy !== undefined
          ? { handoverReceivedBy: input.handoverReceivedBy }
          : {}),
        ...(input.handoverNotes !== undefined
          ? { handoverNotes: input.handoverNotes }
          : {}),
        ...(input.notes !== undefined ? { notes: input.notes } : {}),
      },
    });

    if (input.status === 'INSTALLATION_SCHEDULED' || isInstallDone) {
      const channel =
        existing.customer.preferredChannel === 'EMAIL' && existing.customer.email
          ? 'EMAIL'
          : 'WHATSAPP';
      const recipient =
        channel === 'EMAIL'
          ? existing.customer.email!
          : existing.customer.whatsappPhone ?? existing.customer.phone;
      const optedIn =
        channel === 'EMAIL'
          ? existing.customer.emailOptIn
          : existing.customer.whatsappOptIn;
      await this.notifications.queue({
        customerId: existing.customerId,
        audience: 'CUSTOMER',
        channel,
        templateKey: isInstallDone
          ? 'installation_completion'
          : 'installation_scheduling',
        recipient,
        entityType: 'Order',
        entityId: updated.id,
        customerOptedIn: optedIn,
        payload: {
          customerName: existing.customer.fullName,
          orderNumber: updated.orderNumber,
          installationDate:
            updated.installationDate?.toISOString().slice(0, 10) ?? 'TBD',
        },
      });
    }

    await this.audit.record({
      actorId,
      action: 'ORDER_STATUS_UPDATED',
      entityType: 'Order',
      entityId: id,
      changes: input,
    });

    return this._mapOrder(updated);
  }

  async recordPayment(
    orderId: string,
    input: z.infer<typeof recordPaymentSchema>,
    actorId: string,
  ) {
    const order = await this.prisma.order.findUnique({ where: { id: orderId } });
    if (!order) throw notFound('Order not found');

    const result = await this.prisma.$transaction(async (tx) => {
      const payment = await tx.paymentRecord.create({
        data: {
          orderId,
          amountMinor: input.amountMinor,
          method: input.method,
          reference: input.reference ?? null,
          notes: input.notes ?? null,
          recordedById: actorId,
        },
      });
      const updatedOrder = await tx.order.update({
        where: { id: orderId },
        data: { paidMinor: { increment: input.amountMinor } },
      });
      return { payment, updatedOrder };
    });

    await this.audit.record({
      actorId,
      action: 'ORDER_PAYMENT_RECORDED',
      entityType: 'Order',
      entityId: orderId,
      changes: { amountMinor: input.amountMinor, method: input.method },
    });

    return {
      payment: {
        id: result.payment.id,
        orderId: result.payment.orderId,
        amountMinor: result.payment.amountMinor,
        method: result.payment.method,
        reference: result.payment.reference,
        paidAt: result.payment.paidAt.toISOString(),
      },
      order: this._mapOrder(result.updatedOrder),
    };
  }

  async listNotifications(query: {
    page: number;
    limit: number;
    channel?: string;
    audience?: string;
    status?: string;
    entityType?: string;
  }) {
    const where = {
      ...(query.channel ? { channel: query.channel as never } : {}),
      ...(query.audience ? { audience: query.audience as never } : {}),
      ...(query.status ? { status: query.status as never } : {}),
      ...(query.entityType ? { entityType: query.entityType } : {}),
    };
    const [total, rows] = await Promise.all([
      this.prisma.notificationLog.count({ where }),
      this.prisma.notificationLog.findMany({
        where,
        orderBy: { createdAt: 'desc' },
        skip: (query.page - 1) * query.limit,
        take: query.limit,
      }),
    ]);

    return {
      items: rows as unknown as NotificationRecord[],
      meta: buildPaginationMeta(total, query.page, query.limit),
    };
  }

  async runReminderSweep(params: {
    reminderWindowHours: number;
    actorId: string;
  }) {
    const now = new Date();
    const horizon = new Date(
      now.getTime() + params.reminderWindowHours * 60 * 60 * 1000,
    );
    const opsRecipient =
      process.env.OPS_ALERT_WHATSAPP?.trim() || 'ops-team@nikkoo.internal';
    let queuedCount = 0;

    const upcomingAppts = await this.prisma.consultationAppointment.findMany({
      where: {
        status: { in: ['CONFIRMED', 'ASSIGNED', 'RESCHEDULED'] },
        scheduledDate: { gte: now, lte: horizon },
      },
      include: { customer: true },
    });

    for (const appt of upcomingAppts) {
      const dateStr = appt.scheduledDate.toISOString().slice(0, 10);
      await this.notifications.queue({
        customerId: appt.customerId,
        audience: 'CUSTOMER',
        channel:
          appt.customer.preferredChannel === 'EMAIL' && appt.customer.email
            ? 'EMAIL'
            : 'WHATSAPP',
        templateKey: 'appointment_reminder',
        recipient:
          appt.customer.preferredChannel === 'EMAIL' && appt.customer.email
            ? appt.customer.email
            : appt.customer.whatsappPhone ?? appt.customer.phone,
        entityType: 'ConsultationAppointment',
        entityId: appt.id,
        dedupeKey: `reminder:customer:${appt.id}:${dateStr}`,
        customerOptedIn:
          appt.customer.preferredChannel === 'EMAIL' && appt.customer.email
            ? appt.customer.emailOptIn
            : appt.customer.whatsappOptIn,
        payload: {
          customerName: appt.customer.fullName,
          bookingReference: appt.bookingReference,
          scheduledDate: dateStr,
          timeSlot: appt.timeSlot,
        },
      });
      await this.notifications.queue({
        customerId: appt.customerId,
        audience: 'INTERNAL',
        channel: 'WHATSAPP',
        templateKey: 'internal_upcoming_site_visit',
        recipient: opsRecipient,
        entityType: 'ConsultationAppointment',
        entityId: appt.id,
        dedupeKey: `reminder:internal:${appt.id}:${dateStr}`,
        payload: {
          bookingReference: appt.bookingReference,
          scheduledDate: dateStr,
          timeSlot: appt.timeSlot,
          address: `${appt.address}, ${appt.propertyLocation}`,
        },
      });
      queuedCount += 2;
    }

    const pendingVisits = await this.prisma.siteVisit.findMany({
      where: { status: 'IN_PROGRESS' },
    });
    for (const visit of pendingVisits) {
      await this.notifications.queue({
        audience: 'INTERNAL',
        channel: 'WHATSAPP',
        templateKey: 'internal_site_visit_pending',
        recipient: opsRecipient,
        entityType: 'SiteVisit',
        entityId: visit.id,
        dedupeKey: `pending_visit:${visit.id}`,
        payload: {
          appointmentId: visit.appointmentId,
          surveyorId: visit.surveyorId,
        },
      });
      queuedCount += 1;
    }

    const pendingInstalls = await this.prisma.order.findMany({
      where: { status: { in: ['READY_FOR_INSTALL', 'CONFIRMED'] } },
    });
    for (const order of pendingInstalls) {
      await this.notifications.queue({
        customerId: order.customerId,
        audience: 'INTERNAL',
        channel: 'WHATSAPP',
        templateKey: 'internal_installation_pending',
        recipient: opsRecipient,
        entityType: 'Order',
        entityId: order.id,
        dedupeKey: `pending_install:${order.id}:${order.status}`,
        payload: { orderNumber: order.orderNumber, status: order.status },
      });
      queuedCount += 1;
    }

    await this.audit.record({
      actorId: params.actorId,
      action: 'NOTIFICATION_REMINDER_SWEEP',
      entityType: 'NotificationLog',
      entityId: 'sweep',
      changes: { queuedCount },
    });
    return { queuedCount };
  }

  async listAuditLogs(query: {
    page: number;
    limit: number;
    entityType?: string;
    actorId?: string;
    action?: string;
  }) {
    const where = {
      ...(query.entityType ? { entityType: query.entityType } : {}),
      ...(query.actorId ? { actorId: query.actorId } : {}),
      ...(query.action ? { action: query.action } : {}),
    };
    const [total, rows] = await Promise.all([
      this.prisma.auditLog.count({ where }),
      this.prisma.auditLog.findMany({
        where,
        orderBy: { createdAt: 'desc' },
        skip: (query.page - 1) * query.limit,
        take: query.limit,
      }),
    ]);

    return {
      items: rows as unknown as AuditLogRecord[],
      meta: buildPaginationMeta(total, query.page, query.limit),
    };
  }

  private _mapOrder(o: {
    id: string;
    orderNumber: string;
    quotationId: string;
    customerId: string;
    installerId: string | null;
    status: string;
    totalMinor: number;
    paidMinor: number;
    installationDate: Date | null;
    installedAt: Date | null;
    handoverAt: Date | null;
    handoverReceivedBy: string | null;
    handoverNotes: string | null;
    notes: string | null;
    createdAt: Date;
  }): OrderDto {
    return {
      id: o.id,
      orderNumber: o.orderNumber,
      quotationId: o.quotationId,
      customerId: o.customerId,
      installerId: o.installerId,
      status: o.status,
      totalMinor: o.totalMinor,
      paidMinor: o.paidMinor,
      remainingBalanceMinor: Math.max(0, o.totalMinor - o.paidMinor),
      installationDate: o.installationDate?.toISOString().slice(0, 10) ?? null,
      installedAt: o.installedAt?.toISOString() ?? null,
      handoverAt: o.handoverAt?.toISOString() ?? null,
      handoverReceivedBy: o.handoverReceivedBy,
      handoverNotes: o.handoverNotes,
      notes: o.notes,
      createdAt: o.createdAt.toISOString(),
    };
  }

  private _mapQuotation(q: {
    id: string;
    quotationGroupId: string | null;
    parentQuotationId: string | null;
    revisionReason: string | null;
    quoteNumber: string;
    version: number;
    customerId: string;
    siteVisitId: string | null;
    status: string;
    subtotalMinor: number;
    installationChargeMinor: number;
    additionalChargeMinor: number;
    discountMinor: number;
    taxableValueMinor: number;
    gstRatePercent: number;
    taxMinor: number;
    totalMinor: number;
    validUntil: Date | null;
    termsAndConditions: string | null;
    sharedAt: Date | null;
    sharedChannel: string | null;
    notes: string | null;
    createdAt: Date;
    items: Array<{
      id: string;
      measurementId: string | null;
      productVariantId: string | null;
      productName: string | null;
      fabricSelectionNote: string | null;
      roomName: string | null;
      windowLabel: string | null;
      description: string;
      quantity: number;
      widthMm: number | null;
      heightMm: number | null;
      unitPriceMinor: number;
      lineTotalMinor: number;
    }>;
  }): QuotationDto {
    return {
      id: q.id,
      quotationGroupId: q.quotationGroupId ?? q.id,
      parentQuotationId: q.parentQuotationId,
      revisionReason: q.revisionReason,
      quoteNumber: q.quoteNumber,
      version: q.version,
      customerId: q.customerId,
      siteVisitId: q.siteVisitId,
      status: q.status,
      subtotalMinor: q.subtotalMinor,
      installationChargeMinor: q.installationChargeMinor,
      additionalChargeMinor: q.additionalChargeMinor,
      discountMinor: q.discountMinor,
      taxableValueMinor: q.taxableValueMinor,
      gstRatePercent: q.gstRatePercent,
      taxMinor: q.taxMinor,
      totalMinor: q.totalMinor,
      validUntil: q.validUntil?.toISOString().slice(0, 10) ?? null,
      termsAndConditions: q.termsAndConditions,
      sharedAt: q.sharedAt?.toISOString() ?? null,
      sharedChannel: q.sharedChannel,
      notes: q.notes,
      items: q.items,
      createdAt: q.createdAt.toISOString(),
    };
  }
}

export class InMemoryOperationsStore implements OperationsStore {
  public readonly siteVisits: SiteVisitDto[] = [];
  public readonly measurements: MeasurementDto[] = [];
  public readonly fabricSelections: FabricSelectionDto[] = [];
  public readonly quotations: QuotationDto[] = [];
  public readonly orders: OrderDto[] = [];
  public readonly payments: PaymentRecordDto[] = [];

  constructor(
    private readonly auditLogsSource: { entries: AuditLogRecord[]; record: AuditService['record'] },
    private readonly notificationsSource: {
      logs?: NotificationRecord[];
      queue: NotificationGateway['queue'];
    },
  ) {}

  async listSiteVisits(query: {
    page: number;
    limit: number;
    status?: string;
    surveyorId?: string;
  }) {
    const filtered = this.siteVisits.filter((v) => {
      if (query.status && v.status !== query.status) return false;
      if (query.surveyorId && v.surveyorId !== query.surveyorId) return false;
      return true;
    });
    const start = (query.page - 1) * query.limit;
    return {
      items: filtered.slice(start, start + query.limit),
      meta: buildPaginationMeta(filtered.length, query.page, query.limit),
    };
  }

  async createSiteVisit(input: z.infer<typeof createSiteVisitSchema>, surveyorId: string) {
    if (this.siteVisits.some((v) => v.appointmentId === input.appointmentId)) {
      throw new AppError(409, 'CONFLICT', 'Site visit already exists for this appointment');
    }
    const created: SiteVisitDto = {
      id: crypto.randomUUID(),
      appointmentId: input.appointmentId,
      surveyorId,
      status: 'IN_PROGRESS',
      arrivedAt: input.markArrived ? new Date().toISOString() : null,
      completedAt: null,
      customerPreferences: input.customerPreferences ?? null,
      budgetExpectation: input.budgetExpectation ?? null,
      summaryNotes: input.summaryNotes ?? null,
      sitePhotoKeys: [],
      visitedAt: new Date().toISOString(),
      measurementCount: 0,
      fabricSelectionCount: 0,
    };
    this.siteVisits.unshift(created);
    await this.auditLogsSource.record({
      actorId: surveyorId,
      action: 'SITE_VISIT_CREATED',
      entityType: 'SiteVisit',
      entityId: created.id,
    });
    return created;
  }

  async getSiteVisit(id: string) {
    const found = this.siteVisits.find((v) => v.id === id);
    if (!found) throw notFound('Site visit not found');
    return found;
  }

  async findSiteVisitByAppointmentId(appointmentId: string) {
    return this.siteVisits.find((v) => v.appointmentId === appointmentId) ?? null;
  }

  async updateSiteVisit(
    id: string,
    input: z.infer<typeof updateSiteVisitSchema>,
    actorId: string,
  ) {
    const idx = this.siteVisits.findIndex((v) => v.id === id);
    if (idx < 0) throw notFound('Site visit not found');
    const current = this.siteVisits[idx];
    const updated: SiteVisitDto = {
      ...current,
      arrivedAt:
        input.markArrived && current.arrivedAt == null
          ? new Date().toISOString()
          : current.arrivedAt,
      ...(input.customerPreferences !== undefined
        ? { customerPreferences: input.customerPreferences }
        : {}),
      ...(input.budgetExpectation !== undefined
        ? { budgetExpectation: input.budgetExpectation }
        : {}),
      ...(input.summaryNotes !== undefined ? { summaryNotes: input.summaryNotes } : {}),
    };
    this.siteVisits[idx] = updated;
    await this.auditLogsSource.record({
      actorId,
      action: 'SITE_VISIT_UPDATED',
      entityType: 'SiteVisit',
      entityId: id,
    });
    return updated;
  }

  async addSiteVisitPhotos(id: string, photoKeys: string[], actorId: string) {
    const idx = this.siteVisits.findIndex((v) => v.id === id);
    if (idx < 0) throw notFound('Site visit not found');
    const current = this.siteVisits[idx];
    const updated: SiteVisitDto = {
      ...current,
      sitePhotoKeys: [...current.sitePhotoKeys, ...photoKeys].slice(0, 15),
    };
    this.siteVisits[idx] = updated;
    await this.auditLogsSource.record({
      actorId,
      action: 'SITE_VISIT_PHOTOS_ADDED',
      entityType: 'SiteVisit',
      entityId: id,
    });
    return updated;
  }

  async submitSiteVisit(
    id: string,
    input: z.infer<typeof submitSiteVisitSchema>,
    actorId: string,
  ) {
    const idx = this.siteVisits.findIndex((v) => v.id === id);
    if (idx < 0) throw notFound('Site visit not found');
    const current = this.siteVisits[idx];
    const updated: SiteVisitDto = {
      ...current,
      status: 'SUBMITTED',
      arrivedAt: current.arrivedAt ?? new Date().toISOString(),
      completedAt: new Date().toISOString(),
      ...(input.customerPreferences !== undefined
        ? { customerPreferences: input.customerPreferences }
        : {}),
      ...(input.budgetExpectation !== undefined
        ? { budgetExpectation: input.budgetExpectation }
        : {}),
      ...(input.summaryNotes !== undefined ? { summaryNotes: input.summaryNotes } : {}),
    };
    this.siteVisits[idx] = updated;
    await this.auditLogsSource.record({
      actorId,
      action: 'SITE_VISIT_SUBMITTED',
      entityType: 'SiteVisit',
      entityId: id,
    });
    return updated;
  }

  async listMeasurements(query: { siteVisitId?: string; page: number; limit: number }) {
    const filtered = this.measurements.filter((m) =>
      query.siteVisitId ? m.siteVisitId === query.siteVisitId : true,
    );
    const start = (query.page - 1) * query.limit;
    return {
      items: filtered.slice(start, start + query.limit),
      meta: buildPaginationMeta(filtered.length, query.page, query.limit),
    };
  }

  async getMeasurement(id: string) {
    const found = this.measurements.find((m) => m.id === id);
    if (!found) throw notFound('Measurement not found');
    return found;
  }

  async createMeasurement(input: z.infer<typeof createMeasurementSchema>, actorId: string) {
    const visit = await this.getSiteVisit(input.siteVisitId);
    const dims = normalizeDimensions(input);
    const created: MeasurementDto = {
      id: crypto.randomUUID(),
      siteVisitId: input.siteVisitId,
      roomName: input.roomName,
      windowLabel: input.windowLabel,
      productRequirement: input.productRequirement,
      widthValue: dims.widthValue,
      heightValue: dims.heightValue,
      unit: dims.unit,
      widthMm: dims.widthMm,
      heightMm: dims.heightMm,
      mountType: input.mountType,
      preferredProductId: input.preferredProductId ?? null,
      preferredVariantId: input.preferredVariantId ?? null,
      motorized: input.motorized,
      fullnessRatio: input.fullnessRatio ?? null,
      notes: input.notes ?? null,
      photoKeys: input.photoKeys,
    };
    this.measurements.push(created);
    visit.measurementCount += 1;
    await this.auditLogsSource.record({
      actorId,
      action: 'MEASUREMENT_CREATED',
      entityType: 'RoomMeasurement',
      entityId: created.id,
    });
    return created;
  }

  async updateMeasurement(
    id: string,
    input: z.infer<typeof updateMeasurementSchema>,
    actorId: string,
  ) {
    const idx = this.measurements.findIndex((m) => m.id === id);
    if (idx < 0) throw notFound('Measurement not found');
    const current = this.measurements[idx];
    const dims = normalizeDimensions({
      unit: input.unit ?? (current.unit as MeasurementUnitValue),
      widthValue: input.widthValue ?? current.widthValue,
      heightValue: input.heightValue ?? current.heightValue,
      widthMm: input.widthMm,
      heightMm: input.heightMm,
    });
    const updated: MeasurementDto = {
      ...current,
      ...(input.roomName !== undefined ? { roomName: input.roomName } : {}),
      ...(input.windowLabel !== undefined ? { windowLabel: input.windowLabel } : {}),
      ...(input.productRequirement !== undefined
        ? { productRequirement: input.productRequirement }
        : {}),
      unit: dims.unit,
      widthValue: dims.widthValue,
      heightValue: dims.heightValue,
      widthMm: dims.widthMm,
      heightMm: dims.heightMm,
      ...(input.mountType !== undefined ? { mountType: input.mountType } : {}),
      ...(input.motorized !== undefined ? { motorized: input.motorized } : {}),
      ...(input.fullnessRatio !== undefined ? { fullnessRatio: input.fullnessRatio } : {}),
      ...(input.notes !== undefined ? { notes: input.notes } : {}),
    };
    this.measurements[idx] = updated;
    await this.auditLogsSource.record({
      actorId,
      action: 'MEASUREMENT_UPDATED',
      entityType: 'RoomMeasurement',
      entityId: id,
    });
    return updated;
  }

  async deleteMeasurement(id: string, actorId: string) {
    const idx = this.measurements.findIndex((m) => m.id === id);
    if (idx < 0) throw notFound('Measurement not found');
    this.measurements.splice(idx, 1);
    await this.auditLogsSource.record({
      actorId,
      action: 'MEASUREMENT_DELETED',
      entityType: 'RoomMeasurement',
      entityId: id,
    });
  }

  async listFabricSelections(query: { siteVisitId?: string; page: number; limit: number }) {
    const filtered = this.fabricSelections.filter((f) =>
      query.siteVisitId ? f.siteVisitId === query.siteVisitId : true,
    );
    const start = (query.page - 1) * query.limit;
    return {
      items: filtered.slice(start, start + query.limit),
      meta: buildPaginationMeta(filtered.length, query.page, query.limit),
    };
  }

  async getFabricSelection(id: string) {
    const found = this.fabricSelections.find((f) => f.id === id);
    if (!found) throw notFound('Fabric selection not found');
    return found;
  }

  async createFabricSelection(
    input: z.infer<typeof createFabricSelectionSchema>,
    actorId: string,
  ) {
    const visit = await this.getSiteVisit(input.siteVisitId);
    const created: FabricSelectionDto = {
      id: crypto.randomUUID(),
      siteVisitId: input.siteVisitId,
      measurementId: input.measurementId ?? null,
      productId: input.productId ?? null,
      productVariantId: input.productVariantId ?? null,
      roomName: input.roomName,
      fabricName: input.fabricName ?? null,
      colourPreference: input.colourPreference ?? null,
      finishPreference: input.finishPreference ?? null,
      liningType: input.liningType,
      trackOrRodType: input.trackOrRodType ?? null,
      pleatStyle: input.pleatStyle ?? null,
      notes: input.notes ?? null,
    };
    this.fabricSelections.push(created);
    visit.fabricSelectionCount += 1;
    await this.auditLogsSource.record({
      actorId,
      action: 'FABRIC_SELECTION_CREATED',
      entityType: 'FabricSelection',
      entityId: created.id,
    });
    return created;
  }

  async updateFabricSelection(
    id: string,
    input: z.infer<typeof updateFabricSelectionSchema>,
    actorId: string,
  ) {
    const idx = this.fabricSelections.findIndex((f) => f.id === id);
    if (idx < 0) throw notFound('Fabric selection not found');
    const updated = { ...this.fabricSelections[idx], ...input };
    this.fabricSelections[idx] = updated;
    await this.auditLogsSource.record({
      actorId,
      action: 'FABRIC_SELECTION_UPDATED',
      entityType: 'FabricSelection',
      entityId: id,
    });
    return updated;
  }

  async deleteFabricSelection(id: string, actorId: string) {
    const idx = this.fabricSelections.findIndex((f) => f.id === id);
    if (idx < 0) throw notFound('Fabric selection not found');
    this.fabricSelections.splice(idx, 1);
    await this.auditLogsSource.record({
      actorId,
      action: 'FABRIC_SELECTION_DELETED',
      entityType: 'FabricSelection',
      entityId: id,
    });
  }

  async listQuotations(query: {
    page: number;
    limit: number;
    status?: string;
    customerId?: string;
    search?: string;
  }) {
    const qLower = query.search?.trim().toLowerCase();
    const filtered = this.quotations.filter((q) => {
      if (query.status && q.status !== query.status) return false;
      if (query.customerId && q.customerId !== query.customerId) return false;
      if (
        qLower &&
        !q.quoteNumber.toLowerCase().includes(qLower) &&
        !(q.notes ?? '').toLowerCase().includes(qLower)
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

  async createQuotation(input: z.infer<typeof createQuotationSchema>, actorId: string) {
    const installationChargeMinor = resolveChargeMinor(
      input.installationChargeMinor,
      input.installationChargeDecimal,
    );
    const additionalChargeMinor = resolveChargeMinor(
      input.additionalChargeMinor,
      input.additionalChargeDecimal,
    );
    const discountMinor = resolveChargeMinor(input.discountMinor, input.discountDecimal);
    const gstRatePercent = resolveGstPercent(input.gstRatePercent, input.taxRatePercent);

    const totals = calculateQuotationTotals({
      items: input.items,
      installationChargeMinor,
      additionalChargeMinor,
      discountMinor,
      gstRatePercent,
    });

    const id = crypto.randomUUID();
    const items: QuotationItemDto[] = input.items.map((item, idx) => ({
      id: crypto.randomUUID(),
      measurementId: item.measurementId ?? null,
      productVariantId: item.productVariantId ?? null,
      productName: item.productName ?? null,
      fabricSelectionNote: item.fabricSelectionNote ?? null,
      roomName: item.roomName ?? null,
      windowLabel: item.windowLabel ?? null,
      description: item.description,
      quantity: item.quantity,
      widthMm: item.widthMm ?? null,
      heightMm: item.heightMm ?? null,
      unitPriceMinor: totals.items[idx].unitPriceMinor,
      lineTotalMinor: totals.items[idx].lineTotalMinor,
    }));

    const validUntilDate = resolveValidUntilDate(input.validUntil, input.validDays);

    const created: QuotationDto = {
      id,
      quotationGroupId: id,
      parentQuotationId: null,
      revisionReason: null,
      quoteNumber: `NK-Q-2026-${String(this.quotations.length + 1).padStart(4, '0')}`,
      version: 1,
      customerId: input.customerId,
      siteVisitId: input.siteVisitId ?? null,
      status: 'DRAFT',
      subtotalMinor: totals.subtotalMinor,
      installationChargeMinor: totals.installationChargeMinor,
      additionalChargeMinor: totals.additionalChargeMinor,
      discountMinor: totals.discountMinor,
      taxableValueMinor: totals.taxableValueMinor,
      gstRatePercent: totals.gstRatePercent,
      taxMinor: totals.taxMinor,
      totalMinor: totals.totalMinor,
      validUntil: validUntilDate?.toISOString().slice(0, 10) ?? null,
      termsAndConditions: input.termsAndConditions ?? null,
      sharedAt: null,
      sharedChannel: null,
      notes: input.notes ?? null,
      items,
      createdAt: new Date().toISOString(),
    };
    this.quotations.unshift(created);
    await this.notificationsSource.queue({
      customerId: created.customerId,
      audience: 'INTERNAL',
      channel: 'WHATSAPP',
      templateKey: 'internal_quotation_pending',
      recipient: process.env.OPS_ALERT_WHATSAPP?.trim() || 'ops-team@nikkoo.internal',
      entityType: 'Quotation',
      entityId: created.id,
      payload: {
        quoteNumber: created.quoteNumber,
        version: created.version,
        totalInr: (created.totalMinor / 100).toFixed(2),
        status: created.status,
      },
    });
    await this.auditLogsSource.record({
      actorId,
      action: 'QUOTATION_CREATED',
      entityType: 'Quotation',
      entityId: created.id,
      changes: { quoteNumber: created.quoteNumber, totalMinor: totals.totalMinor },
    });
    return created;
  }

  async getQuotation(id: string) {
    const q = this.quotations.find((item) => item.id === id);
    if (!q) throw notFound('Quotation not found');
    return q;
  }

  async updateQuotation(
    id: string,
    input: z.infer<typeof updateQuotationSchema>,
    actorId: string,
  ) {
    const idx = this.quotations.findIndex((q) => q.id === id);
    if (idx < 0) throw notFound('Quotation not found');
    const existing = this.quotations[idx];
    if (ISSUED_QUOTATION_STATUSES.has(existing.status)) {
      throw new AppError(
        409,
        'QUOTATION_IMMUTABLE',
        'Issued quotation cannot be overwritten; create a revised version instead.',
      );
    }

    const nextRawItems = input.items ?? existing.items;
    const installationChargeMinor =
      input.installationChargeMinor !== undefined ||
      input.installationChargeDecimal !== undefined
        ? resolveChargeMinor(input.installationChargeMinor, input.installationChargeDecimal)
        : existing.installationChargeMinor;
    const additionalChargeMinor =
      input.additionalChargeMinor !== undefined ||
      input.additionalChargeDecimal !== undefined
        ? resolveChargeMinor(input.additionalChargeMinor, input.additionalChargeDecimal)
        : existing.additionalChargeMinor;
    const discountMinor =
      input.discountMinor !== undefined || input.discountDecimal !== undefined
        ? resolveChargeMinor(input.discountMinor, input.discountDecimal)
        : existing.discountMinor;
    const gstRatePercent =
      input.gstRatePercent !== undefined || input.taxRatePercent !== undefined
        ? resolveGstPercent(input.gstRatePercent, input.taxRatePercent)
        : existing.gstRatePercent;

    const totals = calculateQuotationTotals({
      items: nextRawItems,
      installationChargeMinor,
      additionalChargeMinor,
      discountMinor,
      gstRatePercent,
    });

    const updatedItems: QuotationItemDto[] = nextRawItems.map((item, i) => ({
      id: 'id' in item && typeof item.id === 'string' ? item.id : crypto.randomUUID(),
      measurementId: item.measurementId ?? null,
      productVariantId: item.productVariantId ?? null,
      productName: item.productName ?? null,
      fabricSelectionNote: item.fabricSelectionNote ?? null,
      roomName: item.roomName ?? null,
      windowLabel: item.windowLabel ?? null,
      description: item.description,
      quantity: item.quantity,
      widthMm: item.widthMm ?? null,
      heightMm: item.heightMm ?? null,
      unitPriceMinor: totals.items[i].unitPriceMinor,
      lineTotalMinor: totals.items[i].lineTotalMinor,
    }));

    const validUntil =
      input.validUntil !== undefined || input.validDays !== undefined
        ? resolveValidUntilDate(input.validUntil, input.validDays)?.toISOString().slice(0, 10) ??
          null
        : existing.validUntil;

    const updated: QuotationDto = {
      ...existing,
      ...(input.siteVisitId !== undefined ? { siteVisitId: input.siteVisitId } : {}),
      subtotalMinor: totals.subtotalMinor,
      installationChargeMinor: totals.installationChargeMinor,
      additionalChargeMinor: totals.additionalChargeMinor,
      discountMinor: totals.discountMinor,
      taxableValueMinor: totals.taxableValueMinor,
      gstRatePercent: totals.gstRatePercent,
      taxMinor: totals.taxMinor,
      totalMinor: totals.totalMinor,
      validUntil,
      ...(input.termsAndConditions !== undefined
        ? { termsAndConditions: input.termsAndConditions }
        : {}),
      ...(input.notes !== undefined ? { notes: input.notes } : {}),
      items: updatedItems,
    };
    this.quotations[idx] = updated;
    await this.auditLogsSource.record({
      actorId,
      action: 'QUOTATION_UPDATED',
      entityType: 'Quotation',
      entityId: id,
      changes: { totalMinor: updated.totalMinor },
    });
    return updated;
  }

  async reviseQuotation(
    id: string,
    input: z.infer<typeof reviseQuotationSchema>,
    actorId: string,
  ) {
    const source = await this.getQuotation(id);
    const groupId = source.quotationGroupId;
    const maxVersion = this.quotations
      .filter((q) => q.quotationGroupId === groupId)
      .reduce((max, q) => Math.max(max, q.version), source.version);
    const nextVersion = maxVersion + 1;

    const itemsToUse = input.items ?? source.items;
    const installationChargeMinor =
      input.installationChargeMinor !== undefined ||
      input.installationChargeDecimal !== undefined
        ? resolveChargeMinor(input.installationChargeMinor, input.installationChargeDecimal)
        : source.installationChargeMinor;
    const additionalChargeMinor =
      input.additionalChargeMinor !== undefined ||
      input.additionalChargeDecimal !== undefined
        ? resolveChargeMinor(input.additionalChargeMinor, input.additionalChargeDecimal)
        : source.additionalChargeMinor;
    const discountMinor =
      input.discountMinor !== undefined || input.discountDecimal !== undefined
        ? resolveChargeMinor(input.discountMinor, input.discountDecimal)
        : source.discountMinor;
    const gstRatePercent =
      input.gstRatePercent !== undefined || input.taxRatePercent !== undefined
        ? resolveGstPercent(input.gstRatePercent, input.taxRatePercent)
        : source.gstRatePercent;

    const totals = calculateQuotationTotals({
      items: itemsToUse,
      installationChargeMinor,
      additionalChargeMinor,
      discountMinor,
      gstRatePercent,
    });

    const validUntil =
      input.validUntil || input.validDays
        ? resolveValidUntilDate(input.validUntil, input.validDays)?.toISOString().slice(0, 10) ??
          null
        : source.validUntil;

    const revised: QuotationDto = {
      id: crypto.randomUUID(),
      quotationGroupId: groupId,
      parentQuotationId: source.id,
      revisionReason: input.revisionReason,
      quoteNumber: source.quoteNumber,
      version: nextVersion,
      customerId: source.customerId,
      siteVisitId: source.siteVisitId,
      status: 'DRAFT',
      subtotalMinor: totals.subtotalMinor,
      installationChargeMinor: totals.installationChargeMinor,
      additionalChargeMinor: totals.additionalChargeMinor,
      discountMinor: totals.discountMinor,
      taxableValueMinor: totals.taxableValueMinor,
      gstRatePercent: totals.gstRatePercent,
      taxMinor: totals.taxMinor,
      totalMinor: totals.totalMinor,
      validUntil,
      termsAndConditions:
        input.termsAndConditions !== undefined
          ? input.termsAndConditions
          : source.termsAndConditions,
      sharedAt: null,
      sharedChannel: null,
      notes: input.notes !== undefined ? input.notes : source.notes,
      items: itemsToUse.map((item, idx) => ({
        id: crypto.randomUUID(),
        measurementId: item.measurementId ?? null,
        productVariantId: item.productVariantId ?? null,
        productName: item.productName ?? null,
        fabricSelectionNote: item.fabricSelectionNote ?? null,
        roomName: item.roomName ?? null,
        windowLabel: item.windowLabel ?? null,
        description: item.description,
        quantity: item.quantity,
        widthMm: item.widthMm ?? null,
        heightMm: item.heightMm ?? null,
        unitPriceMinor: totals.items[idx].unitPriceMinor,
        lineTotalMinor: totals.items[idx].lineTotalMinor,
      })),
      createdAt: new Date().toISOString(),
    };
    this.quotations.unshift(revised);
    await this.auditLogsSource.record({
      actorId,
      action: 'QUOTATION_REVISED',
      entityType: 'Quotation',
      entityId: revised.id,
      changes: {
        parentQuotationId: source.id,
        version: revised.version,
        revisionReason: input.revisionReason,
      },
    });
    return revised;
  }

  async listQuotationRevisions(id: string) {
    const q = await this.getQuotation(id);
    return this.quotations
      .filter((item) => item.quotationGroupId === q.quotationGroupId)
      .sort((a, b) => b.version - a.version);
  }

  async shareQuotation(params: {
    id: string;
    channel: 'WHATSAPP' | 'EMAIL';
    customer: {
      fullName: string;
      phone?: string | null;
      whatsappPhone?: string | null;
      email?: string | null;
    };
    recipient?: string;
    message?: string;
    actorId: string;
  }): Promise<QuotationShareResultDto> {
    const idx = this.quotations.findIndex((q) => q.id === params.id);
    if (idx < 0) throw notFound('Quotation not found');
    const existing = this.quotations[idx];

    const recipient =
      params.recipient ??
      (params.channel === 'WHATSAPP'
        ? params.customer.whatsappPhone ?? params.customer.phone ?? ''
        : params.customer.email ?? '');

    if (!recipient) {
      throw badRequest(
        params.channel === 'WHATSAPP'
          ? 'Customer WhatsApp or phone number is missing'
          : 'Customer email address is missing',
      );
    }

    const updated: QuotationDto = {
      ...existing,
      status: existing.status === 'DRAFT' ? 'SENT' : existing.status,
      sharedAt: new Date().toISOString(),
      sharedChannel: params.channel,
    };
    this.quotations[idx] = updated;

    await this.notificationsSource.queue({
      customerId: updated.customerId,
      audience: 'CUSTOMER',
      channel: params.channel,
      templateKey: 'quotation_shared',
      recipient,
      entityType: 'Quotation',
      entityId: updated.id,
      payload: {
        customerName: params.customer.fullName,
        quoteNumber: updated.quoteNumber,
        version: updated.version,
        totalMinor: updated.totalMinor,
        totalInr: (updated.totalMinor / 100).toFixed(2),
        validUntil: updated.validUntil ?? '-',
      },
    });
    await this.auditLogsSource.record({
      actorId: params.actorId,
      action: 'QUOTATION_SHARED',
      entityType: 'Quotation',
      entityId: updated.id,
      changes: { channel: params.channel, recipient },
    });

    const msg = buildShareMessage(updated, params.message);
    const digits = (
      params.channel === 'WHATSAPP'
        ? recipient
        : params.customer.whatsappPhone ?? params.customer.phone ?? ''
    ).replace(/\D/g, '');
    const normalizedPhone = digits.length === 10 ? `91${digits}` : digits;
    const emailTarget =
      params.channel === 'EMAIL' ? recipient : params.customer.email ?? '';
    const subject = `Nikkoo Curtains Quotation ${updated.quoteNumber} (v${updated.version})`;

    return {
      quotation: updated,
      channel: params.channel,
      recipient,
      whatsappUrl: normalizedPhone
        ? `https://wa.me/${normalizedPhone}?text=${encodeURIComponent(msg)}`
        : `https://wa.me/?text=${encodeURIComponent(msg)}`,
      mailtoUrl: `mailto:${encodeURIComponent(emailTarget)}?subject=${encodeURIComponent(subject)}&body=${encodeURIComponent(msg)}`,
      pdfPath: `/api/v1/quotations/${updated.id}/pdf`,
    };
  }

  async updateQuotationStatus(
    id: string,
    input: z.infer<typeof updateQuotationStatusSchema>,
    actorId: string,
  ) {
    const idx = this.quotations.findIndex((q) => q.id === id);
    if (idx < 0) throw notFound('Quotation not found');
    const updated: QuotationDto = { ...this.quotations[idx], status: input.status };
    this.quotations[idx] = updated;
    if (input.status === 'SENT') {
      await this.notificationsSource.queue({
        customerId: updated.customerId,
        channel: 'WHATSAPP',
        templateKey: 'quotation_ready',
        recipient: '+919800000000',
        entityType: 'Quotation',
        entityId: updated.id,
      });
    }
    await this.auditLogsSource.record({
      actorId,
      action: 'QUOTATION_STATUS_UPDATED',
      entityType: 'Quotation',
      entityId: id,
      changes: { status: input.status },
    });
    return updated;
  }

  async listOrders(query: {
    page: number;
    limit: number;
    status?: string;
    installerId?: string;
    customerId?: string;
  }) {
    const filtered = this.orders.filter((o) => {
      if (query.status && o.status !== query.status) return false;
      if (query.installerId && o.installerId !== query.installerId) return false;
      if (query.customerId && o.customerId !== query.customerId) return false;
      return true;
    });
    const start = (query.page - 1) * query.limit;
    return {
      items: filtered.slice(start, start + query.limit),
      meta: buildPaginationMeta(filtered.length, query.page, query.limit),
    };
  }

  async getOrder(id: string) {
    const o = this.orders.find((item) => item.id === id);
    if (!o) throw notFound('Order not found');
    return o;
  }

  async listOrderPayments(orderId: string) {
    await this.getOrder(orderId);
    return this.payments.filter((p) => p.orderId === orderId);
  }

  async createOrderFromQuotation(quotationId: string, actorId: string) {
    const quotation = await this.getQuotation(quotationId);
    if (quotation.status !== 'APPROVED') {
      throw badRequest('Only APPROVED quotations can be converted to orders');
    }
    if (this.orders.some((o) => o.quotationId === quotationId)) {
      throw new AppError(409, 'CONFLICT', 'Order already exists for this quotation');
    }
    const created: OrderDto = {
      id: crypto.randomUUID(),
      orderNumber: `NK-O-2026-${String(this.orders.length + 1).padStart(4, '0')}`,
      quotationId: quotation.id,
      customerId: quotation.customerId,
      installerId: null,
      status: 'CONFIRMED',
      totalMinor: quotation.totalMinor,
      paidMinor: 0,
      remainingBalanceMinor: quotation.totalMinor,
      installationDate: null,
      installedAt: null,
      handoverAt: null,
      handoverReceivedBy: null,
      handoverNotes: null,
      notes: null,
      createdAt: new Date().toISOString(),
    };
    this.orders.unshift(created);
    const totalInr = (created.totalMinor / 100).toFixed(2);
    await this.notificationsSource.queue({
      customerId: quotation.customerId,
      audience: 'CUSTOMER',
      channel: 'WHATSAPP',
      templateKey: 'order_confirmation',
      recipient: '+919800000000',
      entityType: 'Order',
      entityId: created.id,
      payload: {
        customerName: 'Customer',
        orderNumber: created.orderNumber,
        totalInr,
      },
    });
    await this.notificationsSource.queue({
      customerId: quotation.customerId,
      audience: 'INTERNAL',
      channel: 'WHATSAPP',
      templateKey: 'internal_order_approval',
      recipient: process.env.OPS_ALERT_WHATSAPP?.trim() || 'ops-team@nikkoo.internal',
      entityType: 'Order',
      entityId: created.id,
      payload: {
        orderNumber: created.orderNumber,
        quoteNumber: quotation.quoteNumber,
        totalInr,
      },
    });
    await this.auditLogsSource.record({
      actorId,
      action: 'ORDER_CREATED',
      entityType: 'Order',
      entityId: created.id,
    });
    return created;
  }

  async updateOrderStatus(
    id: string,
    input: z.infer<typeof updateOrderStatusSchema>,
    actorId: string,
  ) {
    const idx = this.orders.findIndex((o) => o.id === id);
    if (idx < 0) throw notFound('Order not found');
    const current = this.orders[idx];
    const nowIso = new Date().toISOString();
    const isInstallDone =
      input.status === 'INSTALLATION_COMPLETED' || input.status === 'INSTALLED';
    const isHandoverDone = input.status === 'CLOSED' || input.status === 'COMPLETED';
    const updated: OrderDto = {
      ...current,
      status: input.status,
      ...(input.installerId !== undefined ? { installerId: input.installerId } : {}),
      ...(input.installationDate !== undefined
        ? { installationDate: input.installationDate }
        : {}),
      ...(isInstallDone && !current.installedAt ? { installedAt: nowIso } : {}),
      ...(isHandoverDone && !current.handoverAt ? { handoverAt: nowIso } : {}),
      ...(input.handoverReceivedBy !== undefined
        ? { handoverReceivedBy: input.handoverReceivedBy }
        : {}),
      ...(input.handoverNotes !== undefined
        ? { handoverNotes: input.handoverNotes }
        : {}),
      ...(input.notes !== undefined ? { notes: input.notes } : {}),
    };
    this.orders[idx] = updated;
    if (input.status === 'INSTALLATION_SCHEDULED' || isInstallDone) {
      await this.notificationsSource.queue({
        customerId: updated.customerId,
        audience: 'CUSTOMER',
        channel: 'WHATSAPP',
        templateKey: isInstallDone
          ? 'installation_completion'
          : 'installation_scheduling',
        recipient: '+919800000000',
        entityType: 'Order',
        entityId: updated.id,
        payload: {
          customerName: 'Customer',
          orderNumber: updated.orderNumber,
          installationDate: updated.installationDate ?? 'TBD',
        },
      });
    }
    await this.auditLogsSource.record({
      actorId,
      action: 'ORDER_STATUS_UPDATED',
      entityType: 'Order',
      entityId: id,
      changes: input,
    });
    return updated;
  }

  async recordPayment(
    orderId: string,
    input: z.infer<typeof recordPaymentSchema>,
    actorId: string,
  ) {
    const idx = this.orders.findIndex((o) => o.id === orderId);
    if (idx < 0) throw notFound('Order not found');
    const payment: PaymentRecordDto = {
      id: crypto.randomUUID(),
      orderId,
      amountMinor: input.amountMinor,
      method: input.method,
      reference: input.reference ?? null,
      paidAt: new Date().toISOString(),
    };
    this.payments.push(payment);
    const nextPaid = this.orders[idx].paidMinor + input.amountMinor;
    const updatedOrder: OrderDto = {
      ...this.orders[idx],
      paidMinor: nextPaid,
      remainingBalanceMinor: Math.max(0, this.orders[idx].totalMinor - nextPaid),
    };
    this.orders[idx] = updatedOrder;
    await this.auditLogsSource.record({
      actorId,
      action: 'ORDER_PAYMENT_RECORDED',
      entityType: 'Order',
      entityId: orderId,
      changes: { amountMinor: input.amountMinor },
    });
    return { payment, order: updatedOrder };
  }

  async listNotifications(query: {
    page: number;
    limit: number;
    channel?: string;
    audience?: string;
    status?: string;
    entityType?: string;
  }) {
    const logs = this.notificationsSource.logs ?? [];
    const filtered = logs.filter((n) => {
      if (query.channel && n.channel !== query.channel) return false;
      if (query.audience && n.audience !== query.audience) return false;
      if (query.status && n.status !== query.status) return false;
      if (query.entityType && n.entityType !== query.entityType) return false;
      return true;
    });
    const start = (query.page - 1) * query.limit;
    return {
      items: filtered.slice(start, start + query.limit),
      meta: buildPaginationMeta(filtered.length, query.page, query.limit),
    };
  }

  async runReminderSweep(params: {
    reminderWindowHours: number;
    actorId: string;
    appointments?: Array<{
      id: string;
      bookingReference: string;
      customerId: string;
      customerName?: string;
      customerPhone?: string | null;
      customerWhatsapp?: string | null;
      assignedToId: string | null;
      scheduledDate: string;
      timeSlot: string;
      address: string;
      propertyLocation: string;
      status: string;
    }>;
    customersById?: Map<
      string,
      {
        fullName: string;
        phone: string;
        whatsappPhone: string | null;
        email: string | null;
        whatsappOptIn?: boolean;
        emailOptIn?: boolean;
        preferredChannel?: 'WHATSAPP' | 'EMAIL';
      }
    >;
  }) {
    const opsRecipient =
      process.env.OPS_ALERT_WHATSAPP?.trim() || 'ops-team@nikkoo.internal';
    let queuedCount = 0;

    for (const appt of params.appointments ?? []) {
      if (!['CONFIRMED', 'ASSIGNED', 'RESCHEDULED'].includes(appt.status)) continue;
      const cust = params.customersById?.get(appt.customerId);
      const useEmail =
        cust?.preferredChannel === 'EMAIL' && Boolean(cust.email);
      const recipient = useEmail
        ? cust!.email!
        : appt.customerWhatsapp ?? cust?.whatsappPhone ?? cust?.phone ?? '+919800000000';
      const optedIn = cust
        ? useEmail
          ? cust.emailOptIn
          : cust.whatsappOptIn
        : undefined;
      await this.notificationsSource.queue({
        customerId: appt.customerId,
        audience: 'CUSTOMER',
        channel: useEmail ? 'EMAIL' : 'WHATSAPP',
        templateKey: 'appointment_reminder',
        recipient,
        entityType: 'ConsultationAppointment',
        entityId: appt.id,
        dedupeKey: `reminder:customer:${appt.id}:${appt.scheduledDate}`,
        customerOptedIn: optedIn,
        payload: {
          customerName: cust?.fullName ?? appt.customerName ?? 'Customer',
          bookingReference: appt.bookingReference,
          scheduledDate: appt.scheduledDate,
          timeSlot: appt.timeSlot,
        },
      });
      await this.notificationsSource.queue({
        customerId: appt.customerId,
        audience: 'INTERNAL',
        channel: 'WHATSAPP',
        templateKey: 'internal_upcoming_site_visit',
        recipient: opsRecipient,
        entityType: 'ConsultationAppointment',
        entityId: appt.id,
        dedupeKey: `reminder:internal:${appt.id}:${appt.scheduledDate}`,
        payload: {
          bookingReference: appt.bookingReference,
          scheduledDate: appt.scheduledDate,
          timeSlot: appt.timeSlot,
          address: `${appt.address}, ${appt.propertyLocation}`,
        },
      });
      queuedCount += 2;
    }

    for (const visit of this.siteVisits.filter((v) => v.status === 'IN_PROGRESS')) {
      await this.notificationsSource.queue({
        audience: 'INTERNAL',
        channel: 'WHATSAPP',
        templateKey: 'internal_site_visit_pending',
        recipient: opsRecipient,
        entityType: 'SiteVisit',
        entityId: visit.id,
        dedupeKey: `pending_visit:${visit.id}`,
        payload: { appointmentId: visit.appointmentId, surveyorId: visit.surveyorId },
      });
      queuedCount += 1;
    }

    for (const order of this.orders.filter(
      (o) => o.status === 'READY_FOR_INSTALL' || o.status === 'CONFIRMED',
    )) {
      await this.notificationsSource.queue({
        customerId: order.customerId,
        audience: 'INTERNAL',
        channel: 'WHATSAPP',
        templateKey: 'internal_installation_pending',
        recipient: opsRecipient,
        entityType: 'Order',
        entityId: order.id,
        dedupeKey: `pending_install:${order.id}:${order.status}`,
        payload: { orderNumber: order.orderNumber, status: order.status },
      });
      queuedCount += 1;
    }

    for (const q of this.quotations.filter((qt) =>
      ['DRAFT', 'SENT', 'VIEWED'].includes(qt.status),
    )) {
      await this.notificationsSource.queue({
        customerId: q.customerId,
        audience: 'INTERNAL',
        channel: 'WHATSAPP',
        templateKey: 'internal_quotation_pending',
        recipient: opsRecipient,
        entityType: 'Quotation',
        entityId: q.id,
        dedupeKey: `pending_quote:${q.id}:${q.status}`,
        payload: {
          quoteNumber: q.quoteNumber,
          version: q.version,
          totalInr: (q.totalMinor / 100).toFixed(2),
          status: q.status,
        },
      });
      queuedCount += 1;
    }

    await this.auditLogsSource.record({
      actorId: params.actorId,
      action: 'NOTIFICATION_REMINDER_SWEEP',
      entityType: 'NotificationLog',
      entityId: 'sweep',
      changes: { queuedCount },
    });
    return { queuedCount };
  }

  async listAuditLogs(query: {
    page: number;
    limit: number;
    entityType?: string;
    actorId?: string;
    action?: string;
  }) {
    const filtered = this.auditLogsSource.entries.filter((a) => {
      if (query.entityType && a.entityType !== query.entityType) return false;
      if (query.actorId && a.actorId !== query.actorId) return false;
      if (query.action && a.action !== query.action) return false;
      return true;
    });
    const start = (query.page - 1) * query.limit;
    return {
      items: filtered.slice(start, start + query.limit),
      meta: buildPaginationMeta(filtered.length, query.page, query.limit),
    };
  }
}
