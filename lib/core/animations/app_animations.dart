import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_reveal.dart';

class AppAnimations {
  // Durations
  static const Duration screenEntranceDuration = Duration(milliseconds: 350);
  static const Duration listEntranceDuration = Duration(milliseconds: 400);
  static const Duration cardEntranceDuration = Duration(milliseconds: 300);
  static const Duration sheetEntranceDuration = Duration(milliseconds: 300);
  static const Duration dialogEntranceDuration = Duration(milliseconds: 250);
  static const Duration refreshDuration = Duration(milliseconds: 250);
  static const Duration skeletonDuration = Duration(milliseconds: 1200);

  // Curves
  static const Curve easeOutCubic = Curves.easeOutCubic;

  // Stagger delays
  static Duration getDelayForIndex(int index, {int stepMs = 40}) {
    return Duration(milliseconds: index * stepMs);
  }
}

/// How the parts of a page come in. Under a signature look they all come in the one way its theme
/// asks for, or stay still where the theme, the shopper or the phone asks for that.
extension AppAnimateExtension on Widget {
  Widget _asTheLookMoves(Widget classic, {int index = 0, Axis axis = Axis.vertical}) =>
      _CameIn(
          classic: classic,
          worn: LavkooReveal(index: index, axis: axis, child: this));

  /// [animate] for a part of a page that has an entrance of its own. Under a look it is simply there:
  /// its page has already come in, and no part of it may move more than the phone allows.
  Animate animateEntrance() => animate(
        autoPlay: WornLook.look == null,
        value: WornLook.look == null ? null : 1,
      );

  // Screen Entrance Animation (Fade In + Slight Slide Up)
  Widget animateScreenEntrance() {
    return _CameIn(
      classic: animate()
          .fadeIn(duration: AppAnimations.screenEntranceDuration)
          .slideY(
            begin: 0.05,
            end: 0,
            duration: AppAnimations.screenEntranceDuration,
            curve: AppAnimations.easeOutCubic,
          ),
      // Under a look the page has already come in with its route.
      worn: this,
    );
  }

  // Section Stagger Animation
  Widget animateSectionEntrance({int index = 0}) {
    return _asTheLookMoves(animate(delay: Duration(milliseconds: index * 100))
        .fadeIn(duration: AppAnimations.screenEntranceDuration)
        .slideY(
          begin: 0.08,
          end: 0,
          duration: AppAnimations.screenEntranceDuration,
          curve: AppAnimations.easeOutCubic,
        ));
  }

  // Card Animation System (Fade In + Scale)
  Widget animateCardEntrance() {
    return _asTheLookMoves(animate()
        .fadeIn(duration: AppAnimations.cardEntranceDuration)
        .scale(
          begin: const Offset(0.97, 0.97),
          end: const Offset(1, 1),
          duration: AppAnimations.cardEntranceDuration,
          curve: AppAnimations.easeOutCubic,
        ));
  }

  // Staggered list element animation (Vertical Lists)
  Widget animateListEntrance(int index) {
    final delay = Duration(milliseconds: index * 40);
    return _asTheLookMoves(animate(delay: delay)
        .fadeIn(duration: AppAnimations.listEntranceDuration)
        .slideY(
          begin: 0.08,
          end: 0,
          duration: AppAnimations.listEntranceDuration,
          curve: AppAnimations.easeOutCubic,
        ), index: index);
  }

  // Horizontal List Item Animation
  Widget animateHorizontalListEntrance(int index) {
    final delay = Duration(milliseconds: index * 25);
    return _asTheLookMoves(animate(delay: delay)
        .fadeIn(duration: AppAnimations.screenEntranceDuration)
        .slideX(
          begin: 0.15,
          end: 0,
          duration: AppAnimations.screenEntranceDuration,
          curve: AppAnimations.easeOutCubic,
        ), index: index, axis: Axis.horizontal);
  }
  
  // Empty State Animation
  Widget animateEmptyState() {
    return _asTheLookMoves(animate()
        .fadeIn(duration: AppAnimations.screenEntranceDuration)
        .slideY(
          begin: 0.08,
          end: 0,
          duration: AppAnimations.screenEntranceDuration,
          curve: AppAnimations.easeOutCubic,
        ));
  }
}

/// What came in stays in the wrapper it came in with. A look that arrives, or leaves, while a page is
/// open would otherwise put another widget around it, and what was typed or paid in it would be lost.
class _CameIn extends StatefulWidget {
  const _CameIn({required this.classic, required this.worn});

  final Widget classic;
  final Widget worn;

  @override
  State<_CameIn> createState() => _CameInState();
}

class _CameInState extends State<_CameIn> {
  final bool _isWorn = WornLook.look != null;

  @override
  Widget build(BuildContext context) => _isWorn ? widget.worn : widget.classic;
}

class PremiumPageTransitionsBuilder extends PageTransitionsBuilder {
  const PremiumPageTransitionsBuilder();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    return FadeTransition(
      opacity: animation,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0.0, 0.05),
          end: Offset.zero,
        ).animate(CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutCubic,
        )),
        child: child,
      ),
    );
  }
}

