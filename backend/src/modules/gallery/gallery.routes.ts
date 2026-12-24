import { Router, type RequestHandler } from 'express';
import { z } from 'zod';
import { requireRole } from '../../middleware/auth.js';
import { asyncHandler } from '../../utils/async-handler.js';
import { notFound } from '../../utils/app-error.js';
import { buildPaginationMeta, paginationQuerySchema } from '../../utils/pagination.js';
import type { CatalogRepository } from '../catalog/catalog.repository.js';
import { catalogImageSchema, listProjectsQuerySchema } from '../catalog/catalog.schemas.js';
import type { GalleryProjectDto } from '../catalog/catalog.types.js';

export const upsertGalleryProjectSchema = z.object({
  title: z.string().trim().min(3).max(180),
  slug: z.string().trim().min(3).max(180).optional(),
  description: z.string().trim().min(5),
  category: z.string().trim().min(1),
  roomType: z.string().trim().min(2),
  fabricDetails: z.string().trim().min(2),
  colourDetails: z.string().trim().min(2),
  beforePhotos: z.array(catalogImageSchema).default([]),
  afterPhotos: z.array(catalogImageSchema).default([]),
  galleryImages: z.array(catalogImageSchema).default([]),
  displayOrder: z.number().int().nonnegative().default(0),
  isSample: z.boolean().default(false),
  isActive: z.boolean().default(true),
});

export function createGalleryRouter(
  catalogRepository: CatalogRepository,
  authenticate: RequestHandler,
): Router {
  const router = Router();
  const customProjects: GalleryProjectDto[] = [];

  router.get(
    '/',
    asyncHandler(async (req, res) => {
      const pag = paginationQuerySchema.parse(req.query);
      const query = listProjectsQuerySchema.parse(req.query);
      const roomType = typeof req.query.roomType === 'string' ? req.query.roomType : undefined;

      const base = await catalogRepository.listProjects(query);
      const merged = [...base, ...customProjects].filter((p) => {
        if (roomType && p.roomType.toLowerCase() !== roomType.toLowerCase()) return false;
        return true;
      });
      const start = (pag.page - 1) * pag.limit;
      res.status(200).json({
        data: merged.slice(start, start + pag.limit),
        meta: buildPaginationMeta(merged.length, pag.page, pag.limit),
      });
    }),
  );

  router.get(
    '/:idOrSlug',
    asyncHandler(async (req, res) => {
      const key = String(req.params.idOrSlug);
      const base = await catalogRepository.listProjects({ includeInactive: true });
      const found = [...base, ...customProjects].find(
        (p) => p.id === key || p.slug === key,
      );
      if (!found) throw notFound(`Gallery project "${key}" not found`);
      res.status(200).json({ data: found });
    }),
  );

  router.post(
    '/',
    authenticate,
    requireRole('SUPER_ADMIN', 'SALES_MANAGER'),
    asyncHandler(async (req, res) => {
      const input = upsertGalleryProjectSchema.parse(req.body);
      const created: GalleryProjectDto = {
        id: `proj_${Date.now()}`,
        slug:
          input.slug ??
          input.title
            .toLowerCase()
            .replace(/[^a-z0-9]+/g, '-')
            .replace(/^-|-$/g, ''),
        title: input.title,
        description: input.description,
        category: input.category,
        roomType: input.roomType,
        fabricDetails: input.fabricDetails,
        colourDetails: input.colourDetails,
        beforePhotos: input.beforePhotos,
        afterPhotos: input.afterPhotos,
        galleryImages: input.galleryImages,
        displayOrder: input.displayOrder,
        isSample: input.isSample,
        isActive: input.isActive,
      };
      customProjects.unshift(created);
      res.status(201).json({ data: created });
    }),
  );

  return router;
}
