import type { NextFunction, Request, Response } from 'express';
import { buildPaginationMeta, paginationQuerySchema } from '../../utils/pagination.js';
import {
  listProductsQuerySchema,
  listProjectsQuerySchema,
} from './catalog.schemas.js';
import type { CatalogService } from './catalog.service.js';

export class CatalogController {
  constructor(private readonly catalogService: CatalogService) {}

  listCategories = async (_req: Request, res: Response, next: NextFunction): Promise<void> => {
    try {
      const categories = await this.catalogService.listCategories();
      res.status(200).json({ data: categories });
    } catch (err) {
      next(err);
    }
  };

  listProducts = async (req: Request, res: Response, next: NextFunction): Promise<void> => {
    try {
      const pag = paginationQuerySchema.parse(req.query);
      const query = listProductsQuerySchema.parse(req.query);
      const products = await this.catalogService.listProducts(query);
      const start = (pag.page - 1) * pag.limit;
      res.status(200).json({
        data: products.slice(start, start + pag.limit),
        meta: buildPaginationMeta(products.length, pag.page, pag.limit),
      });
    } catch (err) {
      next(err);
    }
  };

  getProduct = async (req: Request, res: Response, next: NextFunction): Promise<void> => {
    try {
      const idOrSlug = String(req.params.idOrSlug ?? '');
      const product = await this.catalogService.getProduct(idOrSlug);
      res.status(200).json({ data: product });
    } catch (err) {
      next(err);
    }
  };

  listProjects = async (req: Request, res: Response, next: NextFunction): Promise<void> => {
    try {
      const query = listProjectsQuerySchema.parse(req.query);
      const projects = await this.catalogService.listProjects(query);
      res.status(200).json({
        data: projects,
        meta: { total: projects.length },
      });
    } catch (err) {
      next(err);
    }
  };
}
