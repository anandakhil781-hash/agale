import { z } from 'zod';
import { normalizeIndianMobile } from '../bookings/booking.schemas.js';

const staffRoleEnum = z.enum([
  'SUPER_ADMIN',
  'SALES_MANAGER',
  'OPERATIONS',
  'TEAM_MEMBER',
  'SURVEYOR',
  'INSTALLER',
]);

export const createTeamMemberSchema = z.object({
  fullName: z.string().trim().min(2).max(120),
  email: z.string().trim().email().toLowerCase(),
  phone: z.string().trim().transform((val, ctx) => {
    const n = normalizeIndianMobile(val);
    if (!n) {
      ctx.addIssue({ code: z.ZodIssueCode.custom, message: 'Valid Indian mobile required' });
      return z.NEVER;
    }
    return n;
  }),
  password: z.string().min(8).max(128),
  role: staffRoleEnum,
});

export const updateTeamMemberSchema = z.object({
  fullName: z.string().trim().min(2).max(120).optional(),
  phone: z
    .string()
    .trim()
    .transform((val, ctx) => {
      const n = normalizeIndianMobile(val);
      if (!n) {
        ctx.addIssue({ code: z.ZodIssueCode.custom, message: 'Valid Indian mobile required' });
        return z.NEVER;
      }
      return n;
    })
    .optional(),
  role: staffRoleEnum.optional(),
  isActive: z.boolean().optional(),
});

export const createCustomerSchema = z.object({
  fullName: z.string().trim().min(2).max(120),
  phone: z.string().trim().transform((val, ctx) => {
    const n = normalizeIndianMobile(val);
    if (!n) {
      ctx.addIssue({ code: z.ZodIssueCode.custom, message: 'Valid Indian mobile required' });
      return z.NEVER;
    }
    return n;
  }),
  whatsappPhone: z.string().trim().optional(),
  email: z.string().trim().email().optional(),
  addressLine1: z.string().trim().max(500).optional(),
  city: z.string().trim().max(120).optional(),
  pincode: z.string().trim().max(20).optional(),
  notes: z.string().trim().max(1000).optional(),
  whatsappOptIn: z.boolean().optional(),
  emailOptIn: z.boolean().optional(),
  preferredChannel: z.enum(['WHATSAPP', 'EMAIL']).optional(),
});

export const updateCustomerSchema = createCustomerSchema.partial();

export const updateCustomerPreferencesSchema = z.object({
  whatsappOptIn: z.boolean(),
  emailOptIn: z.boolean(),
  preferredChannel: z.enum(['WHATSAPP', 'EMAIL']).default('WHATSAPP'),
});

export const createLeadSchema = z.object({
  customerId: z.string().min(1),
  source: z.enum(['WEBSITE_BOOKING', 'WHATSAPP', 'MANUAL', 'REFERRAL']).default('MANUAL'),
  assignedToId: z.string().min(1).nullable().optional(),
  estimatedBudgetMinor: z.number().int().nonnegative().nullable().optional(),
  notes: z.string().trim().max(1000).optional(),
});

export const updateLeadSchema = z.object({
  status: z
    .enum(['NEW', 'CONTACTED', 'CONSULTATION_BOOKED', 'VISITED', 'QUOTED', 'WON', 'LOST'])
    .optional(),
  assignedToId: z.string().min(1).nullable().optional(),
  estimatedBudgetMinor: z.number().int().nonnegative().nullable().optional(),
  notes: z.string().trim().max(1000).nullable().optional(),
  lostReason: z.string().trim().max(500).nullable().optional(),
});

export const assignAppointmentSchema = z.object({
  assignedToId: z.string().min(1),
});

export const updateAppointmentStatusSchema = z.object({
  status: z.enum([
    'REQUESTED',
    'CONFIRMED',
    'ASSIGNED',
    'COMPLETED',
    'RESCHEDULED',
    'CANCELLED',
  ]),
  scheduledDate: z.string().regex(/^\d{4}-\d{2}-\d{2}$/).optional(),
  timeSlot: z.string().trim().min(3).max(80).optional(),
  internalNotes: z.string().trim().max(1000).optional(),
});
