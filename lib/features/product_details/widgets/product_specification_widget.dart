import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/page/lavkoo_parts.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/common/basewidget/custom_button_widget.dart';
import 'package:syriapharmacy/helper/route_healper.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';
import 'package:flutter_widget_from_html_core/flutter_widget_from_html_core.dart';
import 'package:url_launcher/url_launcher.dart';

class ProductSpecificationWidget extends StatelessWidget {
  final String productSpecification;

  const ProductSpecificationWidget(
      {super.key, required this.productSpecification});

  /// Longer than this, the page shows how it begins and leads to the rest.
  static const int _long = 400;

  @override
  Widget build(BuildContext context) {
    final palette = LavkooLook.of(context).palette;
    final isLong = productSpecification.length > _long;
    final words = HtmlWidget(
      productSpecification,
      onTapUrl: (String url) =>
          launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication),
      textStyle:
          textRegular.copyWith(fontSize: 15, height: 1.8, color: palette.text),
    );

    return LavkooPanel(
      title: getTranslated('product_specification', context),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        if (isLong)
          ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 260),
            child: ShaderMask(
              blendMode: BlendMode.dstIn,
              shaderCallback: (bounds) => const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Colors.black, Colors.black, Colors.transparent],
                stops: [0, .72, 1],
              ).createShader(bounds),
              child: SingleChildScrollView(
                  physics: const NeverScrollableScrollPhysics(), child: words),
            ),
          )
        else
          words,
        if (isLong) ...[
          const SizedBox(height: 6),
          CustomButton(
              isBorder: true,
              buttonText: getTranslated('see_more...', context),
              onTap: () => RouterHelper.getSpecificationRoute(
                  productSpecification.toString())),
        ],
      ]),
    );
  }
}
