import { z } from 'zod';

export const ALLOWED_TIME_SLOTS = [
  'Morning (10:00 AM - 12:30 PM)',
  'Afternoon (1:30 PM - 4:00 PM)',
  'Evening (4:30 PM - 7:00 PM)',
] as const;

export const ALLOWED_PRODUCT_INTERESTS = [
  'Curtains',
  'Roman blinds',
  'PVC blinds',
  'Wooden blinds',
  'Multiple products',
  'Not sure yet',
] as const;

const INDIAN_MOBILE_REGEX = /^(?:\+?91|0)?([6-9]\d{9})$/;

export function normalizeIndianMobile(raw: string): string | null {
  const cleaned = raw.replace(/[\s\-()]/g, '');
  const match = INDIAN_MOBILE_REGEX.exec(cleaned);
  if (!match) return null;
  return `+91${match[1]}`;
}

const indianMobileSchema = z
  .string()
  .trim()
  .transform((val, ctx) => {
    const normalized = normalizeIndianMobile(val);
    if (!normalized) {
      ctx.addIssue({
        code: z.ZodIssueCode.custom,
        message: 'Enter a valid 10-digit Indian mobile number starting with 6–9',
      });
      return z.NEVER;
    }
    return normalized;
  });

export const createBookingSchema = z.object({
  fullName: z.string().trim().min(2, 'Full name is required').max(120),
  mobileNumber: indianMobileSchema,
  whatsappNumber: indianMobileSchema,
  email: z
    .string()
    .trim()
    .email('Enter a valid email address')
    .optional()
    .or(z.literal('').transform(() => undefined)),
  propertyLocation: z.string().trim().min(2, 'Property location is required').max(140),
  completeAddress: z.string().trim().min(8, 'Complete address is required').max(500),
  dwellingType: z.enum(['APARTMENT', 'INDEPENDENT_HOUSE', 'VILLA']),
  homeStage: z.enum(['NEW_HOUSE', 'EXISTING_HOUSE', 'RENOVATION']),
  roomCount: z.coerce.number().int().min(1).max(50),
  productInterests: z
    .array(z.enum(ALLOWED_PRODUCT_INTERESTS))
    .min(1, 'Select at least one product option')
    .max(6),
  preferredDate: z
    .string()
    .regex(/^\d{4}-\d{2}-\d{2}$/, 'Preferred date must be YYYY-MM-DD'),
  preferredTimeSlot: z.enum(ALLOWED_TIME_SLOTS),
  additionalComments: z
    .string()
    .trim()
    .max(1000)
    .optional()
    .or(z.literal('').transform(() => undefined)),
  approximateBudget: z
    .string()
    .trim()
    .max(80)
    .optional()
    .or(z.literal('').transform(() => undefined)),
  designReferences: z
    .string()
    .trim()
    .max(1000)
    .optional()
    .or(z.literal('').transform(() => undefined)),
  roomPhotoTokens: z
    .array(z.string().regex(/^upl_[a-f0-9]{32}$/, 'Invalid upload token'))
    .max(5)
    .default([]),
  consentAccepted: z.literal(true, {
    errorMap: () => ({ message: 'Privacy and consultation consent is required' }),
  }),
});

export const bookingReferenceParamSchema = z.object({
  reference: z
    .string()
    .trim()
    .toUpperCase()
    .regex(/^NK-BK-\d{8}-[A-Z0-9]{4,8}$/, 'Invalid booking reference format'),
});

export type CreateBookingInput = z.infer<typeof createBookingSchema>;
