import '../router/app_routes.dart';

class RouteSeoMeta {
  const RouteSeoMeta({
    required this.title,
    required this.description,
    required this.canonicalPath,
    this.categorySlug,
  });

  final String title;
  final String description;
  final String canonicalPath;
  final String? categorySlug;
}

/// Central Bengaluru-focused SEO metadata registry mapped by public route.
abstract final class NikkooSeoRegistry {
  static const Map<String, RouteSeoMeta> byRoute = <String, RouteSeoMeta>{
    AppRoutes.home: RouteSeoMeta(
      title: 'Curtains in Bengaluru & Window Blinds | Free Measurement — Nikkoo Curtains',
      description:
          'Custom curtains in Bengaluru, blackout curtains, Roman blinds, and wooden blinds with free home measurement and consultation.',
      canonicalPath: '/',
    ),
    AppRoutes.curtains: RouteSeoMeta(
      title: 'Custom Curtains & Blackout Curtains in Bengaluru — Nikkoo Curtains',
      description:
          'Tailored sheer, linen, and blackout curtains in Bengaluru with free home measurement and clean installation.',
      canonicalPath: '/curtains',
      categorySlug: 'curtains',
    ),
    AppRoutes.romanBlinds: RouteSeoMeta(
      title: 'Roman Blinds in Bengaluru | Bespoke Fabric Blinds — Nikkoo Curtains',
      description:
          'Tailored Roman blinds in Bengaluru with blackout and dimout lining options and complimentary consultation.',
      canonicalPath: '/roman-blinds',
      categorySlug: 'roman-blinds',
    ),
    AppRoutes.pvcBlinds: RouteSeoMeta(
      title: 'PVC & Waterproof Window Blinds in Bengaluru — Nikkoo Curtains',
      description:
          'Moisture-resistant PVC venetian and roller blinds for Bengaluru kitchens and utility balconies.',
      canonicalPath: '/pvc-blinds',
      categorySlug: 'pvc-blinds',
    ),
    AppRoutes.woodenBlinds: RouteSeoMeta(
      title: 'Wooden Blinds in Bengaluru | Natural Timber Blinds — Nikkoo Curtains',
      description:
          'Handpicked basswood and bamboo wooden blinds in Bengaluru with doorstep swatch selection.',
      canonicalPath: '/wooden-blinds',
      categorySlug: 'wooden-blinds',
    ),
    AppRoutes.catalogue: RouteSeoMeta(
      title: 'Curtains & Window Blinds Catalogue in Bengaluru — Nikkoo Curtains',
      description:
          'Explore curated curtains, blackout drapes, Roman blinds, PVC blinds, and wooden blinds.',
      canonicalPath: '/catalogue',
    ),
    AppRoutes.projects: RouteSeoMeta(
      title: 'Window Styling & Interior Inspiration — Nikkoo Curtains Bengaluru',
      description:
          'Sample interior transformations showcasing layered curtains and window blinds.',
      canonicalPath: '/projects',
    ),
    AppRoutes.about: RouteSeoMeta(
      title: 'About Nikkoo Curtains | Doorstep Window Styling in Bengaluru',
      description:
          'Meet the Bengaluru consultation-first team making custom curtains and blinds effortless.',
      canonicalPath: '/about',
    ),
    AppRoutes.contact: RouteSeoMeta(
      title: 'Contact Nikkoo Curtains Bengaluru | Book Free Measurement',
      description:
          'Contact Nikkoo Curtains in Bengaluru via WhatsApp, phone, or email for a free home visit.',
      canonicalPath: '/contact',
    ),
    AppRoutes.booking: RouteSeoMeta(
      title: 'Free Curtain Measurement & Consultation in Bengaluru — Nikkoo Curtains',
      description:
          'Book your free home curtain measurement and swatch consultation anywhere in Bengaluru.',
      canonicalPath: '/book-consultation',
    ),
  };

  static RouteSeoMeta forPath(String path) {
    if (byRoute.containsKey(path)) return byRoute[path]!;
    if (path.startsWith('/products/')) {
      return RouteSeoMeta(
        title: 'Product Details — Nikkoo Curtains Bengaluru',
        description:
            'Custom window treatments in Bengaluru with free doorstep measurement and installation.',
        canonicalPath: path,
      );
    }
    return byRoute[AppRoutes.home]!;
  }
}
