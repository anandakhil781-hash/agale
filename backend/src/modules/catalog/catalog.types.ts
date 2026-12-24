export interface CatalogImageDto {
  url: string;
  altText: string;
  sortOrder: number;
}

export interface ProductCategoryDto {
  id: string;
  slug: string;
  name: string;
  description: string;
  sortOrder: number;
  isActive: boolean;
}

export interface CatalogProductDto {
  id: string;
  slug: string;
  category: string;
  categoryName: string;
  name: string;
  description: string;
  productType: string;
  material: string;
  colour: string;
  colourHex: string | null;
  finish: string;
  features: string[];
  maintenanceInstructions: string[];
  images: CatalogImageDto[];
  displayOrder: number;
  isActive: boolean;
}

export interface GalleryProjectDto {
  id: string;
  slug: string;
  title: string;
  description: string;
  category: string;
  roomType: string;
  fabricDetails: string;
  colourDetails: string;
  beforePhotos: CatalogImageDto[];
  afterPhotos: CatalogImageDto[];
  galleryImages: CatalogImageDto[];
  displayOrder: number;
  isSample: boolean;
  isActive: boolean;
}
