import crypto from 'node:crypto';
import { AppError, badRequest, notFound } from '../../utils/app-error.js';
import type { CreateBookingInput } from './booking.schemas.js';
import type { BookingRepository } from './booking.repository.js';
import type { PublicBookingDto, StoredBookingRecord } from './booking.types.js';

const MAX_BOOKINGS_PER_SLOT = 5;
const MAX_ADVANCE_DAYS = 60;

export function maskPhoneNumber(phone: string): string {
  if (phone.length < 8) return '****';
  return `${phone.slice(0, 5)}****${phone.slice(-4)}`;
}

function generateBookingReference(date: Date): string {
  const y = date.getUTCFullYear();
  const m = String(date.getUTCMonth() + 1).padStart(2, '0');
  const d = String(date.getUTCDate()).padStart(2, '0');
  const rand = crypto.randomBytes(3).toString('hex').toUpperCase();
  return `NK-BK-${y}${m}${d}-${rand}`;
}

function statusLabelFor(status: StoredBookingRecord['status']): string {
  return switchStatusLabel(status);
}

function switchStatusLabel(status: StoredBookingRecord['status']): string {
  switch (status) {
    case 'REQUESTED':
      return 'Request received — pending availability check';
    case 'CONFIRMED':
      return 'Appointment confirmed';
    case 'ASSIGNED':
      return 'Specialist assigned';
    case 'COMPLETED':
      return 'Visit completed';
    case 'RESCHEDULED':
      return 'Rescheduled';
    case 'CANCELLED':
      return 'Cancelled';
  }
}

export class BookingService {
  constructor(private readonly repository: BookingRepository) {}

  async createBooking(
    input: CreateBookingInput,
    idempotencyKey: string | null,
  ): Promise<{ booking: PublicBookingDto; replayed: boolean }> {
    if (idempotencyKey) {
      const existing = await this.repository.findByIdempotencyKey(idempotencyKey);
      if (existing) {
        return { booking: this._toPublicDto(existing), replayed: true };
      }
    }

    const scheduledDate = this._validateAndParseDate(input.preferredDate);

    const duplicate = await this.repository.findActiveDuplicate(
      input.mobileNumber,
      scheduledDate,
      input.preferredTimeSlot,
    );
    if (duplicate) {
      throw new AppError(
        409,
        'DUPLICATE_BOOKING',
        `A consultation request already exists for this date and time slot (Ref: ${duplicate.bookingReference}).`,
      );
    }

    const slotCount = await this.repository.countSlotBookings(
      scheduledDate,
      input.preferredTimeSlot,
    );
    if (slotCount >= MAX_BOOKINGS_PER_SLOT) {
      throw new AppError(
        409,
        'SLOT_UNAVAILABLE',
        'That time slot is currently full. Please select another date or time window.',
      );
    }

    const bookingReference = generateBookingReference(new Date());
    const roomPhotoKeys = input.roomPhotoTokens.map((token) => `uploads/${token}`);

    const saved = await this.repository.createBooking({
      bookingReference,
      idempotencyKey,
      data: input,
      scheduledDate,
      roomPhotoKeys,
    });

    return { booking: this._toPublicDto(saved), replayed: false };
  }

  async getByReference(reference: string): Promise<PublicBookingDto> {
    const record = await this.repository.findByReference(reference);
    if (!record) {
      throw notFound(`No booking found for reference "${reference}"`);
    }
    return this._toPublicDto(record);
  }

  private _validateAndParseDate(isoDate: string): Date {
    const parsed = new Date(`${isoDate}T00:00:00.000Z`);
    if (Number.isNaN(parsed.getTime())) {
      throw badRequest('Invalid preferred date');
    }

    const now = new Date();
    const todayUtc = Date.UTC(now.getUTCFullYear(), now.getUTCMonth(), now.getUTCDate());
    const minUtc = todayUtc; // allow today/tomorrow based on local tz offset safety
    const maxUtc = todayUtc + MAX_ADVANCE_DAYS * 24 * 60 * 60 * 1000;

    if (parsed.getTime() < minUtc) {
      throw badRequest('Preferred appointment date cannot be in the past');
    }
    if (parsed.getTime() > maxUtc) {
      throw badRequest(`Preferred appointment date must be within ${MAX_ADVANCE_DAYS} days`);
    }

    return parsed;
  }

  private _toPublicDto(record: StoredBookingRecord): PublicBookingDto {
    return {
      bookingReference: record.bookingReference,
      status: record.status,
      statusLabel: statusLabelFor(record.status),
      fullName: record.fullName,
      maskedMobile: maskPhoneNumber(record.mobileNumber),
      maskedWhatsapp: maskPhoneNumber(record.whatsappNumber),
      propertyLocation: record.propertyLocation,
      dwellingType: record.dwellingType,
      homeStage: record.homeStage,
      roomCount: record.roomCount,
      productInterests: record.productInterests,
      preferredDate: record.preferredDate.toISOString().slice(0, 10),
      preferredTimeSlot: record.preferredTimeSlot,
      approximateBudget: record.approximateBudget,
      roomPhotoCount: record.roomPhotoKeys.length,
      preparedNotification: {
        channel: 'WHATSAPP',
        templateKey: 'consultation_requested',
        status: 'PENDING',
        recipientPreview: maskPhoneNumber(record.whatsappNumber),
      },
      createdAt: record.createdAt.toISOString(),
    };
  }
}
