import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/basewidget/custom_button_widget.dart';
import 'package:syriapharmacy/common/basewidget/custom_image_widget.dart';
import 'package:syriapharmacy/common/page/lavkoo_shelf.dart';
import 'package:syriapharmacy/features/restock/domain/models/restock_product_model.dart';
import 'package:syriapharmacy/features/restock/widgets/glass_bell.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_follow.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_motion.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_stage.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// The products a question about waiting is about, each under its glass on one board. Their lamp goes out once they are waited for no longer.
class BellsOnAStage extends StatelessWidget {
  const BellsOnAStage(this.awaited,
      {super.key, required this.count, this.isLit = true});

  final List<AwaitedProduct> awaited;

  /// Of all that are waited for, also of those that have no room here.
  final int count;
  final bool isLit;

  static const int _most = 3;
  static const Size _alone = Size(124, 166);
  static const Size _amongOthers = Size(80, 110);

  @override
  Widget build(BuildContext context) {
    final shown = awaited.take(_most).toList();
    final size = shown.length > 1 ? _amongOthers : _alone;
    final more = math.max(0, count - shown.length);

    return LavkooFollow(
      to: isLit ? 1 : 0,
      time: LavkooMotion.of(context).duration,
      builder: (context, light, _) => LavkooStage(
        margin: const EdgeInsets.symmetric(horizontal: 16),
        padding: const EdgeInsets.only(top: 22, bottom: 12),
        light: StageLight(
            floor: .86,
            spread: shown.length > 1 ? .95 : .6,
            strength: light.clamp(0, 1)),
        child: Stack(alignment: Alignment.bottomCenter, children: [
          const LavkooBoard(),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 0, 14, LavkooBoard.top),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(children: [
                for (final (at, one) in shown.indexed)
                  Padding(
                    padding: EdgeInsetsDirectional.only(start: at > 0 ? 18 : 0),
                    child: SizedBox.fromSize(
                      size: size,
                      child: GlassBell(
                        lifted: one.isBack ? 1 : 0,
                        photo: CustomImageWidget(
                            image: one.product?.thumbnailFullUrl?.path ?? '',
                            drawnWidth: size.width),
                      ),
                    ),
                  ),
                if (more > 0)
                  Padding(
                    padding: const EdgeInsetsDirectional.only(start: 16),
                    child: Text('+$more',
                        textDirection: TextDirection.ltr,
                        style: tajawalBlack.copyWith(
                            fontSize: 24,
                            color: LavkooLook.of(context)
                                .night
                                .garden
                                .sandBright)),
                  ),
              ]),
            ),
          ),
        ]),
      ),
    );
  }
}

/// Goes on waiting on one side, and ends it on the other.
class WaitOrNot extends StatelessWidget {
  const WaitOrNot({
    super.key,
    required this.end,
    required this.onEnd,
    this.keep = 'go_on_waiting',
    this.onKeep,
    this.isWorking = false,
  });

  final String end;

  /// The key of the words that leave everything as it is.
  final String keep;
  final VoidCallback onEnd;

  /// Closes the sheet the two stand in, unless they stand somewhere else.
  final VoidCallback? onKeep;
  final bool isWorking;

  @override
  Widget build(BuildContext context) => Row(children: [
        Expanded(
          child: CustomButton(
              isBorder: true,
              buttonText: end,
              isLoading: isWorking,
              onTap: onEnd),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: CustomButton(
              buttonText: getTranslated(keep, context),
              onTap: onKeep ?? () => Navigator.of(context).pop()),
        ),
      ]);
}
