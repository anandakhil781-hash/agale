import 'dotenv/config';
import argon2 from 'argon2';
import { PrismaClient } from '@prisma/client';

const prisma = new PrismaClient();

async function seed(): Promise<void> {
  const isProd = process.env.NODE_ENV === 'production';
  const rawPassword = process.env.SEED_ADMIN_PASSWORD ?? (isProd ? '' : 'NikkooDev!2026');
  if (!rawPassword || rawPassword.length < 8) {
    throw new Error('SEED_ADMIN_PASSWORD (min 8 chars) is required when seeding in production');
  }

  const passwordHash = await argon2.hash(rawPassword);

  // 1. Staff accounts across all 4 roles
  const staffSeeds = [
    {
      fullName: 'Nikkoo Super Admin',
      email: 'admin@nikkoocurtains.local',
      phone: '+919800000001',
      role: 'SUPER_ADMIN' as const,
    },
    {
      fullName: 'Priya Sales Manager',
      email: 'sales@nikkoocurtains.local',
      phone: '+919800000002',
      role: 'SALES_MANAGER' as const,
    },
    {
      fullName: 'Karthik Field Surveyor',
      email: 'surveyor@nikkoocurtains.local',
      phone: '+919800000003',
      role: 'SURVEYOR' as const,
    },
    {
      fullName: 'Ramesh Lead Installer',
      email: 'installer@nikkoocurtains.local',
      phone: '+919800000004',
      role: 'INSTALLER' as const,
    },
  ];

  for (const s of staffSeeds) {
    await prisma.user.upsert({
      where: { email: s.email },
      update: { fullName: s.fullName, role: s.role, isActive: true },
      create: { ...s, passwordHash },
    });
  }

  // 2. Product categories
  const categorySeeds = [
    { name: 'Curtains', slug: 'curtains', sortOrder: 1 },
    { name: 'Roman Blinds', slug: 'roman-blinds', sortOrder: 2 },
    { name: 'PVC Blinds', slug: 'pvc-blinds', sortOrder: 3 },
    { name: 'Wooden Blinds', slug: 'wooden-blinds', sortOrder: 4 },
  ];

  const categories = new Map<string, string>();
  for (const c of categorySeeds) {
    const row = await prisma.category.upsert({
      where: { slug: c.slug },
      update: { name: c.name, sortOrder: c.sortOrder, isActive: true },
      create: c,
    });
    categories.set(c.slug, row.id);
  }

  // 3. Initial sample products
  const productSeeds = [
    {
      categorySlug: 'curtains',
      slug: 'cloud-linen-sheer-curtain',
      name: 'Cloud Linen Sheer Curtain',
      type: 'CURTAIN' as const,
      productType: 'Sheer Curtain',
      description: 'Sample product — Airy daytime sheer woven to soften afternoon glare.',
      material: 'Belgian Linen-Poly Blend (190 GSM)',
      colour: 'Warm Ivory',
      colourHex: '#FFFDF9',
      finish: 'Matte Slub Weave',
      features: ['Diffuses direct sunlight', 'Weighted bottom hem', 'Track & rod compatible'],
      maintenanceInstructions: ['Gentle cold wash or light vacuum monthly'],
      displayOrder: 1,
      image: 'assets/images/hero_curtains.jpg',
      sku: 'NK-CUR-IVORY-01',
    },
    {
      categorySlug: 'roman-blinds',
      slug: 'oatmeal-flat-fold-roman-blind',
      name: 'Oatmeal Flat-Fold Roman Blind',
      type: 'BLIND' as const,
      productType: 'Flat-Fold Roman',
      description: 'Sample product — Compact inside-recess Roman shade for study nooks.',
      material: 'Textured Cotton-Linen with Cotton Lining',
      colour: 'Oatmeal & Lavender',
      colourHex: '#E6DDF7',
      finish: 'Crisp Woven Matte',
      features: ['Neat horizontal stack', 'Velcro headrail detachment', 'Optional blackout lining'],
      maintenanceInstructions: ['Dust weekly; detach for dry cleaning'],
      displayOrder: 2,
      image: 'assets/images/cat_roman_blinds.jpg',
      sku: 'NK-ROM-OAT-01',
    },
    {
      categorySlug: 'pvc-blinds',
      slug: 'sky-chalk-pvc-venetian-blind',
      name: 'Sky & Chalk 25mm PVC Blind',
      type: 'BLIND' as const,
      productType: '25mm PVC Venetian',
      description: 'Sample product — Waterproof, wipe-clean PVC Venetian blind for kitchens.',
      material: 'Lead-Free UV-Stabilized Extruded PVC',
      colour: 'Sky Mist',
      colourHex: '#D7ECFA',
      finish: 'Smooth Satin Matte',
      features: ['100% moisture-proof slats', 'Wipes clean in seconds', 'Matching top valance'],
      maintenanceInstructions: ['Close slats and wipe with damp microfiber cloth'],
      displayOrder: 3,
      image: 'assets/images/cat_pvc_blinds.jpg',
      sku: 'NK-PVC-SKY-01',
    },
    {
      categorySlug: 'wooden-blinds',
      slug: 'honey-oak-basswood-blind',
      name: 'Honey Oak 50mm Basswood Blind',
      type: 'BLIND' as const,
      productType: '50mm Timber Venetian',
      description: 'Sample product — Architectural 50mm timber slats for warm dining rooms.',
      material: 'Kiln-Dried Basswood Timber',
      colour: 'Honey Oak',
      colourHex: '#FCE1CE',
      finish: 'Low-VOC Satin Lacquer',
      features: ['Fine daylight tilt', 'Optional cotton ladder tapes', 'Solid timber pelmet'],
      maintenanceInstructions: ['Dust closed slats with a dry microfiber cloth'],
      displayOrder: 4,
      image: 'assets/images/cat_wooden_blinds.jpg',
      sku: 'NK-WOD-OAK-01',
    },
  ];

  for (const p of productSeeds) {
    const categoryId = categories.get(p.categorySlug)!;
    const product = await prisma.product.upsert({
      where: { slug: p.slug },
      update: { name: p.name, isActive: true },
      create: {
        categoryId,
        slug: p.slug,
        name: p.name,
        type: p.type,
        productType: p.productType,
        description: p.description,
        material: p.material,
        colour: p.colour,
        colourHex: p.colourHex,
        finish: p.finish,
        features: p.features,
        maintenanceInstructions: p.maintenanceInstructions,
        displayOrder: p.displayOrder,
        isActive: true,
        variants: {
          create: {
            sku: p.sku,
            colorName: p.colour,
            colorHex: p.colourHex,
          },
        },
        media: {
          create: {
            objectKey: p.image,
            altText: p.name,
            sortOrder: 0,
          },
        },
      },
    });
    void product;
  }

  // 4. Sample gallery projects
  await prisma.galleryProject.upsert({
    where: { slug: 'sample-sunlit-living-room-curtains' },
    update: {},
    create: {
      slug: 'sample-sunlit-living-room-curtains',
      title: 'Sunlit Living Room Sheer & Linen Pair',
      description: 'Sample showcase pairing ceiling-recessed ivory sheers with soft blush drapery.',
      categorySlug: 'curtains',
      roomType: 'Living Room',
      fabricDetails: 'Belgian linen-poly sheer (190 GSM)',
      colourDetails: 'Warm Ivory & Pastel Blush',
      beforePhotos: [{ url: 'assets/images/inspiration_lounge.jpg', altText: 'Before sample', sortOrder: 0 }],
      afterPhotos: [{ url: 'assets/images/hero_curtains.jpg', altText: 'After sample', sortOrder: 0 }],
      galleryImages: [{ url: 'assets/images/hero_curtains.jpg', altText: 'Gallery sample', sortOrder: 0 }],
      displayOrder: 1,
      isSample: true,
      isActive: true,
    },
  });

  // eslint-disable-next-line no-console
  console.log('Seed completed cleanly for Nikkoo Curtains.');
}

seed()
  .catch((err) => {
    // eslint-disable-next-line no-console
    console.error('Seed failed:', err);
    process.exit(1);
  })
  .finally(async () => {
    await prisma.$disconnect();
  });
