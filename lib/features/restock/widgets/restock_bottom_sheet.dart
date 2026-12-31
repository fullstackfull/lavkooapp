import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/basewidget/custom_button_widget.dart';
import 'package:syriapharmacy/common/basewidget/custom_image_widget.dart';
import 'package:syriapharmacy/common/page/lavkoo_sheet.dart';
import 'package:syriapharmacy/features/restock/widgets/glass_bell.dart';
import 'package:syriapharmacy/helper/route_healper.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/push_notification/models/notification_body.dart';
import 'package:syriapharmacy/theme/experience/experience.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_follow.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_motion.dart';
import 'package:syriapharmacy/theme/experience/words_direction.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// Comes while the app is open, with news of a product the customer waits for. If the shop has it again the glass bell over it is lifted,
/// once, before their eyes.
class RestockSheetWidget extends StatefulWidget {
  const RestockSheetWidget({super.key, this.notificationBody});

  final NotificationBody? notificationBody;

  @override
  State<RestockSheetWidget> createState() => _RestockSheetWidgetState();
}

class _RestockSheetWidgetState extends State<RestockSheetWidget> {
  bool _isLifted = false;

  static const Size _bell = Size(168, 224);

  /// Long enough for the sheet to have come up and the closed bell to be seen.
  static const Duration _before = Duration(milliseconds: 520);

  bool get _isBack => widget.notificationBody?.status == 'product_restocked';

  /// The one good thing that happened to the product, in the words of the shop.
  String get _whatHappened => switch (widget.notificationBody?.status) {
        'product_restocked' => 'this_product_has_been_restock',
        'price_dropped' => 'this_product_costs_less_now',
        _ => 'this_product_has_been_updated',
      };

  @override
  void initState() {
    super.initState();
    if (_isBack) {
      Future<void>.delayed(_before, () {
        if (mounted) setState(() => _isLifted = true);
      });
    }
  }

  void _open() {
    final news = widget.notificationBody;
    Navigator.of(context).pop();
    RouterHelper.getProductDetailsRoute(
      action: RouteAction.push,
      productId: int.tryParse(news?.productId ?? ''),
      slug: news?.slug,
      image: news?.image,
      isNotification: true,
    );
  }

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final motion = LavkooMotion.of(context);
    final moves = motion.moves(MotionFeature.reveal);
    final name = widget.notificationBody?.title ?? '';

    return LavkooSheet(
      action: CustomButton(
          buttonText: getTranslated('view_product', context), onTap: _open),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 8, 24, 0),
        child: Column(children: [
          SizedBox.fromSize(
            size: _bell,
            child: LavkooFollow(
              to: !_isBack || _isLifted || !moves ? 1 : 0,
              time: moves
                  ? motion.time(MotionFeature.reveal, 2.2)
                  : Duration.zero,
              builder: (_, lifted, __) => GlassBell(
                lifted: lifted,
                photo: CustomImageWidget(
                    image: widget.notificationBody?.image ?? ''),
              ),
            ),
          ),
          const SizedBox(height: 28),
          Text(getTranslated(_whatHappened, context)!,
              textAlign: TextAlign.center,
              style: textBold.copyWith(
                  fontSize: 15,
                  color: _isBack ? look.garden.good : look.palette.mutedText)),
          const SizedBox(height: 6),
          Text(name,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              textDirection: directionOf(name),
              style: tajawalBlack.copyWith(
                  fontSize: 21, height: 1.4, color: look.palette.text)),
        ]),
      ),
    );
  }
}
