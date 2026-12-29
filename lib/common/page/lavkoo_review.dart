import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/basewidget/custom_image_widget.dart';
import 'package:syriapharmacy/common/page/lavkoo_arch.dart';
import 'package:syriapharmacy/common/page/lavkoo_name.dart';
import 'package:syriapharmacy/localization/counted_words.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_motion.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_outline.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_pane.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_press.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_touch.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_window.dart';
import 'package:syriapharmacy/utill/app_constants.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// Five lamps in the shape of stars, lit as far as one was pressed, one after the other, and under
/// them the word for how many were taken.
class LavkooStars extends StatelessWidget {
  const LavkooStars({super.key, required this.taken, required this.onTake});

  final int taken;
  final ValueChanged<int> onTake;

  static const Duration _light = Duration(milliseconds: 160);
  static const Duration _between = Duration(milliseconds: 34);

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final palette = look.palette;
    final isMoving = LavkooMotion.of(context).distance > 0;

    return Column(children: [
      Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        for (var star = 1; star <= 5; star++)
          Flexible(
            child: Semantics(
              button: true,
              selected: star <= taken,
              label: '$star',
              child: InkResponse(
                onTap: () {
                  LavkooTouch.selection();
                  onTake(star);
                },
                radius: 28,
                child: Padding(
                  padding: const EdgeInsets.all(5),
                  child: TweenAnimationBuilder<double>(
                    tween: Tween(end: star <= taken ? 1 : 0),
                    // Each is lit a little after the one before it, and all go out together.
                    duration: !isMoving
                        ? Duration.zero
                        : star <= taken
                            ? _light + _between * star
                            : _light,
                    curve: Curves.easeOut,
                    builder: (context, light, _) => _star(look, light),
                  ),
                ),
              ),
            ),
          ),
      ]),
      const SizedBox(height: 4),
      SizedBox(
        height: MediaQuery.textScalerOf(context).scale(26),
        child: taken < 1
            ? null
            : Text(
                getTranslated(
                    AppConstants.reviewList[taken.clamp(1, 5) - 1], context)!,
                style: textBold.copyWith(fontSize: 15, color: palette.text)),
      ),
    ]);
  }

  static const double _size = 42;

  Widget _star(LavkooLook look, double light) => Transform.scale(
        scale: .88 + .12 * light,
        child: Stack(children: [
          Icon(Icons.star_outline_rounded,
              size: _size, color: look.palette.mutedText),
          Opacity(
            opacity: light,
            child: Icon(Icons.star_rounded,
                size: _size,
                color: look.garden.sandText,
                shadows: [
                  Shadow(
                      color: look.garden.sandBright
                          .withValues(alpha: look.isDark ? .55 : .35),
                      blurRadius: 14)
                ]),
          ),
        ]),
      );
}

/// What others gave something, in one line: a star, the average, and quietly after it how many they were.
class LavkooRated extends StatelessWidget {
  const LavkooRated(
      {super.key, required this.average, required this.reviews, this.ink});

  /// 0 where it is not known.
  final double average;
  final int reviews;

  /// Of all of it, where it stands on a ground of its own colour.
  final Color? ink;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final average = this.average > 0 ? this.average.toStringAsFixed(1) : null;
    final given =
        reviews > 0 ? countedWords(context, reviews, 'ratings') : null;
    final words =
        average == null ? [given] : [average, if (given != null) '($reviews)'];

    return Semantics(
      label: [average, given].nonNulls.join(', '),
      child: ExcludeSemantics(
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(Icons.star_rounded, size: 17, color: ink ?? look.garden.sand),
          for (final (at, word) in words.nonNulls.indexed)
            Padding(
              padding: const EdgeInsetsDirectional.only(start: 5),
              child: Text(word,
                  style: textMedium.copyWith(
                      fontSize: 13,
                      height: 1.4,
                      color: ink ??
                          (at == 0
                              ? look.palette.text
                              : look.palette.mutedText))),
            ),
        ]),
      ),
    );
  }
}

/// The pictures of a review or of a request beside each other in their niches, and an empty niche
/// that takes one more.
class LavkooPictures extends StatelessWidget {
  const LavkooPictures({super.key, this.children = const [], this.onAdd});

  final List<Widget> children;
  final VoidCallback? onAdd;

  /// Of each picture, and of the place that takes one.
  static const Size window = Size(76, 92);

  @override
  Widget build(BuildContext context) => Wrap(
        spacing: 10,
        runSpacing: 10,
        children: [
          ...children,
          if (onAdd case final onAdd?) _place(context, onAdd),
        ],
      );

  Widget _place(BuildContext context, VoidCallback onAdd) {
    final look = LavkooLook.of(context);
    const outline = NicheOutline();

    return LavkooPress(
      onTap: onAdd,
      outline: outline,
      label: getTranslated('upload_image', context),
      child: DecoratedBox(
        decoration:
            PaneDecoration.of(look, kind: PaneKind.inset, outline: outline),
        child: SizedBox.fromSize(
          size: window,
          child: Icon(Icons.add_photo_alternate_outlined,
              size: 28, color: look.garden.sandText),
        ),
      ),
    );
  }
}

/// What a review or a request is about: its picture in a niche, or a person's in a round window, its
/// name and what is to be known of it.
class LavkooAbout extends StatelessWidget {
  const LavkooAbout({
    super.key,
    required this.picture,
    required this.name,
    this.facts = const [],
    this.trailing,
    this.isRound = false,
    this.onTap,
  });

  final String picture;
  final String name;
  final List<Widget> facts;
  final Widget? trailing;
  final bool isRound;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final about = Row(children: [
      isRound
          ? LavkooMedal(
              size: 68,
              child: LavkooPictureOrLetter(name: name, picture: picture))
          : LavkooNiche(
              width: 68,
              height: 84,
              child: CustomImageWidget(image: picture, fit: BoxFit.cover)),
      const SizedBox(width: 14),
      Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          LavkooName(name,
              style: textBold.copyWith(
                  fontSize: 15, height: 1.45, color: look.palette.text)),
          ...facts,
        ]),
      ),
      if (trailing case final trailing?) ...[
        const SizedBox(width: 10),
        ConstrainedBox(
          constraints:
              BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * .35),
          child: trailing,
        ),
      ],
    ]);

    return switch (onTap) {
      final onTap? => LavkooPress(
          onTap: onTap, outline: RoundOutline(look.innerCorners), child: about),
      null => about,
    };
  }
}
