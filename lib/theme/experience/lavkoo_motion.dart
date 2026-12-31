import 'package:flutter/material.dart';
import 'package:syriapharmacy/theme/experience/experience.dart';
import 'package:syriapharmacy/theme/experience/experience_contract.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/phone_strength.dart';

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
    required ExperienceMotion theme,
    this.isReduced = false,
    this.isSpared = false,
  }) : _theme = theme;

  static const Duration _reducedFade = Duration(milliseconds: 120);

  /// The website measures with the same table (`ExperienceMotion::measured`).
  /// [isSpared] is a phone that cannot keep up: things still come and go, and nothing moves on its own.
  factory LavkooMotion.measured(ExperienceMotion theme,
      {bool reduced = false, bool isSpared = false}) {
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
        isReduced: true,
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
      continuous: rule.continuous && !isSpared,
      isSpared: isSpared,
      theme: theme,
    );
  }

  static LavkooMotion of(BuildContext context) =>
      LavkooMotion.measured(LavkooLook.of(context).experience.motion,
          reduced: isReducedByDevice(context),
          isSpared: PhoneStrength.instance.level == Strength.weak);

  /// What holds a drawing that plays for ever where nothing may move on its own: halfway through,
  /// where it is whole. Null lets it play.
  static Animation<double>? stillFrame(BuildContext context) =>
      of(context).continuous ? null : const AlwaysStoppedAnimation(.5);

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

  /// Whether the phone asked for less movement. Then nothing travels, whoever asks for it.
  final bool isReduced;

  /// Whether the phone is too weak for what plays by itself.
  final bool isSpared;
  final ExperienceMotion _theme;

  /// Whether a row may go on by itself once its merchant asked for that: the phone and the theme
  /// must both allow movement at all.
  bool get allowsAutoplay =>
      !isReduced && !isSpared && duration > Duration.zero;

  bool allows(MotionFeature feature) =>
      duration > Duration.zero && _theme.allows(feature);

  /// Whether [feature] may travel and scale, and not only fade.
  bool moves(MotionFeature feature) => allows(feature) && distance > 0;

  /// The time of [feature] as a [share] of an ordinary movement, or none.
  Duration time(MotionFeature feature, [double share = 1]) =>
      allows(feature) ? duration * share : Duration.zero;

  /// When the [index]th of a row of things starts. The wait stops growing after the sixth, so the
  /// end of a long list never lags behind the finger.
  Duration startOf(int index) => delay + stagger * index.clamp(0, 6);
}
