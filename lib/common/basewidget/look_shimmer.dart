import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';
import 'package:syriapharmacy/theme/experience/experience.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_motion.dart';

/// The placeholder shapes of a page that is loading. In a look they shimmer, breathe or simply
/// wait, as the theme says and as the phone allows, in the look's own colours; in a classic theme
/// they are the [Shimmer] they were.
class LookShimmer extends StatefulWidget {
  const LookShimmer({
    super.key,
    required this.baseColor,
    required this.highlightColor,
    required this.child,
    this.enabled = true,
  });

  final Color baseColor;
  final Color highlightColor;
  final bool enabled;
  final Widget child;

  @override
  State<LookShimmer> createState() => _LookShimmerState();
}

class _LookShimmerState extends State<LookShimmer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _breath = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 1100), value: 1);

  @override
  void dispose() {
    _breath.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.maybeOf(context);
    if (look == null) {
      return Shimmer.fromColors(
        baseColor: widget.baseColor,
        highlightColor: widget.highlightColor,
        enabled: widget.enabled,
        child: widget.child,
      );
    }

    final palette = look.palette;
    final base = Color.lerp(palette.surfaceAlt, palette.border, .35)!;
    final loading = widget.enabled && LavkooMotion.of(context).distance > 0
        ? look.components.loading
        : LookLoading.none;

    if (loading == LookLoading.pulse) {
      if (!_breath.isAnimating) _breath.repeat(min: .5, max: 1, reverse: true);
    } else if (_breath.isAnimating) {
      _breath.value = 1;
    }

    return switch (loading) {
      LookLoading.shimmer => Shimmer.fromColors(
          baseColor: base,
          highlightColor: Color.lerp(base, palette.surface, .8)!,
          period: const Duration(milliseconds: 1700),
          child: widget.child,
        ),
      _ => FadeTransition(
          opacity: _breath,
          child: ColorFiltered(
              colorFilter: ColorFilter.mode(base, BlendMode.srcIn),
              child: widget.child),
        ),
    };
  }
}
