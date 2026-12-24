import { Router } from 'express';
import { CatalogController } from './catalog.controller.js';
import type { CatalogRepository } from './catalog.repository.js';
import { CatalogService } from './catalog.service.js';

export function createCatalogRouter(repository: CatalogRepository): Router {
  const router = Router();
  const service = new CatalogService(repository);
  const controller = new CatalogController(service);

  router.get('/categories', controller.listCategories);
  router.get('/products', controller.listProducts);
  router.get('/products/:idOrSlug', controller.getProduct);
  router.get('/projects', controller.listProjects);

  return router;
}
