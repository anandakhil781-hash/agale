import 'package:flutter/material.dart';
import '../theme/nikkoo_colors.dart';

/// Responsive, memory-optimised image widget supporting both bundled assets and CDN URLs.
class NikkooResponsiveImage extends StatelessWidget {
  const NikkooResponsiveImage({
    super.key,
    required this.source,
    required this.altText,
    this.fit = BoxFit.cover,
    this.placeholderColor = NikkooColors.softCream,
    this.fallbackIcon = Icons.curtains_rounded,
    this.borderRadius,
  });

  final String source;
  final String altText;
  final BoxFit fit;
  final Color placeholderColor;
  final IconData fallbackIcon;
  final BorderRadius? borderRadius;

  bool get _isNetwork =>
      source.startsWith('http://') || source.startsWith('https://');

  @override
  Widget build(BuildContext context) {
    final devicePixelRatio = MediaQuery.devicePixelRatioOf(context);

    Widget content = LayoutBuilder(
      builder: (context, constraints) {
        final rawWidth = constraints.maxWidth.isFinite && constraints.maxWidth > 0
            ? (constraints.maxWidth * devicePixelRatio).round().clamp(120, 1920)
            : null;

        final image = _isNetwork
            ? Image.network(
                source,
                fit: fit,
                cacheWidth: rawWidth,
                semanticLabel: altText,
                loadingBuilder: (context, child, loadingProgress) {
                  if (loadingProgress == null) return child;
                  return ColoredBox(
                    color: placeholderColor,
                    child: const Center(
                      child: SizedBox(
                        width: 24,
                        height: 24,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: NikkooColors.charcoal,
                        ),
                      ),
                    ),
                  );
                },
                errorBuilder: (_, _, _) => _FallbackBox(
                  color: placeholderColor,
                  icon: fallbackIcon,
                ),
              )
            : Image.asset(
                source,
                fit: fit,
                cacheWidth: rawWidth,
                semanticLabel: altText,
                errorBuilder: (_, _, _) => _FallbackBox(
                  color: placeholderColor,
                  icon: fallbackIcon,
                ),
              );

        return Semantics(
          label: altText,
          image: true,
          child: image,
        );
      },
    );

    if (borderRadius != null) {
      content = ClipRRect(borderRadius: borderRadius!, child: content);
    }

    return content;
  }
}

class _FallbackBox extends StatelessWidget {
  const _FallbackBox({
    required this.color,
    required this.icon,
  });

  final Color color;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: color,
      child: Center(
        child: Icon(
          icon,
          size: 48,
          color: NikkooColors.charcoal.withValues(alpha: 0.65),
        ),
      ),
    );
  }
}
