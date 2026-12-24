import { z } from 'zod';

export const paginationQuerySchema = z.object({
  page: z.coerce.number().int().min(1).default(1),
  limit: z.coerce.number().int().min(1).max(100).default(20),
  sortBy: z.string().trim().optional(),
  sortOrder: z.enum(['asc', 'desc']).default('desc'),
  search: z.string().trim().optional(),
});

export type PaginationQuery = z.infer<typeof paginationQuerySchema>;

export interface PaginationMeta {
  page: number;
  limit: number;
  total: number;
  totalPages: number;
}

export function buildPaginationMeta(
  total: number,
  page: number,
  limit: number,
): PaginationMeta {
  return {
    page,
    limit,
    total,
    totalPages: Math.max(1, Math.ceil(total / limit)),
  };
}

export function resolveSortOrder(
  sortBy: string | undefined,
  sortOrder: 'asc' | 'desc',
  allowedFields: readonly string[],
  fallbackField = 'createdAt',
): { field: string; order: 'asc' | 'desc' } {
  const field = sortBy && allowedFields.includes(sortBy) ? sortBy : fallbackField;
  return { field, order: sortOrder };
}
