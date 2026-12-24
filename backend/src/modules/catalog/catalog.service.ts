import { notFound } from '../../utils/app-error.js';
import type { CatalogRepository } from './catalog.repository.js';
import type { ListProductsQuery, ListProjectsQuery } from './catalog.schemas.js';
import type {
  CatalogProductDto,
  GalleryProjectDto,
  ProductCategoryDto,
} from './catalog.types.js';

export class CatalogService {
  constructor(private readonly repository: CatalogRepository) {}

  listCategories(): Promise<ProductCategoryDto[]> {
    return this.repository.listCategories();
  }

  listProducts(query: ListProductsQuery): Promise<CatalogProductDto[]> {
    return this.repository.listProducts(query);
  }

  async getProduct(idOrSlug: string): Promise<CatalogProductDto> {
    const product = await this.repository.findProductByIdOrSlug(idOrSlug);
    if (!product) {
      throw notFound(`Product "${idOrSlug}" not found`);
    }
    return product;
  }

  listProjects(query: ListProjectsQuery): Promise<GalleryProjectDto[]> {
    return this.repository.listProjects(query);
  }
}
