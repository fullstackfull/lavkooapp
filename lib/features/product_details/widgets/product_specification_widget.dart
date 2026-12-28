import 'package:flutter/material.dart';
import 'package:flutter_widget_from_html_core/flutter_widget_from_html_core.dart';
import 'package:syriapharmacy/common/page/lavkoo_parts.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/theme_view_all.dart'
    show forwardChevron;
import 'package:syriapharmacy/helper/route_healper.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/words_direction.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';
import 'package:url_launcher/url_launcher.dart';

/// What the shop writes about a product, on the page's own ground. Long words go out softly and
/// lead on to all of them.
class ProductSpecificationWidget extends StatelessWidget {
  const ProductSpecificationWidget(
      {super.key, required this.productSpecification});

  final String productSpecification;

  /// Longer than this, the page shows how it begins and leads to the rest.
  static const int _long = 400;
  static const double _shown = 236;

  @override
  Widget build(BuildContext context) {
    final palette = LavkooLook.of(context).palette;
    final isLong = productSpecification.length > _long;
    final words = SpecificationWords(productSpecification);

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      LavkooHeading(getTranslated('product_specification', context) ?? '',
          padding: const EdgeInsets.fromLTRB(20, 32, 20, 8)),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: isLong ? _GoingOut(child: words) : words,
      ),
      if (isLong)
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: TextButton.icon(
              onPressed: () =>
                  RouterHelper.getSpecificationRoute(productSpecification),
              style: TextButton.styleFrom(
                  minimumSize: const Size(48, 48),
                  foregroundColor: palette.primary),
              iconAlignment: IconAlignment.end,
              icon: Icon(forwardChevron(context), size: 20),
              label: Text(getTranslated('read_more', context) ?? '',
                  style: textBold.copyWith(fontSize: 15)),
            ),
          ),
        ),
    ]);
  }
}

/// The shop's words as it set them, in the type of the app. They lie on the page as their own language is read, bullets and all.
class SpecificationWords extends StatelessWidget {
  const SpecificationWords(this.words, {super.key});

  final String words;

  @override
  Widget build(BuildContext context) => Directionality(
        textDirection: directionOf(words, isHtml: true),
        child: HtmlWidget(
          words,
          onTapUrl: (url) =>
              launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication),
          textStyle: textRegular.copyWith(
              fontSize: 15.5,
              height: 1.8,
              color: LavkooLook.of(context).palette.text),
        ),
      );
}

class _GoingOut extends StatelessWidget {
  const _GoingOut({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => SizedBox(
        height: ProductSpecificationWidget._shown,
        child: ShaderMask(
          blendMode: BlendMode.dstIn,
          shaderCallback: (bounds) => const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Colors.black, Colors.black, Colors.transparent],
            stops: [0, .6, 1],
          ).createShader(bounds),
          child: SingleChildScrollView(
              physics: const NeverScrollableScrollPhysics(), child: child),
        ),
      );
}
