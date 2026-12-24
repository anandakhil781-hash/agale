# Nikkoo Curtains — SEO Implementation Report

## 1. Addressing Flutter Web Indexing Limitations
Flutter Web renders UI inside CanvasKit/Skia, so meta tags inside `index.html` alone do not guarantee full search-engine indexing of inner routes (`/curtains`, `/roman-blinds`, `/wooden-blinds`, `/products/:slug`, `/book-consultation`). To ensure reliable crawling and indexing:
1. **Dedicated Crawler Pre-Renderer (`backend/src/modules/seo/seo.routes.ts`) + Nginx Bot Routing (`infra/nginx/nikkoo.conf`):**
   - Known search-engine user agents (`Googlebot`, `Bingbot`, `DuckDuckBot`, `LinkedInBot`, `WhatsApp`, `facebookexternalhit`) are routed at the Nginx layer to `/seo/render/:slug` and `/seo/render/products/:idOrSlug`.
   - Every crawler response renders semantic HTML5 containing unique `<title>`, `<meta name="description">`, `<link rel="canonical">`, Open Graph / Twitter cards, JSON-LD structured data, `<img alt="...">` attributes, and internal `<a href="...">` links across public routes.
2. **Static Fallback (`frontend/web/index.html`):**
   - Includes `HomeAndConstructionBusiness` and `FAQPage` JSON-LD schemas plus a semantic `<noscript>` section with Bengaluru service descriptions and internal navigation links.
3. **Runtime Page Titles (`frontend/lib/core/seo/seo_metadata.dart` & `nikkoo_page_scaffold.dart`):**
   - Updates the active browser title per route via `Title` widget using `NikkooSeoRegistry`.

## 2. Targeted Search Topics & Page Mapping
| Route | Page Title | Primary Topic Targets |
| :--- | :--- | :--- |
| `/` | Curtains in Bengaluru & Window Blinds \| Free Measurement — Nikkoo Curtains | Curtains in Bengaluru, Free curtain measurement and consultation |
| `/curtains` | Custom Curtains & Blackout Curtains in Bengaluru — Nikkoo Curtains | Custom curtains in Bengaluru, Blackout curtains |
| `/roman-blinds` | Roman Blinds in Bengaluru \| Tailored Fabric Blinds — Nikkoo Curtains | Roman blinds in Bengaluru |
| `/pvc-blinds` | PVC & Waterproof Window Blinds in Bengaluru — Nikkoo Curtains | Kitchen & utility PVC blinds |
| `/wooden-blinds` | Wooden Blinds in Bengaluru \| Natural Timber Blinds — Nikkoo Curtains | Wooden blinds in Bengaluru |
| `/book-consultation` | Free Curtain Measurement & Consultation in Bengaluru — Nikkoo Curtains | Free curtain measurement and consultation |

## 3. Technical SEO Files & Verification
- **`robots.txt`** (`frontend/web/robots.txt` & `GET /robots.txt`): Allows public pages, disallows `/admin`, `/admin/`, `/team`, and `/api/`, and links `Sitemap: https://nikkoocurtains.com/sitemap.xml`.
- **`sitemap.xml`** (`frontend/web/sitemap.xml` & `GET /sitemap.xml`): Lists all 10 static showroom routes and dynamically appends every active catalog `/products/:slug` URL from `CatalogRepository`.
- **Image Optimisation & Alt Text:** `NikkooResponsiveImage` computes `cacheWidth` from `MediaQuery.devicePixelRatioOf(context)` and wraps every image with `Semantics(label: altText, image: true)`. Crawler HTML outputs `<img src="..." alt="...">` with dimensions and `loading="eager"`.
- **Verified Automated SEO Checks:** `backend/tests/phase10_readiness.test.ts` verified HTTP `200`, XML/HTML headers, canonical links, JSON-LD `@type` schemas, non-empty `alt` text, internal links, and all Bengaluru keyword targets on rendered responses.
