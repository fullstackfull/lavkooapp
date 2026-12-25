import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:syriapharmacy/theme/experience/experience.dart';
import 'package:syriapharmacy/theme/experience/experience_contract.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';

/// How much may move here, and how fast.
///
/// Three voices, the first that speaks decides: the phone's own reduced motion, the shopper's
/// choice in the app's settings (already laid over the look by `Experience.movingAs`), and the
/// theme. A widget asks for one feature and gets either a movement or stillness; it never reads a
/// level by name.
@immutable
class LavkooMotion {
  const LavkooMotion._({
    required this.duration,
    required this.stagger,
    required this.delay,
    required this.distance,
    required this.curve,
    required this.sharedImages,
    required this.continuous,
    required ExperienceMotion? theme,
  }) : _theme = theme;

  /// Nothing moves: a classic theme leaves its widgets to their own animations.
  static const LavkooMotion still = LavkooMotion._(
    duration: Duration.zero,
    stagger: Duration.zero,
    delay: Duration.zero,
    distance: 0,
    curve: Curves.linear,
    sharedImages: false,
    continuous: false,
    theme: null,
  );

  static const Duration _reducedFade = Duration(milliseconds: 120);

  /// The website measures with the same table (`ExperienceMotion::measured`).
  factory LavkooMotion.measured(ExperienceMotion theme,
      {bool reduced = false}) {
    if (reduced) {
      return LavkooMotion._(
        duration: theme.fadesWhenReduced && theme.level != 'off'
            ? _reducedFade
            : Duration.zero,
        stagger: Duration.zero,
        delay: Duration.zero,
        distance: 0,
        curve: Curves.linear,
        sharedImages: false,
        continuous: false,
        theme: theme,
      );
    }

    final rule = ExperienceContract.motionLevels[theme.level]!;
    final time = (theme.duration * rule.time / 100 / theme.speed).round();

    return LavkooMotion._(
      duration: Duration(milliseconds: time),
      stagger: Duration(milliseconds: rule.stagger ? theme.stagger.round() : 0),
      delay: Duration(milliseconds: time == 0 ? 0 : theme.delay.round()),
      distance: (theme.distance * rule.distance / 100).roundToDouble(),
      curve: ExperienceContract.easings[theme.easing]!,
      sharedImages: rule.sharedImages,
      continuous: rule.continuous,
      theme: theme,
    );
  }

  static LavkooMotion of(BuildContext context) {
    final look = LavkooLook.maybeOf(context);
    return look == null
        ? still
        : LavkooMotion.measured(look.experience.motion,
            reduced: isReducedByDevice(context));
  }

  static bool isReducedByDevice(BuildContext context) {
    final media = MediaQuery.maybeOf(context);
    return media != null &&
        (media.disableAnimations ||
            media.accessibleNavigation ||
            // iOS answers "Reduce Motion" here and leaves the flag above alone.
            (View.maybeOf(context)
                    ?.platformDispatcher
                    .accessibilityFeatures
                    .reduceMotion ??
                false));
  }

  final Duration duration;
  final Duration stagger;
  final Duration delay;

  /// How far a thing may travel, in pixels. 0 leaves fading only.
  final double distance;
  final Curve curve;
  final bool sharedImages;

  /// Whether anything may keep moving on its own. It still stops with the page it is on: its ticker
  /// is muted on a covered route and while the app is in the background.
  final bool continuous;
  final ExperienceMotion? _theme;

  bool allows(MotionFeature feature) =>
      duration > Duration.zero && (_theme?.allows(feature) ?? false);

  /// Whether [feature] may travel and scale, and not only fade.
  bool moves(MotionFeature feature) => allows(feature) && distance > 0;

  /// The time of [feature] as a [share] of an ordinary movement, or none.
  Duration time(MotionFeature feature, [double share = 1]) =>
      allows(feature) ? duration * share : Duration.zero;

  /// When the [index]th of a row of things starts. The wait stops growing after the sixth, so the
  /// end of a long list never lags behind the finger.
  Duration startOf(int index) => delay + stagger * index.clamp(0, 6);
}

/// Something that comes into place once, as it is first built.
class LavkooReveal extends StatelessWidget {
  const LavkooReveal({
    super.key,
    required this.child,
    this.index = 0,
    this.feature = MotionFeature.reveal,
    this.axis = Axis.vertical,
  });

  final Widget child;
  final int index;
  final MotionFeature feature;
  final Axis axis;

  @override
  Widget build(BuildContext context) {
    final motion = LavkooMotion.of(context);
    if (!motion.allows(feature)) return child;

    final way = motion.distance *
        (axis == Axis.horizontal &&
                Directionality.of(context) == TextDirection.rtl
            ? -1
            : 1);

    return child
        .animate(delay: motion.startOf(index))
        .fadeIn(duration: motion.duration, curve: Curves.easeOut)
        .move(
          begin: axis == Axis.vertical ? Offset(0, way) : Offset(way, 0),
          end: Offset.zero,
          duration: motion.duration,
          curve: motion.curve,
        );
  }
}
