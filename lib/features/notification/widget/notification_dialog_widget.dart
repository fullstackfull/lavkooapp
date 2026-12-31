import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/basewidget/custom_button_widget.dart';
import 'package:syriapharmacy/common/basewidget/custom_image_widget.dart';
import 'package:syriapharmacy/common/page/lavkoo_bones.dart';
import 'package:syriapharmacy/common/page/lavkoo_round_glass.dart';
import 'package:syriapharmacy/common/page/lavkoo_sheet.dart';
import 'package:syriapharmacy/features/notification/domain/models/notification_model.dart';
import 'package:syriapharmacy/features/notification/widget/notification_item_widget.dart';
import 'package:syriapharmacy/helper/date_converter.dart';
import 'package:syriapharmacy/helper/route_healper.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/experience.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_motion.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_outline.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_scene.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_window.dart';
import 'package:syriapharmacy/theme/experience/words_direction.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// What the shop wrote, opened like a letter: the picture that came with it, the postmark of the day it was sent, and all it says.
class NotificationDialogWidget extends StatelessWidget {
  const NotificationDialogWidget({super.key, required this.notificationModel});

  final NotificationItem notificationModel;

  static const double _shortest = 180;
  static const double _tallest = 340;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final picture = notificationModel.imageFullUrl?.path ?? '';
    final title = notificationModel.title ?? '';
    final words = notificationModel.description ?? '';
    final sent = NotificationItemWidget.sentAt(notificationModel);

    return LavkooSheet(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Stack(clipBehavior: Clip.none, children: [
            if (picture.isEmpty)
              const Center(
                  child:
                      LavkooStill(LavkooScene.bell, size: 168, hasHalo: true))
            else
              ClipRRect(
                borderRadius: look.cardCorners,
                child: LavkooGoingOver(
                  into: look.palette.surface,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                        minHeight: _shortest, maxHeight: _tallest),
                    child: CustomImageWidget(
                      image: picture,
                      width: double.infinity,
                      drawnWidth: MediaQuery.sizeOf(context).width,
                      meanwhile: const SizedBox(
                          height: _tallest * .8,
                          child: LavkooBone(
                              outline: RoundOutline(BorderRadius.zero))),
                    ),
                  ),
                ),
              ),
            PositionedDirectional(
              top: picture.isEmpty ? -6 : 8,
              end: picture.isEmpty ? 0 : 8,
              child: LavkooRoundGlass(
                  icon: Icons.close_rounded,
                  label: MaterialLocalizations.of(context).closeButtonTooltip,
                  onTap: () => Navigator.of(context).pop()),
            ),
            if (sent != null)
              PositionedDirectional(
                  end: 10, bottom: -14, child: _Postmark(sent)),
          ]),
          const SizedBox(height: 22),
          Semantics(
            header: true,
            child: Text(title,
                textDirection: directionOf(title),
                textAlign: beginningOf(context),
                style: tajawalBlack.copyWith(
                    fontSize: 23, height: 1.35, color: look.palette.text)),
          ),
          const SizedBox(height: 8),
          Text(words,
              textDirection: directionOf(words),
              textAlign: beginningOf(context),
              style: textRegular.copyWith(
                  fontSize: 16, height: 1.75, color: look.palette.text)),
          if (notificationModel.link case final link?) ...[
            const SizedBox(height: 20),
            CustomButton(
                buttonText: getTranslated('view_details', context),
                onTap: () {
                  Navigator.of(context).pop();
                  RouterHelper.getDeepLinkRoute(
                      action: RouteAction.push, link: link);
                }),
          ],
        ]),
      ),
    );
  }
}

/// The day and the hour it was sent, in the round stamp of the post. It comes down on the letter as this is opened.
class _Postmark extends StatelessWidget {
  const _Postmark(this.sent);

  final DateTime sent;

  static const double _size = 88;
  static const double _slant = .16;
  static const double _above = .5;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final motion = LavkooMotion.of(context);
    final ink = look.garden.sandText;
    final towards = Directionality.of(context) == TextDirection.rtl ? -1 : 1;

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: motion.moves(MotionFeature.reveal) ? 0 : 1, end: 1),
      duration: motion.time(MotionFeature.reveal, 2),
      curve: const Interval(.5, 1, curve: Curves.easeInCubic),
      builder: (context, down, child) => Opacity(
        opacity: down,
        child: Transform.scale(scale: 1 + _above * (1 - down), child: child),
      ),
      child: Transform.rotate(
        angle: _slant * towards,
        child: Container(
          width: _size,
          height: _size,
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: look.palette.surface.withValues(alpha: .9),
            border: Border.all(color: ink, width: 1.8),
          ),
          child: DecoratedBox(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: ink.withValues(alpha: .55)),
            ),
            child: Padding(
              padding: const EdgeInsets.all(11),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Text(DateConverter.dayAndMonthOf(sent),
                      style: tajawalHeavy.copyWith(
                          fontSize: 15, height: 1.3, color: ink)),
                  Text(DateConverter.timeOf(sent),
                      style: textMedium.copyWith(
                          fontSize: 13, height: 1.3, color: ink)),
                ]),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
