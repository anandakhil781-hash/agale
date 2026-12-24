import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/constants/nikkoo_spacing.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/theme/nikkoo_colors.dart';
import '../../../core/widgets/nikkoo_buttons.dart';
import '../../../core/widgets/nikkoo_motion.dart';
import '../../../core/widgets/nikkoo_responsive_container.dart';
import '../../../core/widgets/nikkoo_responsive_image.dart';
import '../../../core/widgets/nikkoo_section_heading.dart';
import '../../../shared/data/nikkoo_sample_catalog.dart';
import '../../../shared/widgets/design_to_done_steps.dart';
import '../../../shared/widgets/nikkoo_appointment_banner.dart';
import '../../../shared/widgets/nikkoo_product_card.dart';
import '../../../shared/widgets/sample_badge.dart';

class _HeroSlide {
  const _HeroSlide({
    required this.imageAsset,
    required this.altText,
  });

  final String imageAsset;
  final String altText;
}

/// Complete customer-facing Homepage with full-screen welcoming hero and all editorial sections.
class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final GlobalKey _categoriesKey = GlobalKey();
  final PageController _heroPageController = PageController();
  int _heroSlideIndex = 0;

  static const Color _coralCta = Color(0xFFB83E54);

  static const List<_HeroSlide> _heroSlides = <_HeroSlide>[
    _HeroSlide(
      imageAsset: NikkooSampleCatalog.heroImage,
      altText:
          'Full-length sunlit linen sheer and blackout curtains tailored for a modern living room',
    ),
    _HeroSlide(
      imageAsset: 'assets/images/inspiration_lounge.jpg',
      altText:
          'Layered pastel drapery and tailored blinds in an airy contemporary lounge',
    ),
    _HeroSlide(
      imageAsset: 'assets/images/cat_curtains.jpg',
      altText:
          'Custom sage mist curtains fitted from ceiling to floor in a peaceful bedroom',
    ),
  ];

  @override
  void dispose() {
    _heroPageController.dispose();
    super.dispose();
  }

  void _stepHeroSlide(int delta) {
    final next = (_heroSlideIndex + delta) % _heroSlides.length;
    final target = next < 0 ? _heroSlides.length - 1 : next;
    _heroPageController.animateToPage(
      target,
      duration: const Duration(milliseconds: 350),
      curve: Curves.easeOutCubic,
    );
  }

  void _scrollToCollections() {
    final targetContext = _categoriesKey.currentContext;
    if (targetContext != null) {
      Scrollable.ensureVisible(
        targetContext,
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeOutCubic,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final viewport = MediaQuery.sizeOf(context);
    final isWide = viewport.width >= 760;
    final heroHeight = isWide
        ? (viewport.height - 168).clamp(520.0, 740.0)
        : 480.0;

    return Column(
      children: [
        // 1. Full-Screen Edge-to-Edge Welcoming Hero Banner
        NikkooFadeSlideIn(
          child: Column(
            children: [
              SizedBox(
                width: double.infinity,
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          PageView.builder(
                            controller: _heroPageController,
                            itemCount: _heroSlides.length,
                            onPageChanged: (idx) =>
                                setState(() => _heroSlideIndex = idx),
                            itemBuilder: (context, idx) {
                              final slide = _heroSlides[idx];
                              return NikkooResponsiveImage(
                                source: slide.imageAsset,
                                altText: slide.altText,
                                fit: BoxFit.cover,
                              );
                            },
                          ),
                          const DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.centerLeft,
                                end: Alignment.centerRight,
                                stops: <double>[0.0, 0.45, 0.85, 1.0],
                                colors: <Color>[
                                  Color(0xDE1E1915),
                                  Color(0xB81E1915),
                                  Color(0x2E1E1915),
                                  Color(0x141E1915),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    ConstrainedBox(
                      constraints: BoxConstraints(minHeight: heroHeight),
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(
                            maxWidth: AppConstants.maxContentWidth,
                          ),
                          child: Padding(
                            padding: EdgeInsets.fromLTRB(
                              isWide ? 72 : 52,
                              NikkooSpacing.xl,
                              isWide ? 72 : 52,
                              NikkooSpacing.xl,
                            ),
                            child: Align(
                              alignment: Alignment.centerLeft,
                              child: ConstrainedBox(
                                constraints: const BoxConstraints(maxWidth: 560),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Semantics(
                                      header: true,
                                      child: Text(
                                        'Windows deserve a little more love.',
                                        style: (isWide
                                                ? textTheme.displayLarge
                                                : textTheme.displayMedium)
                                            ?.copyWith(
                                          fontFamily: 'Georgia',
                                          fontFamilyFallback: const <String>[
                                            'Times New Roman',
                                            'serif',
                                          ],
                                          color: Colors.white,
                                          height: 1.1,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: NikkooSpacing.md),
                                    Text(
                                      'Discover beautiful curtains and blinds, carefully selected for your home. From fabric selection to final installation, we take care of everything.',
                                      style: textTheme.bodyLarge?.copyWith(
                                        color: Colors.white.withValues(alpha: 0.94),
                                        height: 1.55,
                                      ),
                                    ),
                                    const SizedBox(height: NikkooSpacing.lg),
                                    Wrap(
                                      spacing: NikkooSpacing.sm,
                                      runSpacing: NikkooSpacing.sm,
                                      children: [
                                        NikkooPrimaryButton(
                                          label: 'Book a Free Home Appointment',
                                          backgroundColor: _coralCta,
                                          foregroundColor: Colors.white,
                                          onPressed: () =>
                                              context.go(AppRoutes.booking),
                                        ),
                                        OutlinedButton(
                                          style: OutlinedButton.styleFrom(
                                            foregroundColor: Colors.white,
                                            backgroundColor: const Color(
                                              0x551E1915,
                                            ),
                                            side: const BorderSide(
                                              color: Colors.white70,
                                            ),
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: NikkooSpacing.lg,
                                              vertical: NikkooSpacing.md,
                                            ),
                                            shape: RoundedRectangleBorder(
                                              borderRadius: BorderRadius.circular(
                                                NikkooRadii.pill,
                                              ),
                                            ),
                                          ),
                                          onPressed: _scrollToCollections,
                                          child: const Text('Explore Collections'),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      left: 8,
                      top: 0,
                      bottom: 40,
                      child: Center(
                        child: _HeroArrowButton(
                          icon: Icons.chevron_left_rounded,
                          tooltip: 'Previous inspiration photo',
                          onPressed: () => _stepHeroSlide(-1),
                        ),
                      ),
                    ),
                    Positioned(
                      right: 8,
                      top: 0,
                      bottom: 40,
                      child: Center(
                        child: _HeroArrowButton(
                          icon: Icons.chevron_right_rounded,
                          tooltip: 'Next inspiration photo',
                          onPressed: () => _stepHeroSlide(1),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              if (isWide)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: NikkooSpacing.lg,
                    vertical: NikkooSpacing.md,
                  ),
                  decoration: const BoxDecoration(
                    color: NikkooColors.surfaceWhite,
                    border: Border(
                      bottom: BorderSide(color: NikkooColors.border),
                    ),
                  ),
                  child: Wrap(
                    alignment: WrapAlignment.center,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: NikkooSpacing.lg,
                    runSpacing: NikkooSpacing.sm,
                    children: [
                      Text(
                        'Free Consultation   |   Doorstep Fabric Swatches   |   Custom Tailored Installation',
                        style: textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w500,
                          color: NikkooColors.charcoal,
                        ),
                      ),
                      NikkooPrimaryButton(
                        label: 'Book an Appointment',
                        backgroundColor: _coralCta,
                        foregroundColor: Colors.white,
                        onPressed: () => context.go(AppRoutes.booking),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),

        // 2. Introduction to Nikkoo
        NikkooResponsiveContainer(
          verticalPadding: NikkooSpacing.xl,
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(NikkooSpacing.xl),
            decoration: BoxDecoration(
              color: NikkooColors.lavender.withValues(alpha: 0.32),
              borderRadius: BorderRadius.circular(NikkooRadii.lg),
              border: Border.all(color: NikkooColors.border),
            ),
            child: NikkooSectionHeading(
              eyebrow: 'Welcome to Nikkoo',
              eyebrowColor: NikkooColors.lavender,
              title: 'Thoughtful window styling, designed in the light of your own rooms.',
              subtitle:
                  'Choosing fabrics from tiny thumbnails rarely works. Nikkoo is an online-first drapery studio built around complimentary home visits—so you can hold real linen, blackout, timber, and PVC swatches beside your walls before anything is stitched.',
              trailing: NikkooSecondaryButton(
                label: 'Our Story',
                pastelBackground: NikkooColors.warmWhite,
                onPressed: () => context.go(AppRoutes.about),
              ),
            ),
          ),
        ),

        // 3. Product Categories
        Container(
          key: _categoriesKey,
          child: NikkooResponsiveContainer(
            verticalPadding: NikkooSpacing.xl,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                NikkooSectionHeading(
                  eyebrow: 'Product Categories',
                  eyebrowColor: NikkooColors.pastelPink,
                  title: 'Explore Collections',
                  subtitle:
                      'Four signature window categories, tailored to your dimensions and hardware preferences.',
                  trailing: NikkooSecondaryButton(
                    label: 'Browse Full Catalogue',
                    onPressed: () => context.go(AppRoutes.catalogue),
                  ),
                ),
                const SizedBox(height: NikkooSpacing.lg),
                NikkooResponsiveGrid(
                  maxColumns: 2,
                  children: [
                    for (final category in NikkooSampleCatalog.allCategories)
                      NikkooProductCard(
                        title: category.categoryLabel,
                        category: 'Collection',
                        description: category.heroSubtitle,
                        imageAsset: category.heroImageAsset,
                        accentColor: category.accentColor,
                        swatches: [
                          for (final f in category.availableFinishes.take(4)) f.color,
                        ],
                        priceHint: 'Explore →',
                        onTap: () => context.go(category.route),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),

        // 4. Our Process ("Design to Done in 4 Steps") — Directly below Explore Collections
        const NikkooResponsiveContainer(
          verticalPadding: NikkooSpacing.xxl,
          child: DesignToDoneSteps(),
        ),

        // 5. Testimonials / Client Stories
        NikkooResponsiveContainer(
          verticalPadding: NikkooSpacing.xxl,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const NikkooSectionHeading(
                eyebrow: 'Client Stories • Sample Preview',
                eyebrowColor: NikkooColors.pastelPink,
                title: 'How Homeowners Experience Nikkoo',
                subtitle:
                    'Placeholder preview cards formatted for verified customer feedback once live orders are completed.',
                trailing: SampleContentBadge(label: 'Sample Placeholders'),
              ),
              const SizedBox(height: NikkooSpacing.lg),
              NikkooResponsiveGrid(
                children: [
                  for (final t in NikkooSampleCatalog.sampleTestimonials)
                    Container(
                      padding: const EdgeInsets.all(NikkooSpacing.lg),
                      decoration: BoxDecoration(
                        color: t.accentColor.withValues(alpha: 0.35),
                        borderRadius: BorderRadius.circular(NikkooRadii.md),
                        border: Border.all(color: NikkooColors.border),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SampleContentBadge(
                            label: t.contextTag,
                            backgroundColor: NikkooColors.warmWhite,
                          ),
                          const SizedBox(height: NikkooSpacing.md),
                          Text(
                            t.quote,
                            style: textTheme.bodyLarge,
                          ),
                          const SizedBox(height: NikkooSpacing.md),
                          Text(
                            t.label,
                            style: textTheme.labelLarge?.copyWith(
                              color: NikkooColors.charcoalMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),

        // 4. Why Choose Nikkoo?
        NikkooResponsiveContainer(
          verticalPadding: NikkooSpacing.xl,
          backgroundColor: NikkooColors.softCream,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const NikkooSectionHeading(
                eyebrow: 'Why Choose Nikkoo?',
                eyebrowColor: NikkooColors.sageGreen,
                title: 'Zero guesswork from first swatch to final installation.',
              ),
              const SizedBox(height: NikkooSpacing.lg),
              const NikkooResponsiveGrid(
                maxColumns: 4,
                children: [
                  _BenefitCard(
                    icon: Icons.palette_outlined,
                    color: NikkooColors.pastelPink,
                    title: 'Home Swatch Viewing',
                    body: 'Compare textures and opacity in your home’s real morning and evening light.',
                  ),
                  _BenefitCard(
                    icon: Icons.straighten_rounded,
                    color: NikkooColors.softSkyBlue,
                    title: 'Exact Measurements',
                    body: 'Every window is measured room-by-room for clean drops, pleats, and recess fits.',
                  ),
                  _BenefitCard(
                    icon: Icons.content_cut_rounded,
                    color: NikkooColors.butterYellow,
                    title: 'Tailored Craftsmanship',
                    body: 'Stitched and finished to order with dependable tracks, rods, and lift hardware.',
                  ),
                  _BenefitCard(
                    icon: Icons.handyman_outlined,
                    color: NikkooColors.sageGreen,
                    title: 'Tidy Installation',
                    body: 'Our installation team mounts hardware, steams panels, and cleans up before leaving.',
                  ),
                ],
              ),
            ],
          ),
        ),

        // 7. Featured Designs (Sample Content)
        NikkooResponsiveContainer(
          verticalPadding: NikkooSpacing.xl,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const NikkooSectionHeading(
                eyebrow: 'Featured Designs • Sample',
                eyebrowColor: NikkooColors.butterYellow,
                title: 'Curated Sample Pairings',
                subtitle:
                    'Sample combinations illustrating our fabric palettes, pleats, and blind finishes.',
                trailing: SampleContentBadge(label: 'Sample Catalog Preview'),
              ),
              const SizedBox(height: NikkooSpacing.lg),
              NikkooResponsiveGrid(
                children: [
                  for (final design in NikkooSampleCatalog.featuredDesigns)
                    NikkooProductCard(
                      title: design.title,
                      category: '${design.category} • Sample',
                      description: design.description,
                      imageAsset: design.imageAsset,
                      accentColor: design.accentColor,
                      swatches: design.swatches,
                      priceHint: 'View Category',
                      onTap: () => context.go(design.route),
                    ),
                ],
              ),
            ],
          ),
        ),

        // 7. Recent Projects (Clearly Marked Sample Content)
        NikkooResponsiveContainer(
          verticalPadding: NikkooSpacing.xl,
          backgroundColor: NikkooColors.softCream,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              NikkooSectionHeading(
                eyebrow: 'Inspiration Gallery',
                eyebrowColor: NikkooColors.softSkyBlue,
                title: 'Sample Room Concepts',
                subtitle:
                    'Illustrative sample room setups showing how Nikkoo curtains and blinds layer together. Real client installs will replace these samples as projects launch.',
                trailing: NikkooSecondaryButton(
                  label: 'All Sample Inspiration',
                  pastelBackground: NikkooColors.warmWhite,
                  onPressed: () => context.go(AppRoutes.projects),
                ),
              ),
              const SizedBox(height: NikkooSpacing.lg),
              NikkooResponsiveGrid(
                children: [
                  for (final project in NikkooSampleCatalog.sampleProjects.take(3))
                    Card(
                      clipBehavior: Clip.antiAlias,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          AspectRatio(
                            aspectRatio: 16 / 10,
                            child: Image.asset(
                              project.imageAsset,
                              fit: BoxFit.cover,
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.all(NikkooSpacing.md),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Wrap(
                                  spacing: NikkooSpacing.xs,
                                  runSpacing: NikkooSpacing.xs,
                                  children: [
                                    const SampleContentBadge(label: 'Sample Showcase'),
                                    SampleContentBadge(
                                      label: project.roomType,
                                      backgroundColor: project.accentColor,
                                    ),
                                  ],
                                ),
                                const SizedBox(height: NikkooSpacing.sm),
                                Text(project.title, style: textTheme.titleLarge),
                                const SizedBox(height: NikkooSpacing.xs),
                                Text(project.summary, style: textTheme.bodyMedium),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),

        // 9. FAQs
        NikkooResponsiveContainer(
          verticalPadding: NikkooSpacing.xl,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const NikkooSectionHeading(
                eyebrow: 'FAQs',
                eyebrowColor: NikkooColors.sageGreen,
                title: 'Frequently Asked Questions',
              ),
              const SizedBox(height: NikkooSpacing.lg),
              for (final faq in NikkooSampleCatalog.faqs)
                Padding(
                  padding: const EdgeInsets.only(bottom: NikkooSpacing.sm),
                  child: Card(
                    child: Theme(
                      data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
                      child: ExpansionTile(
                        tilePadding: const EdgeInsets.symmetric(
                          horizontal: NikkooSpacing.md,
                          vertical: NikkooSpacing.xxs,
                        ),
                        childrenPadding: const EdgeInsets.fromLTRB(
                          NikkooSpacing.md,
                          0,
                          NikkooSpacing.md,
                          NikkooSpacing.md,
                        ),
                        title: Text(faq.question, style: textTheme.titleMedium),
                        children: [
                          Align(
                            alignment: Alignment.centerLeft,
                            child: Text(faq.answer, style: textTheme.bodyMedium),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),

        // 10. Final Appointment CTA
        const NikkooAppointmentBanner(),
      ],
    );
  }
}

class _BenefitCard extends StatelessWidget {
  const _BenefitCard({
    required this.icon,
    required this.color,
    required this.title,
    required this.body,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(NikkooSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(NikkooSpacing.sm),
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(NikkooRadii.sm),
              ),
              child: Icon(icon, color: NikkooColors.charcoal),
            ),
            const SizedBox(height: NikkooSpacing.md),
            Text(title, style: textTheme.titleLarge),
            const SizedBox(height: NikkooSpacing.xs),
            Text(body, style: textTheme.bodyMedium),
          ],
        ),
      ),
    );
  }
}

class _HeroArrowButton extends StatelessWidget {
  const _HeroArrowButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0x661E1915),
      shape: const CircleBorder(),
      child: IconButton(
        tooltip: tooltip,
        onPressed: onPressed,
        icon: Icon(icon, color: Colors.white),
      ),
    );
  }
}
