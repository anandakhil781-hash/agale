import { z } from 'zod';

export const measurementUnitSchema = z.enum(['MM', 'CM', 'INCHES', 'FEET']);
export type MeasurementUnitValue = z.infer<typeof measurementUnitSchema>;

export function convertToMm(value: number, unit: MeasurementUnitValue): number {
  switch (unit) {
    case 'MM':
      return Math.round(value);
    case 'CM':
      return Math.round(value * 10);
    case 'INCHES':
      return Math.round(value * 25.4);
    case 'FEET':
      return Math.round(value * 304.8);
  }
}

export const createSiteVisitSchema = z.object({
  appointmentId: z.string().min(1),
  markArrived: z.boolean().default(true),
  customerPreferences: z.string().trim().max(1500).optional(),
  budgetExpectation: z.string().trim().max(200).optional(),
  summaryNotes: z.string().trim().max(1500).optional(),
});

export const updateSiteVisitSchema = z.object({
  markArrived: z.boolean().optional(),
  customerPreferences: z.string().trim().max(1500).nullable().optional(),
  budgetExpectation: z.string().trim().max(200).nullable().optional(),
  summaryNotes: z.string().trim().max(1500).nullable().optional(),
});

export const submitSiteVisitSchema = z.object({
  customerPreferences: z.string().trim().max(1500).optional(),
  budgetExpectation: z.string().trim().max(200).optional(),
  summaryNotes: z.string().trim().max(1500).optional(),
});

export const createMeasurementSchema = z
  .object({
    siteVisitId: z.string().min(1),
    roomName: z.string().trim().min(1).max(100),
    windowLabel: z.string().trim().min(1).max(100),
    productRequirement: z.string().trim().min(1).max(100).default('Curtains'),
    unit: measurementUnitSchema.default('MM'),
    widthValue: z.coerce.number().positive().optional(),
    heightValue: z.coerce.number().positive().optional(),
    widthMm: z.coerce.number().int().min(100).max(20000).optional(),
    heightMm: z.coerce.number().int().min(100).max(15000).optional(),
    mountType: z.enum(['INSIDE', 'OUTSIDE', 'CEILING']).default('OUTSIDE'),
    preferredProductId: z.string().min(1).nullable().optional(),
    preferredVariantId: z.string().min(1).nullable().optional(),
    motorized: z.boolean().default(false),
    fullnessRatio: z.number().min(1).max(4).nullable().optional(),
    notes: z.string().trim().max(1000).optional(),
    photoKeys: z.array(z.string().min(1)).max(10).default([]),
  })
  .refine(
    (data) =>
      (data.widthValue !== undefined && data.heightValue !== undefined) ||
      (data.widthMm !== undefined && data.heightMm !== undefined),
    { message: 'Width and height measurements are required' },
  );

export const updateMeasurementSchema = z.object({
  roomName: z.string().trim().min(1).max(100).optional(),
  windowLabel: z.string().trim().min(1).max(100).optional(),
  productRequirement: z.string().trim().min(1).max(100).optional(),
  unit: measurementUnitSchema.optional(),
  widthValue: z.coerce.number().positive().optional(),
  heightValue: z.coerce.number().positive().optional(),
  widthMm: z.coerce.number().int().min(100).max(20000).optional(),
  heightMm: z.coerce.number().int().min(100).max(15000).optional(),
  mountType: z.enum(['INSIDE', 'OUTSIDE', 'CEILING']).optional(),
  motorized: z.boolean().optional(),
  fullnessRatio: z.number().min(1).max(4).nullable().optional(),
  notes: z.string().trim().max(1000).nullable().optional(),
});

export const createFabricSelectionSchema = z
  .object({
    siteVisitId: z.string().min(1),
    measurementId: z.string().min(1).nullable().optional(),
    productId: z.string().min(1).nullable().optional(),
    productVariantId: z.string().min(1).nullable().optional(),
    roomName: z.string().trim().min(1).max(100),
    fabricName: z.string().trim().min(1).max(160).optional(),
    colourPreference: z.string().trim().max(120).optional(),
    finishPreference: z.string().trim().max(120).optional(),
    liningType: z.enum(['NONE', 'COTTON', 'BLACKOUT', 'THERMAL']).default('NONE'),
    trackOrRodType: z.string().trim().max(120).optional(),
    pleatStyle: z.string().trim().max(120).optional(),
    notes: z.string().trim().max(1000).optional(),
  })
  .refine((data) => Boolean(data.productId || data.fabricName), {
    message: 'Select a product or enter a fabric name',
  });

export const updateFabricSelectionSchema = z.object({
  measurementId: z.string().min(1).nullable().optional(),
  productId: z.string().min(1).nullable().optional(),
  productVariantId: z.string().min(1).nullable().optional(),
  roomName: z.string().trim().min(1).max(100).optional(),
  fabricName: z.string().trim().max(160).nullable().optional(),
  colourPreference: z.string().trim().max(120).nullable().optional(),
  finishPreference: z.string().trim().max(120).nullable().optional(),
  liningType: z.enum(['NONE', 'COTTON', 'BLACKOUT', 'THERMAL']).optional(),
  trackOrRodType: z.string().trim().max(120).nullable().optional(),
  pleatStyle: z.string().trim().max(120).nullable().optional(),
  notes: z.string().trim().max(1000).nullable().optional(),
});

export const quotationItemInputSchema = z
  .object({
    measurementId: z.string().min(1).nullable().optional(),
    productVariantId: z.string().min(1).nullable().optional(),
    productName: z.string().trim().max(160).nullable().optional(),
    fabricSelectionNote: z.string().trim().max(300).nullable().optional(),
    roomName: z.string().trim().max(120).nullable().optional(),
    windowLabel: z.string().trim().max(120).nullable().optional(),
    description: z.string().trim().min(2).max(250),
    quantity: z.coerce.number().int().min(1).max(200).default(1),
    widthMm: z.coerce.number().int().positive().nullable().optional(),
    heightMm: z.coerce.number().int().positive().nullable().optional(),
    unitPriceMinor: z.coerce.number().int().nonnegative().optional(),
    unitPriceDecimal: z.union([z.string(), z.number()]).optional(),
  })
  .refine(
    (v) => v.unitPriceMinor !== undefined || v.unitPriceDecimal !== undefined,
    { message: 'Either unitPriceMinor or unitPriceDecimal is required' },
  );

export const createQuotationSchema = z.object({
  customerId: z.string().min(1),
  siteVisitId: z.string().min(1).nullable().optional(),
  installationChargeMinor: z.coerce.number().int().nonnegative().optional(),
  installationChargeDecimal: z.union([z.string(), z.number()]).optional(),
  additionalChargeMinor: z.coerce.number().int().nonnegative().optional(),
  additionalChargeDecimal: z.union([z.string(), z.number()]).optional(),
  discountMinor: z.coerce.number().int().nonnegative().optional(),
  discountDecimal: z.union([z.string(), z.number()]).optional(),
  taxRatePercent: z.coerce.number().min(0).max(28).optional(),
  gstRatePercent: z.coerce.number().min(0).max(28).optional(),
  validDays: z.coerce.number().int().min(1).max(90).default(15),
  validUntil: z.string().regex(/^\d{4}-\d{2}-\d{2}$/).optional(),
  termsAndConditions: z.string().trim().max(4000).optional(),
  notes: z.string().trim().max(1500).optional(),
  items: z.array(quotationItemInputSchema).min(1),
});

export const updateQuotationSchema = z.object({
  siteVisitId: z.string().min(1).nullable().optional(),
  installationChargeMinor: z.coerce.number().int().nonnegative().optional(),
  installationChargeDecimal: z.union([z.string(), z.number()]).optional(),
  additionalChargeMinor: z.coerce.number().int().nonnegative().optional(),
  additionalChargeDecimal: z.union([z.string(), z.number()]).optional(),
  discountMinor: z.coerce.number().int().nonnegative().optional(),
  discountDecimal: z.union([z.string(), z.number()]).optional(),
  taxRatePercent: z.coerce.number().min(0).max(28).optional(),
  gstRatePercent: z.coerce.number().min(0).max(28).optional(),
  validDays: z.coerce.number().int().min(1).max(90).optional(),
  validUntil: z.string().regex(/^\d{4}-\d{2}-\d{2}$/).nullable().optional(),
  termsAndConditions: z.string().trim().max(4000).nullable().optional(),
  notes: z.string().trim().max(1500).nullable().optional(),
  items: z.array(quotationItemInputSchema).min(1).optional(),
});

export const reviseQuotationSchema = z.object({
  revisionReason: z.string().trim().min(2).max(500),
  installationChargeMinor: z.coerce.number().int().nonnegative().optional(),
  installationChargeDecimal: z.union([z.string(), z.number()]).optional(),
  additionalChargeMinor: z.coerce.number().int().nonnegative().optional(),
  additionalChargeDecimal: z.union([z.string(), z.number()]).optional(),
  discountMinor: z.coerce.number().int().nonnegative().optional(),
  discountDecimal: z.union([z.string(), z.number()]).optional(),
  taxRatePercent: z.coerce.number().min(0).max(28).optional(),
  gstRatePercent: z.coerce.number().min(0).max(28).optional(),
  validDays: z.coerce.number().int().min(1).max(90).optional(),
  validUntil: z.string().regex(/^\d{4}-\d{2}-\d{2}$/).optional(),
  termsAndConditions: z.string().trim().max(4000).nullable().optional(),
  notes: z.string().trim().max(1500).nullable().optional(),
  items: z.array(quotationItemInputSchema).min(1).optional(),
});

export const shareQuotationSchema = z.object({
  channel: z.enum(['WHATSAPP', 'EMAIL']),
  recipient: z.string().trim().max(180).optional(),
  message: z.string().trim().max(1000).optional(),
});

export const updateQuotationStatusSchema = z.object({
  status: z.enum(['DRAFT', 'SENT', 'VIEWED', 'APPROVED', 'REJECTED', 'EXPIRED']),
});

export const updateOrderStatusSchema = z.object({
  status: z.enum([
    'CONFIRMED',
    'PRODUCTION',
    'FABRIC_ORDERED',
    'STITCHING',
    'QUALITY_CHECK',
    'READY_FOR_INSTALL',
    'INSTALLATION_SCHEDULED',
    'INSTALLATION_COMPLETED',
    'INSTALLED',
    'COMPLETED',
    'CLOSED',
    'CANCELLED',
  ]),
  installerId: z.string().min(1).nullable().optional(),
  installationDate: z.string().regex(/^\d{4}-\d{2}-\d{2}$/).optional(),
  handoverReceivedBy: z.string().trim().max(160).optional(),
  handoverNotes: z.string().trim().max(1000).optional(),
  notes: z.string().trim().max(1000).optional(),
});

export const recordPaymentSchema = z.object({
  amountMinor: z.coerce.number().int().positive(),
  method: z.enum(['UPI', 'CARD', 'BANK_TRANSFER', 'CASH']),
  reference: z.string().trim().max(120).optional(),
  notes: z.string().trim().max(500).optional(),
});

export const queueNotificationSchema = z.object({
  customerId: z.string().min(1).nullable().optional(),
  audience: z.enum(['CUSTOMER', 'INTERNAL']).optional(),
  channel: z.enum(['WHATSAPP', 'EMAIL']),
  templateKey: z.string().trim().min(2).max(100),
  recipient: z.string().trim().min(3).max(180),
  entityType: z.string().trim().max(80).optional(),
  entityId: z.string().trim().max(80).optional(),
  dedupeKey: z.string().trim().max(200).optional(),
  customerOptedIn: z.boolean().optional(),
  payload: z.record(z.unknown()).optional(),
});

export const sweepRemindersSchema = z.object({
  reminderWindowHours: z.coerce.number().int().min(1).max(168).default(48),
});
