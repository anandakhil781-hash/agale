import type { PrismaClient } from '@prisma/client';
import type { CreateBookingInput } from './booking.schemas.js';
import type { StoredBookingRecord } from './booking.types.js';

export interface CreateBookingPersistenceInput {
  bookingReference: string;
  idempotencyKey: string | null;
  data: CreateBookingInput;
  scheduledDate: Date;
  roomPhotoKeys: string[];
}

export interface BookingRepository {
  findByIdempotencyKey(idempotencyKey: string): Promise<StoredBookingRecord | null>;
  findActiveDuplicate(
    mobileNumber: string,
    scheduledDate: Date,
    timeSlot: string,
  ): Promise<StoredBookingRecord | null>;
  countSlotBookings(scheduledDate: Date, timeSlot: string): Promise<number>;
  createBooking(input: CreateBookingPersistenceInput): Promise<StoredBookingRecord>;
  findByReference(reference: string): Promise<StoredBookingRecord | null>;
}

export class PrismaBookingRepository implements BookingRepository {
  constructor(private readonly prisma: PrismaClient) {}

  async findByIdempotencyKey(idempotencyKey: string): Promise<StoredBookingRecord | null> {
    const row = await this.prisma.consultationAppointment.findUnique({
      where: { idempotencyKey },
      include: { customer: true },
    });
    return row ? this._mapRow(row) : null;
  }

  async findActiveDuplicate(
    mobileNumber: string,
    scheduledDate: Date,
    timeSlot: string,
  ): Promise<StoredBookingRecord | null> {
    const row = await this.prisma.consultationAppointment.findFirst({
      where: {
        scheduledDate,
        timeSlot,
        status: { not: 'CANCELLED' },
        customer: { phone: mobileNumber },
      },
      include: { customer: true },
    });
    return row ? this._mapRow(row) : null;
  }

  countSlotBookings(scheduledDate: Date, timeSlot: string): Promise<number> {
    return this.prisma.consultationAppointment.count({
      where: {
        scheduledDate,
        timeSlot,
        status: { not: 'CANCELLED' },
      },
    });
  }

  async createBooking(input: CreateBookingPersistenceInput): Promise<StoredBookingRecord> {
    const { data } = input;

    const created = await this.prisma.$transaction(async (tx) => {
      const now = new Date();
      const customer = await tx.customer.upsert({
        where: { phone: data.mobileNumber },
        update: {
          fullName: data.fullName,
          whatsappPhone: data.whatsappNumber,
          ...(data.email ? { email: data.email } : {}),
          addressLine1: data.completeAddress,
          city: data.propertyLocation,
          whatsappOptIn: data.consentAccepted,
          ...(data.email ? { emailOptIn: data.consentAccepted } : {}),
          consentAcceptedAt: data.consentAccepted ? now : undefined,
          communicationUpdatedAt: now,
        },
        create: {
          fullName: data.fullName,
          phone: data.mobileNumber,
          whatsappPhone: data.whatsappNumber,
          email: data.email ?? null,
          addressLine1: data.completeAddress,
          city: data.propertyLocation,
          whatsappOptIn: data.consentAccepted,
          emailOptIn: Boolean(data.email && data.consentAccepted),
          preferredChannel: 'WHATSAPP',
          consentAcceptedAt: data.consentAccepted ? now : null,
          communicationUpdatedAt: now,
        },
      });

      const lead = await tx.lead.create({
        data: {
          customerId: customer.id,
          source: 'WEBSITE_BOOKING',
          status: 'CONSULTATION_BOOKED',
          notes: data.additionalComments ?? null,
        },
      });

      const appointment = await tx.consultationAppointment.create({
        data: {
          bookingReference: input.bookingReference,
          idempotencyKey: input.idempotencyKey,
          leadId: lead.id,
          customerId: customer.id,
          scheduledDate: input.scheduledDate,
          timeSlot: data.preferredTimeSlot,
          propertyLocation: data.propertyLocation,
          address: data.completeAddress,
          city: data.propertyLocation,
          propertyType: data.dwellingType,
          homeStage: data.homeStage,
          roomCount: data.roomCount,
          productInterests: data.productInterests,
          approximateBudget: data.approximateBudget ?? null,
          designReferences: data.designReferences ?? null,
          roomPhotoKeys: input.roomPhotoKeys,
          consentAccepted: data.consentAccepted,
          consentAcceptedAt: now,
          status: 'REQUESTED',
          customerNotes: data.additionalComments ?? null,
        },
        include: { customer: true },
      });

      await tx.notificationLog.createMany({
        data: [
          {
            customerId: customer.id,
            audience: 'CUSTOMER',
            channel: 'WHATSAPP',
            templateKey: 'booking_confirmation',
            recipient: data.whatsappNumber,
            entityType: 'ConsultationAppointment',
            entityId: appointment.id,
            dedupeKey: `WHATSAPP:booking_confirmation:ConsultationAppointment:${appointment.id}`,
            status: data.consentAccepted ? 'PENDING' : 'SKIPPED_OPT_OUT',
            payload: {
              bookingReference: input.bookingReference,
              customerName: data.fullName,
              preferredDate: data.preferredDate,
              preferredTimeSlot: data.preferredTimeSlot,
              propertyLocation: data.propertyLocation,
            },
          },
          {
            customerId: customer.id,
            audience: 'INTERNAL',
            channel: 'WHATSAPP',
            templateKey: 'internal_new_lead',
            recipient: process.env.OPS_ALERT_WHATSAPP?.trim() || 'ops-team@nikkoo.internal',
            entityType: 'Lead',
            entityId: lead.id,
            dedupeKey: `INTERNAL:internal_new_lead:Lead:${lead.id}`,
            status: 'PENDING',
            payload: {
              customerName: data.fullName,
              propertyLocation: data.propertyLocation,
              source: 'WEBSITE_BOOKING',
              productInterests: data.productInterests.join(', '),
            },
          },
          {
            customerId: customer.id,
            audience: 'INTERNAL',
            channel: 'WHATSAPP',
            templateKey: 'internal_new_appointment',
            recipient: process.env.OPS_ALERT_WHATSAPP?.trim() || 'ops-team@nikkoo.internal',
            entityType: 'ConsultationAppointment',
            entityId: appointment.id,
            dedupeKey: `INTERNAL:internal_new_appointment:ConsultationAppointment:${appointment.id}`,
            status: 'PENDING',
            payload: {
              bookingReference: input.bookingReference,
              preferredDate: data.preferredDate,
              preferredTimeSlot: data.preferredTimeSlot,
              propertyLocation: data.propertyLocation,
            },
          },
        ],
      });

      return appointment;
    });

    return this._mapRow(created);
  }

  async findByReference(reference: string): Promise<StoredBookingRecord | null> {
    const row = await this.prisma.consultationAppointment.findUnique({
      where: { bookingReference: reference },
      include: { customer: true },
    });
    return row ? this._mapRow(row) : null;
  }

  private _mapRow(row: {
    bookingReference: string;
    idempotencyKey: string | null;
    scheduledDate: Date;
    timeSlot: string;
    propertyLocation: string;
    address: string;
    propertyType: string;
    homeStage: string;
    roomCount: number;
    productInterests: string[];
    approximateBudget: string | null;
    designReferences: string | null;
    roomPhotoKeys: string[];
    consentAccepted: boolean;
    status: string;
    customerNotes: string | null;
    createdAt: Date;
    customer: {
      fullName: string;
      phone: string;
      whatsappPhone: string | null;
      email: string | null;
    };
  }): StoredBookingRecord {
    return {
      bookingReference: row.bookingReference,
      idempotencyKey: row.idempotencyKey,
      fullName: row.customer.fullName,
      mobileNumber: row.customer.phone,
      whatsappNumber: row.customer.whatsappPhone ?? row.customer.phone,
      email: row.customer.email,
      propertyLocation: row.propertyLocation,
      completeAddress: row.address,
      dwellingType: row.propertyType as StoredBookingRecord['dwellingType'],
      homeStage: row.homeStage as StoredBookingRecord['homeStage'],
      roomCount: row.roomCount,
      productInterests: row.productInterests,
      preferredDate: row.scheduledDate,
      preferredTimeSlot: row.timeSlot,
      additionalComments: row.customerNotes,
      approximateBudget: row.approximateBudget,
      designReferences: row.designReferences,
      roomPhotoKeys: row.roomPhotoKeys,
      consentAccepted: row.consentAccepted,
      status: row.status as StoredBookingRecord['status'],
      createdAt: row.createdAt,
    };
  }
}

export class InMemoryBookingRepository implements BookingRepository {
  private readonly records: StoredBookingRecord[] = [];

  async findByIdempotencyKey(idempotencyKey: string): Promise<StoredBookingRecord | null> {
    return this.records.find((r) => r.idempotencyKey === idempotencyKey) ?? null;
  }

  async findActiveDuplicate(
    mobileNumber: string,
    scheduledDate: Date,
    timeSlot: string,
  ): Promise<StoredBookingRecord | null> {
    const targetDay = scheduledDate.toISOString().slice(0, 10);
    return (
      this.records.find(
        (r) =>
          r.mobileNumber === mobileNumber &&
          r.preferredDate.toISOString().slice(0, 10) === targetDay &&
          r.preferredTimeSlot === timeSlot &&
          r.status !== 'CANCELLED',
      ) ?? null
    );
  }

  async countSlotBookings(scheduledDate: Date, timeSlot: string): Promise<number> {
    const targetDay = scheduledDate.toISOString().slice(0, 10);
    return this.records.filter(
      (r) =>
        r.preferredDate.toISOString().slice(0, 10) === targetDay &&
        r.preferredTimeSlot === timeSlot &&
        r.status !== 'CANCELLED',
    ).length;
  }

  async createBooking(input: CreateBookingPersistenceInput): Promise<StoredBookingRecord> {
    const record: StoredBookingRecord = {
      bookingReference: input.bookingReference,
      idempotencyKey: input.idempotencyKey,
      fullName: input.data.fullName,
      mobileNumber: input.data.mobileNumber,
      whatsappNumber: input.data.whatsappNumber,
      email: input.data.email ?? null,
      propertyLocation: input.data.propertyLocation,
      completeAddress: input.data.completeAddress,
      dwellingType: input.data.dwellingType,
      homeStage: input.data.homeStage,
      roomCount: input.data.roomCount,
      productInterests: [...input.data.productInterests],
      preferredDate: input.scheduledDate,
      preferredTimeSlot: input.data.preferredTimeSlot,
      additionalComments: input.data.additionalComments ?? null,
      approximateBudget: input.data.approximateBudget ?? null,
      designReferences: input.data.designReferences ?? null,
      roomPhotoKeys: [...input.roomPhotoKeys],
      consentAccepted: input.data.consentAccepted,
      status: 'REQUESTED',
      createdAt: new Date(),
    };
    this.records.push(record);
    return record;
  }

  async findByReference(reference: string): Promise<StoredBookingRecord | null> {
    return this.records.find((r) => r.bookingReference === reference) ?? null;
  }
}
