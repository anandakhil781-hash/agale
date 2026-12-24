import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/nikkoo_spacing.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/theme/nikkoo_colors.dart';
import '../../../core/widgets/nikkoo_buttons.dart';
import '../../../core/widgets/nikkoo_error_state.dart';
import '../../../core/widgets/nikkoo_loading_state.dart';
import '../../../core/widgets/nikkoo_motion.dart';
import '../../../core/widgets/nikkoo_responsive_container.dart';
import '../../../core/widgets/nikkoo_responsive_image.dart';
import '../../../core/widgets/nikkoo_section_heading.dart';
import '../../../shared/models/catalog_models.dart';
import '../../../shared/services/catalog_repository.dart';
import '../../../shared/widgets/nikkoo_appointment_banner.dart';
import '../../../shared/widgets/sample_badge.dart';

/// Data-driven Inspiration & Sample Projects gallery with Before/After and multi-image views.
class ProjectsPage extends ConsumerStatefulWidget {
  const ProjectsPage({super.key});

  @override
  ConsumerState<ProjectsPage> createState() => _ProjectsPageState();
}

class _ProjectsPageState extends ConsumerState<ProjectsPage> {
  String? _selectedCategorySlug;

  void _openProjectDialog(BuildContext context, GalleryProject project) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => _ProjectDetailDialog(
        project: project,
        onBookSimilar: () {
          Navigator.of(dialogContext).pop();
          context.go(AppRoutes.booking);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final categoriesAsync = ref.watch(catalogCategoriesProvider);
    final projectsAsync = ref.watch(galleryProjectsProvider(_selectedCategorySlug));

    return Column(
      children: [
        NikkooFadeSlideIn(
          child: NikkooResponsiveContainer(
            verticalPadding: NikkooSpacing.xl,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const NikkooSectionHeading(
                  eyebrow: 'Inspiration & Projects',
                  eyebrowColor: NikkooColors.butterYellow,
                  title: 'Room Inspiration & Sample Concepts',
                  subtitle:
                      'Browse structured room concepts with fabric details, colour notes, before/after views, and multi-photo galleries. All initial cards are marked as sample content.',
                  trailing: SampleContentBadge(label: 'Sample Showcase Gallery'),
                ),
                const SizedBox(height: NikkooSpacing.lg),
                categoriesAsync.when(
                  data: (categories) => Wrap(
                    spacing: NikkooSpacing.xs,
                    runSpacing: NikkooSpacing.xs,
                    children: [
                      ChoiceChip(
                        label: const Text('All'),
                        selected: _selectedCategorySlug == null,
                        selectedColor: NikkooColors.pastelPink,
                        backgroundColor: NikkooColors.softCream,
                        side: const BorderSide(color: NikkooColors.border),
                        onSelected: (_) => setState(() => _selectedCategorySlug = null),
                      ),
                      for (final cat in categories)
                        ChoiceChip(
                          label: Text(cat.name),
                          selected: _selectedCategorySlug == cat.slug,
                          selectedColor: NikkooColors.pastelPink,
                          backgroundColor: NikkooColors.softCream,
                          side: const BorderSide(color: NikkooColors.border),
                          onSelected: (_) =>
                              setState(() => _selectedCategorySlug = cat.slug),
                        ),
                    ],
                  ),
                  loading: () => const SizedBox.shrink(),
                  error: (_, _) => const SizedBox.shrink(),
                ),
                const SizedBox(height: NikkooSpacing.xl),
                projectsAsync.when(
                  loading: () => const NikkooLoadingState(message: 'Loading gallery...'),
                  error: (err, _) => NikkooErrorState(
                    message: err.toString(),
                    onRetry: () => ref.invalidate(
                      galleryProjectsProvider(_selectedCategorySlug),
                    ),
                  ),
                  data: (projects) => NikkooResponsiveGrid(
                    children: [
                      for (final project in projects)
                        NikkooHoverLift(
                          child: Card(
                            clipBehavior: Clip.antiAlias,
                            child: InkWell(
                              onTap: () => _openProjectDialog(context, project),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  AspectRatio(
                                    aspectRatio: 4 / 3,
                                    child: project.coverImage != null
                                        ? NikkooResponsiveImage(
                                            source: project.coverImage!.url,
                                            altText: project.coverImage!.altText,
                                          )
                                        : Container(color: NikkooColors.softCream),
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
                                            if (project.isSample)
                                              const SampleContentBadge(
                                                label: 'Sample Showcase',
                                              ),
                                            SampleContentBadge(
                                              label: project.roomType,
                                              backgroundColor: NikkooColors.lavender,
                                            ),
                                            if (project.beforePhotos.isNotEmpty &&
                                                project.afterPhotos.isNotEmpty)
                                              const SampleContentBadge(
                                                label: 'Before / After',
                                                backgroundColor: NikkooColors.sageGreen,
                                              ),
                                          ],
                                        ),
                                        const SizedBox(height: NikkooSpacing.sm),
                                        Text(project.title, style: textTheme.titleLarge),
                                        const SizedBox(height: NikkooSpacing.xs),
                                        Text(
                                          '${project.fabricDetails} • ${project.colourDetails}',
                                          style: textTheme.bodySmall,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                        const SizedBox(height: NikkooSpacing.xs),
                                        Text(project.description, style: textTheme.bodyMedium),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const NikkooAppointmentBanner(
          backgroundColor: NikkooColors.lavender,
        ),
      ],
    );
  }
}

class _ProjectDetailDialog extends StatefulWidget {
  const _ProjectDetailDialog({
    required this.project,
    required this.onBookSimilar,
  });

  final GalleryProject project;
  final VoidCallback onBookSimilar;

  @override
  State<_ProjectDetailDialog> createState() => _ProjectDetailDialogState();
}

class _ProjectDetailDialogState extends State<_ProjectDetailDialog> {
  bool _showBeforeAfter = false;
  int _galleryIndex = 0;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final project = widget.project;
    final gallery = project.galleryImages;
    final activeIndex = _galleryIndex < gallery.length ? _galleryIndex : 0;

    return Dialog(
      backgroundColor: NikkooColors.warmWhite,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(NikkooRadii.lg),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 760),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(NikkooSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Wrap(
                    spacing: NikkooSpacing.xs,
                    children: [
                      if (project.isSample)
                        const SampleContentBadge(label: 'Sample Showcase'),
                      SampleContentBadge(
                        label: project.roomType,
                        backgroundColor: NikkooColors.lavender,
                      ),
                    ],
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
              const SizedBox(height: NikkooSpacing.sm),
              Text(project.title, style: textTheme.headlineSmall),
              const SizedBox(height: NikkooSpacing.md),
              Wrap(
                spacing: NikkooSpacing.xs,
                children: [
                  ChoiceChip(
                    label: Text('Gallery (${gallery.length})'),
                    selected: !_showBeforeAfter,
                    selectedColor: NikkooColors.pastelPink,
                    onSelected: (_) => setState(() => _showBeforeAfter = false),
                  ),
                  ChoiceChip(
                    label: const Text('Before & After'),
                    selected: _showBeforeAfter,
                    selectedColor: NikkooColors.sageGreen,
                    onSelected: (_) => setState(() => _showBeforeAfter = true),
                  ),
                ],
              ),
              const SizedBox(height: NikkooSpacing.md),
              if (!_showBeforeAfter) ...[
                if (gallery.isNotEmpty)
                  ClipRRect(
                    borderRadius: BorderRadius.circular(NikkooRadii.md),
                    child: AspectRatio(
                      aspectRatio: 16 / 10,
                      child: NikkooResponsiveImage(
                        source: gallery[activeIndex].url,
                        altText: gallery[activeIndex].altText,
                      ),
                    ),
                  ),
                if (gallery.length > 1) ...[
                  const SizedBox(height: NikkooSpacing.sm),
                  Wrap(
                    spacing: NikkooSpacing.xs,
                    runSpacing: NikkooSpacing.xs,
                    children: [
                      for (var i = 0; i < gallery.length; i++)
                        InkWell(
                          onTap: () => setState(() => _galleryIndex = i),
                          child: Container(
                            width: 76,
                            height: 56,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(NikkooRadii.sm),
                              border: Border.all(
                                color: i == activeIndex
                                    ? NikkooColors.charcoal
                                    : NikkooColors.border,
                                width: i == activeIndex ? 2 : 1,
                              ),
                            ),
                            clipBehavior: Clip.antiAlias,
                            child: NikkooResponsiveImage(
                              source: gallery[i].url,
                              altText: gallery[i].altText,
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ] else ...[
                NikkooResponsiveGrid(
                  maxColumns: 2,
                  spacing: NikkooSpacing.md,
                  children: [
                    _BeforeAfterTile(
                      label: 'Before (Sample)',
                      badgeColor: NikkooColors.lightPeach,
                      image: project.beforePhotos.isNotEmpty
                          ? project.beforePhotos.first
                          : null,
                    ),
                    _BeforeAfterTile(
                      label: 'After (Sample)',
                      badgeColor: NikkooColors.sageGreen,
                      image: project.afterPhotos.isNotEmpty
                          ? project.afterPhotos.first
                          : null,
                    ),
                  ],
                ),
              ],
              const SizedBox(height: NikkooSpacing.md),
              Text(project.description, style: textTheme.bodyLarge),
              const SizedBox(height: NikkooSpacing.md),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(NikkooSpacing.md),
                decoration: BoxDecoration(
                  color: NikkooColors.softCream,
                  borderRadius: BorderRadius.circular(NikkooRadii.sm),
                  border: Border.all(color: NikkooColors.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Fabric Details: ${project.fabricDetails}', style: textTheme.bodyMedium),
                    const SizedBox(height: 4),
                    Text('Colour Details: ${project.colourDetails}', style: textTheme.bodyMedium),
                  ],
                ),
              ),
              const SizedBox(height: NikkooSpacing.lg),
              Wrap(
                spacing: NikkooSpacing.sm,
                runSpacing: NikkooSpacing.sm,
                children: [
                  NikkooPrimaryButton(
                    label: 'Request Similar Look',
                    onPressed: widget.onBookSimilar,
                  ),
                  NikkooSecondaryButton(
                    label: 'Close',
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BeforeAfterTile extends StatelessWidget {
  const _BeforeAfterTile({
    required this.label,
    required this.badgeColor,
    required this.image,
  });

  final String label;
  final Color badgeColor;
  final CatalogImage? image;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SampleContentBadge(label: label, backgroundColor: badgeColor),
        const SizedBox(height: NikkooSpacing.xs),
        ClipRRect(
          borderRadius: BorderRadius.circular(NikkooRadii.sm),
          child: AspectRatio(
            aspectRatio: 4 / 3,
            child: image != null
                ? NikkooResponsiveImage(
                    source: image!.url,
                    altText: image!.altText,
                  )
                : Container(color: NikkooColors.softCream),
          ),
        ),
      ],
    );
  }
}
