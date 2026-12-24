import type { PrismaClient } from '@prisma/client';
import type {
  CatalogImageDto,
  CatalogProductDto,
  GalleryProjectDto,
  ProductCategoryDto,
} from './catalog.types.js';
import type { ListProductsQuery, ListProjectsQuery } from './catalog.schemas.js';

export interface CatalogRepository {
  listCategories(): Promise<ProductCategoryDto[]>;
  listProducts(query: ListProductsQuery): Promise<CatalogProductDto[]>;
  findProductByIdOrSlug(idOrSlug: string): Promise<CatalogProductDto | null>;
  listProjects(query: ListProjectsQuery): Promise<GalleryProjectDto[]>;
}

export class PrismaCatalogRepository implements CatalogRepository {
  constructor(private readonly prisma: PrismaClient) {}

  async listCategories(): Promise<ProductCategoryDto[]> {
    const rows = await this.prisma.category.findMany({
      where: { isActive: true },
      orderBy: { sortOrder: 'asc' },
    });
    return rows.map((c) => ({
      id: c.id,
      slug: c.slug,
      name: c.name,
      description: '',
      sortOrder: c.sortOrder,
      isActive: c.isActive,
    }));
  }

  async listProducts(query: ListProductsQuery): Promise<CatalogProductDto[]> {
    const rows = await this.prisma.product.findMany({
      where: {
        ...(query.includeInactive ? {} : { isActive: true }),
        ...(query.category ? { category: { slug: query.category } } : {}),
        ...(query.productType
          ? { productType: { equals: query.productType, mode: 'insensitive' } }
          : {}),
        ...(query.search
          ? {
              OR: [
                { name: { contains: query.search, mode: 'insensitive' } },
                { description: { contains: query.search, mode: 'insensitive' } },
                { material: { contains: query.search, mode: 'insensitive' } },
              ],
            }
          : {}),
      },
      include: { category: true, media: { orderBy: { sortOrder: 'asc' } } },
      orderBy: { displayOrder: 'asc' },
    });

    return rows.map((p) => ({
      id: p.id,
      slug: p.slug,
      category: p.category.slug,
      categoryName: p.category.name,
      name: p.name,
      description: p.description,
      productType: p.productType,
      material: p.material,
      colour: p.colour,
      colourHex: p.colourHex,
      finish: p.finish,
      features: p.features,
      maintenanceInstructions: p.maintenanceInstructions,
      images: p.media.map((m) => ({
        url: m.objectKey,
        altText: m.altText ?? '',
        sortOrder: m.sortOrder,
      })),
      displayOrder: p.displayOrder,
      isActive: p.isActive,
    }));
  }

  async findProductByIdOrSlug(idOrSlug: string): Promise<CatalogProductDto | null> {
    const p = await this.prisma.product.findFirst({
      where: { OR: [{ id: idOrSlug }, { slug: idOrSlug }] },
      include: { category: true, media: { orderBy: { sortOrder: 'asc' } } },
    });
    if (!p) return null;
    return {
      id: p.id,
      slug: p.slug,
      category: p.category.slug,
      categoryName: p.category.name,
      name: p.name,
      description: p.description,
      productType: p.productType,
      material: p.material,
      colour: p.colour,
      colourHex: p.colourHex,
      finish: p.finish,
      features: p.features,
      maintenanceInstructions: p.maintenanceInstructions,
      images: p.media.map((m) => ({
        url: m.objectKey,
        altText: m.altText ?? '',
        sortOrder: m.sortOrder,
      })),
      displayOrder: p.displayOrder,
      isActive: p.isActive,
    };
  }

  async listProjects(query: ListProjectsQuery): Promise<GalleryProjectDto[]> {
    const rows = await this.prisma.galleryProject.findMany({
      where: {
        ...(query.includeInactive ? {} : { isActive: true }),
        ...(query.category ? { categorySlug: query.category } : {}),
      },
      orderBy: { displayOrder: 'asc' },
    });

    return rows.map((g) => ({
      id: g.id,
      slug: g.slug,
      title: g.title,
      description: g.description,
      category: g.categorySlug,
      roomType: g.roomType,
      fabricDetails: g.fabricDetails,
      colourDetails: g.colourDetails,
      beforePhotos: (g.beforePhotos as unknown as CatalogImageDto[]) ?? [],
      afterPhotos: (g.afterPhotos as unknown as CatalogImageDto[]) ?? [],
      galleryImages: (g.galleryImages as unknown as CatalogImageDto[]) ?? [],
      displayOrder: g.displayOrder,
      isSample: g.isSample,
      isActive: g.isActive,
    }));
  }
}

const SEED_CATEGORIES: ProductCategoryDto[] = [
  {
    id: 'cat-curtains',
    slug: 'curtains',
    name: 'Curtains',
    description: 'Sheer voiles, linen blends, and blackout drapery tailored to window drop.',
    sortOrder: 1,
    isActive: true,
  },
  {
    id: 'cat-roman-blinds',
    slug: 'roman-blinds',
    name: 'Roman Blinds',
    description: 'Soft-fold fabric blinds designed for recessed windows and study nooks.',
    sortOrder: 2,
    isActive: true,
  },
  {
    id: 'cat-pvc-blinds',
    slug: 'pvc-blinds',
    name: 'PVC Blinds',
    description: 'Moisture-resistant slatted blinds engineered for kitchens and utility spaces.',
    sortOrder: 3,
    isActive: true,
  },
  {
    id: 'cat-wooden-blinds',
    slug: 'wooden-blinds',
    name: 'Wooden Blinds',
    description: 'Kiln-dried timber blinds for architectural daylight control.',
    sortOrder: 4,
    isActive: true,
  },
];

const SEED_PRODUCTS: CatalogProductDto[] = [
  {
    id: 'prod-curtain-ivory-sheer',
    slug: 'cloud-linen-sheer-curtain',
    category: 'curtains',
    categoryName: 'Curtains',
    name: 'Cloud Linen Sheer Curtain',
    description: 'Airy daytime sheer woven to soften harsh afternoon glare while keeping rooms bright.',
    productType: 'Sheer Curtain',
    material: 'Belgian Linen-Poly Blend (190 GSM)',
    colour: 'Warm Ivory',
    colourHex: '#FFFDF9',
    finish: 'Matte Slub Weave',
    features: [
      'Diffuses direct sunlight without darkening interiors',
      'Weighted bottom hem for clean floor-length fall',
      'Compatible with ripple-fold and pinch-pleat tracks',
    ],
    maintenanceInstructions: [
      'Gentle cold machine wash or light vacuuming monthly',
      'Steam hang while slightly damp to relax creases',
    ],
    images: [
      { url: 'assets/images/hero_curtains.jpg', altText: 'Warm ivory sheer curtain in living room', sortOrder: 0 },
      { url: 'assets/images/inspiration_lounge.jpg', altText: 'Layered sheer drapery in lounge', sortOrder: 1 },
    ],
    displayOrder: 1,
    isActive: true,
  },
  {
    id: 'prod-curtain-sage-blackout',
    slug: 'sage-mist-blackout-drapery',
    category: 'curtains',
    categoryName: 'Curtains',
    name: 'Sage Mist Blackout Drapery',
    description: 'Dense triple-weave bedroom curtain delivering strong light blocking and acoustic softness.',
    productType: 'Blackout Curtain',
    material: 'Triple-Weave Polyester-Cotton (330 GSM)',
    colour: 'Sage Leaf',
    colourHex: '#CFE2D4',
    finish: 'Brushed Matte',
    features: [
      'Reduces external street light and morning glare',
      'Thermal insulating weave for calmer bedroom temperatures',
      'Tailored double-pinch or wave pleat headings',
    ],
    maintenanceInstructions: [
      'Dry clean to preserve pleat memory and blackout backing',
      'Brush lightly with soft upholstery vacuum attachment',
    ],
    images: [
      { url: 'assets/images/cat_curtains.jpg', altText: 'Sage blackout curtains in bedroom', sortOrder: 0 },
    ],
    displayOrder: 2,
    isActive: true,
  },
  {
    id: 'prod-roman-oatmeal-fold',
    slug: 'oatmeal-flat-fold-roman-blind',
    category: 'roman-blinds',
    categoryName: 'Roman Blinds',
    name: 'Oatmeal Flat-Fold Roman Blind',
    description: 'Compact inside-recess Roman shade with lavender contrast border and smooth bead-chain lift.',
    productType: 'Flat-Fold Roman',
    material: 'Textured Cotton-Linen with Cotton Lining',
    colour: 'Oatmeal & Lavender',
    colourHex: '#E6DDF7',
    finish: 'Crisp Woven Matte',
    features: [
      'Stacks into neat horizontal folds above the window sill',
      'Velcro-mounted headrail for easy cleaning removal',
      'Available with light-filtering or blackout lining',
    ],
    maintenanceInstructions: [
      'Dust folds weekly with a microfiber wand',
      'Detach from Velcro headrail for professional dry cleaning',
    ],
    images: [
      { url: 'assets/images/cat_roman_blinds.jpg', altText: 'Oatmeal Roman blind in window nook', sortOrder: 0 },
    ],
    displayOrder: 3,
    isActive: true,
  },
  {
    id: 'prod-pvc-sky-venetian',
    slug: 'sky-chalk-pvc-venetian-blind',
    category: 'pvc-blinds',
    categoryName: 'PVC Blinds',
    name: 'Sky & Chalk 25mm PVC Blind',
    description: 'Waterproof, wipe-clean PVC Venetian blind crafted for sunlit kitchens and humid spaces.',
    productType: '25mm PVC Venetian',
    material: 'Lead-Free UV-Stabilized Extruded PVC',
    colour: 'Sky Mist & Chalk White',
    colourHex: '#D7ECFA',
    finish: 'Smooth Satin Matte',
    features: [
      '100% moisture-proof slats resist steam and warping',
      'Wipes clean effortlessly after kitchen splashes',
      'Matching top valance pelmet included',
    ],
    maintenanceInstructions: [
      'Close slats flat and wipe with a damp cloth and mild soap',
      'Dry with a soft towel; avoid abrasive pads',
    ],
    images: [
      { url: 'assets/images/cat_pvc_blinds.jpg', altText: 'Sky and white PVC blinds above kitchen sink', sortOrder: 0 },
    ],
    displayOrder: 4,
    isActive: true,
  },
  {
    id: 'prod-wood-honey-oak',
    slug: 'honey-oak-basswood-blind',
    category: 'wooden-blinds',
    categoryName: 'Wooden Blinds',
    name: 'Honey Oak 50mm Basswood Blind',
    description: 'Architectural 50mm timber slats bringing warm grain and precision daylight control to dining spaces.',
    productType: '50mm Timber Venetian',
    material: 'Kiln-Dried Basswood Timber',
    colour: 'Honey Oak',
    colourHex: '#FCE1CE',
    finish: 'Low-VOC Satin Lacquer',
    features: [
      'Fine slat tilt modulates glare without lifting the blind',
      'Optional woven cotton ladder tapes conceal lift cords',
      'Coordinated timber bottom rail and valance',
    ],
    maintenanceInstructions: [
      'Dust closed slats with a dry wool or microfiber duster',
      'Avoid soaking wood slats; spot-wipe and dry immediately',
    ],
    images: [
      { url: 'assets/images/cat_wooden_blinds.jpg', altText: 'Honey oak wooden blinds in dining room', sortOrder: 0 },
    ],
    displayOrder: 5,
    isActive: true,
  },
];

const SEED_PROJECTS: GalleryProjectDto[] = [
  {
    id: 'proj-living-sheer-pair',
    slug: 'sample-sunlit-living-room-curtains',
    title: 'Sunlit Living Room Sheer & Linen Pair',
    description: 'Sample showcase pairing ceiling-recessed ivory sheers with soft blush-linen side drapery.',
    category: 'curtains',
    roomType: 'Living Room',
    fabricDetails: 'Belgian linen-poly sheer (190 GSM) + dim-out side panels',
    colourDetails: 'Warm Ivory & Pastel Blush',
    beforePhotos: [
      { url: 'assets/images/inspiration_lounge.jpg', altText: 'Sample baseline window framing', sortOrder: 0 },
    ],
    afterPhotos: [
      { url: 'assets/images/hero_curtains.jpg', altText: 'Sample finished sheer and linen drapery', sortOrder: 0 },
    ],
    galleryImages: [
      { url: 'assets/images/hero_curtains.jpg', altText: 'Full living room drapery view', sortOrder: 0 },
      { url: 'assets/images/cat_curtains.jpg', altText: 'Pleat detail view', sortOrder: 1 },
    ],
    displayOrder: 1,
    isSample: true,
    isActive: true,
  },
  {
    id: 'proj-study-roman-nook',
    slug: 'sample-reading-nook-roman-blind',
    title: 'Reading Nook Soft-Fold Roman Shade',
    description: 'Sample showcase demonstrating an inside-recess oatmeal Roman blind with muted lavender trim.',
    category: 'roman-blinds',
    roomType: 'Study Nook',
    fabricDetails: 'Textured cotton-linen weave with blackout cotton backing',
    colourDetails: 'Oatmeal Cream & Dusk Lavender',
    beforePhotos: [
      { url: 'assets/images/inspiration_lounge.jpg', altText: 'Sample recess framing', sortOrder: 0 },
    ],
    afterPhotos: [
      { url: 'assets/images/cat_roman_blinds.jpg', altText: 'Sample tailored Roman blind fit', sortOrder: 0 },
    ],
    galleryImages: [
      { url: 'assets/images/cat_roman_blinds.jpg', altText: 'Roman blind nook view', sortOrder: 0 },
    ],
    displayOrder: 2,
    isSample: true,
    isActive: true,
  },
];

export class InMemoryCatalogRepository implements CatalogRepository {
  async listCategories(): Promise<ProductCategoryDto[]> {
    return SEED_CATEGORIES.filter((c) => c.isActive).sort((a, b) => a.sortOrder - b.sortOrder);
  }

  async listProducts(query: ListProductsQuery): Promise<CatalogProductDto[]> {
    const search = query.search?.toLowerCase();

    return SEED_PRODUCTS.filter((p) => {
      if (!query.includeInactive && !p.isActive) return false;
      if (query.category && p.category !== query.category) return false;
      if (query.productType && p.productType.toLowerCase() !== query.productType.toLowerCase()) {
        return false;
      }
      if (
        search &&
        !p.name.toLowerCase().includes(search) &&
        !p.description.toLowerCase().includes(search) &&
        !p.material.toLowerCase().includes(search)
      ) {
        return false;
      }
      return true;
    }).sort((a, b) => a.displayOrder - b.displayOrder);
  }

  async findProductByIdOrSlug(idOrSlug: string): Promise<CatalogProductDto | null> {
    return (
      SEED_PRODUCTS.find((p) => p.id === idOrSlug || p.slug === idOrSlug) ?? null
    );
  }

  async listProjects(query: ListProjectsQuery): Promise<GalleryProjectDto[]> {
    return SEED_PROJECTS.filter((project) => {
      if (!query.includeInactive && !project.isActive) return false;
      if (query.category && project.category !== query.category) return false;
      return true;
    }).sort((a, b) => a.displayOrder - b.displayOrder);
  }
}
