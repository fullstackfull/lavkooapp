import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/basewidget/custom_image_widget.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_motion.dart';
import 'package:syriapharmacy/utill/app_constants.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// Five stars to press, and under them the word for how many were taken.
class LavkooStars extends StatelessWidget {
  const LavkooStars({super.key, required this.taken, required this.onTake});

  final int taken;
  final ValueChanged<int> onTake;

  @override
  Widget build(BuildContext context) {
    final palette = LavkooLook.of(context).palette;
    final motion = LavkooMotion.of(context);

    return Column(children: [
      Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        for (var star = 1; star <= 5; star++)
          Flexible(
            child: Semantics(
              button: true,
              selected: star <= taken,
              label: '$star',
              child: InkResponse(
                onTap: () => onTake(star),
                radius: 28,
                child: Padding(
                  padding: const EdgeInsets.all(5),
                  child: AnimatedScale(
                    scale: star <= taken ? 1 : .88,
                    duration: motion.duration,
                    curve: motion.curve,
                    child: Icon(
                        star <= taken
                            ? Icons.star_rounded
                            : Icons.star_outline_rounded,
                        size: 42,
                        color:
                            star <= taken ? palette.accent : palette.mutedText),
                  ),
                ),
              ),
            ),
          ),
      ]),
      const SizedBox(height: 4),
      SizedBox(
        height: MediaQuery.textScalerOf(context).scale(24),
        child: taken < 1
            ? null
            : Text(
                getTranslated(
                    AppConstants.reviewList[taken.clamp(1, 5) - 1], context)!,
                style: textBold.copyWith(fontSize: 14, color: palette.text)),
      ),
    ]);
  }
}

/// The pictures of a review or of a request beside each other, and a place that takes one more.
class LavkooPictures extends StatelessWidget {
  const LavkooPictures({super.key, this.children = const [], this.onAdd});

  final List<Widget> children;
  final VoidCallback? onAdd;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final palette = look.palette;

    return Wrap(spacing: 10, runSpacing: 10, children: [
      ...children,
      if (onAdd case final onAdd?)
        Semantics(
          button: true,
          label: getTranslated('upload_image', context),
          child: Material(
            color: palette.surfaceAlt,
            shape: RoundedRectangleBorder(
                borderRadius: look.innerCorners,
                side: BorderSide(color: palette.border, width: 1.5)),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onAdd,
              child: SizedBox.square(
                dimension: 76,
                child: Icon(Icons.add_photo_alternate_outlined,
                    size: 28, color: palette.text),
              ),
            ),
          ),
        ),
    ]);
  }
}

/// What a review or a request is about: its picture, its name and what is to be known of it.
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
    final palette = look.palette;

    return InkWell(
      onTap: onTap,
      borderRadius: look.innerCorners,
      child: Row(children: [
        ClipRRect(
          borderRadius: isRound ? BorderRadius.circular(40) : look.innerCorners,
          child: CustomImageWidget(
              image: picture, width: 64, height: 64, fit: BoxFit.cover),
        ),
        const SizedBox(width: 14),
        Expanded(
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(name,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: textBold.copyWith(
                    fontSize: 15, height: 1.45, color: palette.text)),
            ...facts,
          ]),
        ),
        if (trailing case final trailing?) ...[
          const SizedBox(width: 10),
          ConstrainedBox(
            constraints: BoxConstraints(
                maxWidth: MediaQuery.sizeOf(context).width * .35),
            child: trailing,
          ),
        ],
      ]),
    );
  }
}
