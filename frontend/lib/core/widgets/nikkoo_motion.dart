import 'package:flutter/material.dart';

/// Subtle one-shot fade and vertical slide entrance transition.
class NikkooFadeSlideIn extends StatelessWidget {
  const NikkooFadeSlideIn({
    super.key,
    required this.child,
    this.duration = const Duration(milliseconds: 280),
    this.offsetY = 14,
  });

  final Widget child;
  final Duration duration;
  final double offsetY;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: 1),
      duration: duration,
      curve: Curves.easeOutCubic,
      builder: (context, value, childWidget) {
        return Opacity(
          opacity: value,
          child: Transform.translate(
            offset: Offset(0, (1 - value) * offsetY),
            child: childWidget,
          ),
        );
      },
      child: child,
    );
  }
}

/// Interactive hover container adding subtle scale and elevation on web pointer hover.
class NikkooHoverLift extends StatefulWidget {
  const NikkooHoverLift({
    super.key,
    required this.child,
  });

  final Widget child;

  @override
  State<NikkooHoverLift> createState() => _NikkooHoverLiftState();
}

class _NikkooHoverLiftState extends State<NikkooHoverLift> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: AnimatedScale(
        scale: _hovered ? 1.012 : 1.0,
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOut,
        child: widget.child,
      ),
    );
  }
}
