import { Router } from 'express';
import type { CatalogRepository } from '../catalog/catalog.repository.js';

export interface SeoPageSpec {
  slug: string;
  path: string;
  title: string;
  description: string;
  keywords: string[];
  h1: string;
  summary: string;
  imageUrl: string;
  imageAlt: string;
  priority: string;
  changefreq: string;
}

const SITE_BASE_URL = (process.env.SITE_PUBLIC_URL?.trim() || 'https://nikkoocurtains.com').replace(
  /\/+$/,
  '',
);

export const PUBLIC_SEO_PAGES: SeoPageSpec[] = [
  {
    slug: 'home',
    path: '/',
    title: 'Curtains in Bengaluru & Window Blinds | Free Measurement — Nikkoo Curtains',
    description:
      'Custom curtains in Bengaluru, Roman blinds, PVC blinds, and wooden blinds with free curtain measurement and home consultation across Bengaluru.',
    keywords: [
      'Curtains in Bengaluru',
      'Custom curtains in Bengaluru',
      'Roman blinds in Bengaluru',
      'Wooden blinds in Bengaluru',
      'Blackout curtains',
      'Free curtain measurement and consultation',
    ],
    h1: 'Windows deserve a little more love — Custom Curtains & Window Blinds in Bengaluru',
    summary:
      'Nikkoo Curtains brings fabric swatch books, precision window measurement, tailoring, and installation directly to your Bengaluru home with a complimentary consultation.',
    imageUrl: '/assets/assets/images/hero_curtains.jpg',
    imageAlt: 'Custom sheer and blackout curtains installed in a sunlit Bengaluru living room',
    priority: '1.0',
    changefreq: 'weekly',
  },
  {
    slug: 'curtains',
    path: '/curtains',
    title: 'Custom Curtains & Blackout Curtains in Bengaluru — Nikkoo Curtains',
    description:
      'Tailored eyelet, pinch-pleat, ripple-fold, linen sheer, and blackout curtains in Bengaluru with free doorstep measurement and installation.',
    keywords: [
      'Curtains in Bengaluru',
      'Custom curtains in Bengaluru',
      'Blackout curtains',
      'Sheer curtains Bengaluru',
    ],
    h1: 'Custom Curtains & Blackout Drapery in Bengaluru',
    summary:
      'Explore breathable Belgian linen sheers, thermal-insulated blackout curtains, and motorised tracks made to measure for Bengaluru apartments and villas.',
    imageUrl: '/assets/assets/images/cat_curtains.jpg',
    imageAlt: 'Sage linen custom blackout curtains tailored for a modern bedroom in Bengaluru',
    priority: '0.9',
    changefreq: 'weekly',
  },
  {
    slug: 'roman-blinds',
    path: '/roman-blinds',
    title: 'Roman Blinds in Bengaluru | Tailored Fabric Blinds — Nikkoo Curtains',
    description:
      'Soft-fold, flat-fold, and blackout-lined Roman blinds in Bengaluru crafted to measure with complimentary home consultation.',
    keywords: [
      'Roman blinds in Bengaluru',
      'Blackout roman blinds',
      'Custom fabric blinds Bengaluru',
    ],
    h1: 'Tailored Roman Blinds in Bengaluru',
    summary:
      'Architectural Roman shades with crisp horizontal pleats, optional dimout or blackout linings, and cordless or motorised lift systems.',
    imageUrl: '/assets/assets/images/cat_roman_blinds.jpg',
    imageAlt: 'Tailored cotton Roman blinds dressed on a cosy Bengaluru reading window nook',
    priority: '0.9',
    changefreq: 'weekly',
  },
  {
    slug: 'pvc-blinds',
    path: '/pvc-blinds',
    title: 'PVC & Waterproof Window Blinds in Bengaluru — Nikkoo Curtains',
    description:
      'Moisture-resistant PVC venetian and roller blinds for kitchens, utility balconies, and washrooms in Bengaluru.',
    keywords: [
      'PVC blinds Bengaluru',
      'Waterproof kitchen blinds Bengaluru',
      'Balcony blinds Bengaluru',
    ],
    h1: 'Waterproof PVC Blinds for Kitchens & Utility Spaces',
    summary:
      'Easy-wipe moisture-resistant PVC venetian and sun-screen roller blinds built for humid utility zones and sunny kitchens.',
    imageUrl: '/assets/assets/images/cat_pvc_blinds.jpg',
    imageAlt: 'Waterproof PVC venetian blinds installed above a bright Bengaluru kitchen sink',
    priority: '0.8',
    changefreq: 'monthly',
  },
  {
    slug: 'wooden-blinds',
    path: '/wooden-blinds',
    title: 'Wooden Blinds in Bengaluru | Basswood & Bamboo Blinds — Nikkoo Curtains',
    description:
      'Natural basswood and faux-wood venetian blinds in Bengaluru with precision light control and free doorstep measurement.',
    keywords: [
      'Wooden blinds in Bengaluru',
      'Venetian wood blinds Bengaluru',
      'Custom timber blinds',
    ],
    h1: 'Natural Wooden Blinds in Bengaluru',
    summary:
      'Kiln-dried basswood slats with coordinating fabric ladder tapes and clean tilt cords for dining rooms, studies, and home offices.',
    imageUrl: '/assets/assets/images/cat_wooden_blinds.jpg',
    imageAlt: 'Natural oak basswood wooden blinds filtering afternoon sunlight in a dining room',
    priority: '0.9',
    changefreq: 'weekly',
  },
  {
    slug: 'catalogue',
    path: '/catalogue',
    title: 'Curtain & Window Blinds Catalogue in Bengaluru — Nikkoo Curtains',
    description:
      'Browse Nikkoo Curtains sample collections across linen curtains, blackout curtains, Roman blinds, PVC blinds, and wooden blinds.',
    keywords: ['Curtains catalogue Bengaluru', 'Window blinds catalogue'],
    h1: 'Nikkoo Curtains & Blinds Sample Catalogue',
    summary:
      'Compare materials, finishes, care instructions, and suitable rooms before requesting your free home swatch visit.',
    imageUrl: '/assets/assets/images/inspiration_lounge.jpg',
    imageAlt: 'Layered sheer curtains and blinds inside an editorial Bengaluru lounge',
    priority: '0.8',
    changefreq: 'weekly',
  },
  {
    slug: 'projects',
    path: '/projects',
    title: 'Curtain & Blind Interior Inspiration in Bengaluru — Nikkoo Curtains',
    description:
      'View sample curtain and blind transformations across living rooms, bedrooms, kitchens, and dining spaces.',
    keywords: ['Curtain interior ideas Bengaluru', 'Window dressing projects'],
    h1: 'Sample Interior Inspiration & Window Transformations',
    summary:
      'Curated room combinations pairing sheer drapes, blackout linings, Roman blinds, and timber venetians.',
    imageUrl: '/assets/assets/images/inspiration_lounge.jpg',
    imageAlt: 'Custom living room window styling with sheer drapery and tailored blinds',
    priority: '0.7',
    changefreq: 'monthly',
  },
  {
    slug: 'about',
    path: '/about',
    title: 'About Nikkoo Curtains | Doorstep Consultation & Tailoring in Bengaluru',
    description:
      'Learn how Nikkoo Curtains simplifies custom curtains and blinds in Bengaluru from home measurement to installation.',
    keywords: ['About Nikkoo Curtains', 'Curtain tailors Bengaluru'],
    h1: 'About Nikkoo Curtains Bengaluru',
    summary:
      'An online-first, consultation-led studio delivering transparent measurements, vetted fabrics, and clean installation across Bengaluru.',
    imageUrl: '/assets/assets/images/hero_curtains.jpg',
    imageAlt: 'Nikkoo Curtains bespoke drapery craftsmanship and soft pastel interior aesthetic',
    priority: '0.6',
    changefreq: 'monthly',
  },
  {
    slug: 'contact',
    path: '/contact',
    title: 'Contact Nikkoo Curtains Bengaluru | WhatsApp & Home Visit Support',
    description:
      'Reach Nikkoo Curtains in Bengaluru via phone, WhatsApp, or email to schedule your free home curtain measurement.',
    keywords: ['Contact Nikkoo Curtains', 'Curtains Bengaluru consultation'],
    h1: 'Contact Nikkoo Curtains — Bengaluru Showroom on Wheels',
    summary:
      'Connect with our Bengaluru design specialists over WhatsApp, phone, or email, or book a free doorstep swatch visit.',
    imageUrl: '/assets/assets/images/hero_curtains.jpg',
    imageAlt: 'Nikkoo Curtains customer support and free consultation service in Bengaluru',
    priority: '0.6',
    changefreq: 'monthly',
  },
  {
    slug: 'book-consultation',
    path: '/book-consultation',
    title: 'Free Curtain Measurement and Consultation in Bengaluru — Nikkoo Curtains',
    description:
      'Book your free home curtain and blinds measurement appointment in Bengaluru. Zero obligation swatch visit, laser measurement, and itemised GST quote.',
    keywords: [
      'Free curtain measurement and consultation',
      'Book curtain measurement Bengaluru',
      'Free home blinds consultation Bengaluru',
    ],
    h1: 'Book Your Free Curtain Measurement and Consultation in Bengaluru',
    summary:
      'Our specialists bring curated fabric and blind samples to your apartment or villa, take window-by-window measurements, and prepare an exact quote.',
    imageUrl: '/assets/assets/images/cat_curtains.jpg',
    imageAlt: 'Specialist bringing custom curtain and blind swatches for free home measurement in Bengaluru',
    priority: '1.0',
    changefreq: 'weekly',
  },
];

function escapeHtml(raw: string): string {
  return raw
    .replace(/&/g, '&amp;')
    .replace(/</g, '&lt;')
    .replace(/>/g, '&gt;')
    .replace(/"/g, '&quot;');
}

function escapeXml(raw: string): string {
  return escapeHtml(raw).replace(/'/g, '&apos;');
}

function renderSeoHtml(spec: {
  title: string;
  description: string;
  canonicalUrl: string;
  h1: string;
  summary: string;
  imageUrl: string;
  imageAlt: string;
  keywords: string[];
  structuredData: Record<string, unknown>;
  extraSectionHtml?: string;
}): string {
  const navLinks = PUBLIC_SEO_PAGES.map(
    (p) => `<a href="${escapeHtml(p.path)}">${escapeHtml(p.slug.replace(/-/g, ' '))}</a>`,
  ).join(' | ');

  return `<!DOCTYPE html>
<html lang="en-IN">
<head>
  <meta charset="UTF-8" />
  <meta name="viewport" content="width=device-width, initial-scale=1.0" />
  <title>${escapeHtml(spec.title)}</title>
  <meta name="description" content="${escapeHtml(spec.description)}" />
  <meta name="keywords" content="${escapeHtml(spec.keywords.join(', '))}" />
  <meta name="robots" content="index, follow, max-image-preview:large" />
  <link rel="canonical" href="${escapeHtml(spec.canonicalUrl)}" />
  <meta property="og:type" content="website" />
  <meta property="og:title" content="${escapeHtml(spec.title)}" />
  <meta property="og:description" content="${escapeHtml(spec.description)}" />
  <meta property="og:url" content="${escapeHtml(spec.canonicalUrl)}" />
  <meta property="og:image" content="${escapeHtml(SITE_BASE_URL + spec.imageUrl)}" />
  <meta name="twitter:card" content="summary_large_image" />
  <script type="application/ld+json">${JSON.stringify(spec.structuredData)}</script>
</head>
<body>
  <header>
    <nav aria-label="Primary Navigation">${navLinks}</nav>
  </header>
  <main>
    <h1>${escapeHtml(spec.h1)}</h1>
    <p>${escapeHtml(spec.summary)}</p>
    <figure>
      <img src="${escapeHtml(spec.imageUrl)}" alt="${escapeHtml(spec.imageAlt)}" loading="eager" width="1200" height="800" />
      <figcaption>${escapeHtml(spec.imageAlt)}</figcaption>
    </figure>
    ${spec.extraSectionHtml ?? ''}
    <section>
      <h2>Free Curtain Measurement and Consultation in Bengaluru</h2>
      <p>Book a free doorstep consultation across Indiranagar, Koramangala, Whitefield, HSR Layout, Jayanagar, and across Bengaluru.</p>
      <p><a href="/book-consultation">Book a Free Home Appointment</a> | <a href="/curtains">Custom Curtains in Bengaluru</a> | <a href="/roman-blinds">Roman Blinds in Bengaluru</a> | <a href="/wooden-blinds">Wooden Blinds in Bengaluru</a></p>
    </section>
  </main>
</body>
</html>`;
}

export function createSeoRouter(catalogRepository: CatalogRepository): Router {
  const router = Router();

  router.get('/robots.txt', (_req, res) => {
    res.setHeader('Content-Type', 'text/plain; charset=utf-8');
    res.status(200).send(
      [
        'User-agent: *',
        'Allow: /',
        'Disallow: /admin',
        'Disallow: /admin/',
        'Disallow: /team',
        'Disallow: /api/',
        '',
        `Sitemap: ${SITE_BASE_URL}/sitemap.xml`,
      ].join('\n'),
    );
  });

  router.get('/sitemap.xml', async (_req, res) => {
    const products = await catalogRepository.listProducts({ includeInactive: false });
    const today = new Date().toISOString().slice(0, 10);
    const urls = [
      ...PUBLIC_SEO_PAGES.map(
        (p) =>
          `  <url>\n    <loc>${escapeXml(SITE_BASE_URL + p.path)}</loc>\n    <lastmod>${today}</lastmod>\n    <changefreq>${p.changefreq}</changefreq>\n    <priority>${p.priority}</priority>\n  </url>`,
      ),
      ...products.map(
        (prod) =>
          `  <url>\n    <loc>${escapeXml(`${SITE_BASE_URL}/products/${prod.slug}`)}</loc>\n    <lastmod>${today}</lastmod>\n    <changefreq>weekly</changefreq>\n    <priority>0.8</priority>\n  </url>`,
      ),
    ];

    res.setHeader('Content-Type', 'application/xml; charset=utf-8');
    res.status(200).send(
      `<?xml version="1.0" encoding="UTF-8"?>\n<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">\n${urls.join('\n')}\n</urlset>`,
    );
  });

  router.get('/api/v1/seo/pages', (_req, res) => {
    res.status(200).json({ data: PUBLIC_SEO_PAGES });
  });

  router.get(['/seo/render', '/seo/render/:slug'], (req, res) => {
    const slug = (String(req.params.slug ?? 'home')).replace(/^\/+|\/+$/g, '') || 'home';
    const page =
      PUBLIC_SEO_PAGES.find((p) => p.slug === slug) ?? PUBLIC_SEO_PAGES[0];

    const structuredData = {
      '@context': 'https://schema.org',
      '@graph': [
        {
          '@type': 'HomeAndConstructionBusiness',
          name: 'Nikkoo Curtains',
          url: SITE_BASE_URL,
          areaServed: { '@type': 'City', name: 'Bengaluru' },
          description: page.description,
          makesOffer: {
            '@type': 'Offer',
            name: 'Free Curtain Measurement and Consultation',
            price: '0',
            priceCurrency: 'INR',
          },
        },
        {
          '@type': 'WebPage',
          name: page.title,
          url: `${SITE_BASE_URL}${page.path}`,
          description: page.description,
        },
      ],
    };

    res.setHeader('Content-Type', 'text/html; charset=utf-8');
    res.status(200).send(
      renderSeoHtml({
        title: page.title,
        description: page.description,
        canonicalUrl: `${SITE_BASE_URL}${page.path}`,
        h1: page.h1,
        summary: page.summary,
        imageUrl: page.imageUrl,
        imageAlt: page.imageAlt,
        keywords: page.keywords,
        structuredData,
      }),
    );
  });

  router.get('/seo/render/products/:idOrSlug', async (req, res) => {
    const product = await catalogRepository.findProductByIdOrSlug(
      String(req.params.idOrSlug),
    );
    if (!product) {
      res.status(404).send('Product not found');
      return;
    }

    const firstImg = product.images[0];
    const structuredData = {
      '@context': 'https://schema.org',
      '@type': 'Product',
      name: `${product.name} — Bengaluru`,
      description: product.description,
      material: product.material,
      color: product.colour,
      category: product.categoryName,
      brand: { '@type': 'Brand', name: 'Nikkoo Curtains' },
    };

    res.setHeader('Content-Type', 'text/html; charset=utf-8');
    res.status(200).send(
      renderSeoHtml({
        title: `${product.name} (${product.categoryName}) in Bengaluru — Nikkoo Curtains`,
        description: `${product.description} Material: ${product.material}. Colour: ${product.colour}. Book free curtain measurement in Bengaluru.`,
        canonicalUrl: `${SITE_BASE_URL}/products/${product.slug}`,
        h1: `${product.name} — ${product.categoryName} in Bengaluru`,
        summary: product.description,
        imageUrl: firstImg?.url ?? '/assets/assets/images/cat_curtains.jpg',
        imageAlt: firstImg?.altText || `${product.name} in ${product.colour}`,
        keywords: [
          product.name,
          `${product.categoryName} in Bengaluru`,
          'Free curtain measurement and consultation',
        ],
        structuredData,
        extraSectionHtml: `<section><h2>Specifications</h2><ul><li>Material: ${escapeHtml(product.material)}</li><li>Finish: ${escapeHtml(product.finish)}</li><li>Colour: ${escapeHtml(product.colour)}</li></ul></section>`,
      }),
    );
  });

  return router;
}
