import { z } from 'zod';

export const catalogImageSchema = z.object({
  url: z.string().min(1),
  altText: z.string().default(''),
  sortOrder: z.number().int().nonnegative().default(0),
});

export const listProductsQuerySchema = z.object({
  category: z.string().trim().optional(),
  productType: z.string().trim().optional(),
  search: z.string().trim().optional(),
  includeInactive: z
    .enum(['true', 'false'])
    .optional()
    .transform((v) => v === 'true'),
});

export const listProjectsQuerySchema = z.object({
  category: z.string().trim().optional(),
  includeInactive: z
    .enum(['true', 'false'])
    .optional()
    .transform((v) => v === 'true'),
});

export const upsertProductSchema = z.object({
  category: z.string().min(1),
  name: z.string().min(2).max(160),
  slug: z.string().min(2).max(180).optional(),
  description: z.string().min(5),
  productType: z.string().min(2),
  material: z.string().min(2),
  colour: z.string().min(2),
  colourHex: z.string().regex(/^#[0-9A-Fa-f]{6}$/).nullable().optional(),
  finish: z.string().min(2),
  features: z.array(z.string().min(1)).default([]),
  maintenanceInstructions: z.array(z.string().min(1)).default([]),
  images: z.array(catalogImageSchema).default([]),
  displayOrder: z.number().int().nonnegative().default(0),
  isActive: z.boolean().default(true),
});

export type ListProductsQuery = z.infer<typeof listProductsQuerySchema>;
export type ListProjectsQuery = z.infer<typeof listProjectsQuerySchema>;
export type UpsertProductInput = z.infer<typeof upsertProductSchema>;
