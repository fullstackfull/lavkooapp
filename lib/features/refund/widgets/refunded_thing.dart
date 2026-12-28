import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/basewidget/custom_image_widget.dart';
import 'package:syriapharmacy/common/page/lavkoo_name.dart';
import 'package:syriapharmacy/features/order_details/domain/models/order_details_model.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_window.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// The thing that goes back: its picture, its name, how many of it and which kind.
class RefundedThing extends StatelessWidget {
  const RefundedThing(this.line,
      {super.key, this.width = 72, this.onPhotoTap, this.below});

  final OrderDetailsModel line;
  final double width;
  final VoidCallback? onPhotoTap;

  /// What stands under its facts.
  final Widget? below;

  @override
  Widget build(BuildContext context) {
    final palette = LavkooLook.of(context).palette;
    final quiet = textRegular.copyWith(
        fontSize: 14, height: 1.5, color: palette.mutedText);
    final variant = line.variant ?? '';
    final photo = LavkooNiche(
      width: width,
      height: width * 1.24,
      child: CustomImageWidget(
          image: '${line.productDetails?.thumbnailFullUrl?.path}',
          drawnWidth: width),
    );

    return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      if (onPhotoTap == null)
        photo
      else
        GestureDetector(onTap: onPhotoTap, child: photo),
      const SizedBox(width: 14),
      Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          LavkooName(line.nameToRead,
              style: textBold.copyWith(
                  fontSize: 16, height: 1.45, color: palette.text)),
          Text('${getTranslated('qty', context)}: ${line.qty}', style: quiet),
          if (variant.isNotEmpty)
            Text(
                '${getTranslated('variations', context)}: \u2068$variant\u2069',
                style: quiet),
          if (below case final below?) ...[const SizedBox(height: 8), below],
        ]),
      ),
    ]);
  }
}
