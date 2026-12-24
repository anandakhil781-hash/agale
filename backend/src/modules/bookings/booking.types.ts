export type DwellingType = 'APARTMENT' | 'INDEPENDENT_HOUSE' | 'VILLA';
export type HomeStage = 'NEW_HOUSE' | 'EXISTING_HOUSE' | 'RENOVATION';
export type BookingStatus =
  | 'REQUESTED'
  | 'CONFIRMED'
  | 'ASSIGNED'
  | 'COMPLETED'
  | 'RESCHEDULED'
  | 'CANCELLED';

export interface PreparedNotificationSummary {
  channel: 'WHATSAPP' | 'EMAIL';
  templateKey: string;
  status: 'PENDING';
  recipientPreview: string;
}

/** Public-facing DTO intentionally omitting internal DB UUIDs (id, customerId, leadId). */
export interface PublicBookingDto {
  bookingReference: string;
  status: BookingStatus;
  statusLabel: string;
  fullName: string;
  maskedMobile: string;
  maskedWhatsapp: string;
  propertyLocation: string;
  dwellingType: DwellingType;
  homeStage: HomeStage;
  roomCount: number;
  productInterests: string[];
  preferredDate: string;
  preferredTimeSlot: string;
  approximateBudget: string | null;
  roomPhotoCount: number;
  preparedNotification: PreparedNotificationSummary;
  createdAt: string;
}

export interface StoredBookingRecord {
  bookingReference: string;
  idempotencyKey: string | null;
  fullName: string;
  mobileNumber: string;
  whatsappNumber: string;
  email: string | null;
  propertyLocation: string;
  completeAddress: string;
  dwellingType: DwellingType;
  homeStage: HomeStage;
  roomCount: number;
  productInterests: string[];
  preferredDate: Date;
  preferredTimeSlot: string;
  additionalComments: string | null;
  approximateBudget: string | null;
  designReferences: string | null;
  roomPhotoKeys: string[];
  consentAccepted: boolean;
  status: BookingStatus;
  createdAt: Date;
}
