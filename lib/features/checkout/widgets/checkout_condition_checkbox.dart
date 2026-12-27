import 'package:flutter/material.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_motion.dart';
import 'package:syriapharmacy/features/checkout/controllers/checkout_controller.dart';
import 'package:syriapharmacy/features/checkout/domain/models/legal_documents_shown.dart';
import 'package:syriapharmacy/features/splash/controllers/splash_controller.dart';
import 'package:syriapharmacy/features/splash/domain/models/business_pages_model.dart';
import 'package:syriapharmacy/helper/route_healper.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';
import 'package:provider/provider.dart';

class CheckoutConditionCheckBox extends StatelessWidget {
  const CheckoutConditionCheckBox({super.key});

  @override
  Widget build(BuildContext context) {
    final palette = LavkooLook.of(context).palette;
    final pages = Provider.of<SplashController>(context, listen: false)
        .defaultBusinessPages;
    final words = textRegular.copyWith(
        fontSize: 13, height: 1.6, color: palette.mutedText);
    // The one list the request also carries (`LegalDocumentsShown`), so the claim an order makes can never name a
    // document this screen did not show, and a document added here is claimed without anybody remembering to.
    final documents = [
      ('terms_condition', 'terms-and-conditions'),
      ('privacy_policy', 'privacy-policy'),
      if (LegalDocumentsShown.of(pages).contains('refund-policy'))
        ('refund_policy', 'refund-policy'),
    ];

    return Consumer<CheckoutController>(builder: (context, checkout, _) {
      final isOn = checkout.isAcceptTerms;

      return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Semantics(
          checked: isOn,
          label: getTranslated('i_have_read_and_agree_to_the_website', context),
          child: InkWell(
            onTap: () => checkout.toggleTermsCheck(),
            borderRadius: BorderRadius.circular(12),
            child: SizedBox.square(
              dimension: 44,
              child: Center(
                child: AnimatedContainer(
                  duration: LavkooMotion.of(context).duration * .5,
                  width: 24,
                  height: 24,
                  decoration: BoxDecoration(
                      color: isOn ? palette.primary : palette.surface,
                      border: Border.all(
                          color: isOn ? palette.primary : palette.mutedText,
                          width: 1.6),
                      borderRadius: BorderRadius.circular(7)),
                  child: isOn
                      ? Icon(Icons.check_rounded,
                          size: 17, color: palette.onPrimary)
                      : null,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 4),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Text.rich(TextSpan(style: words, children: [
              TextSpan(
                  text: getTranslated(
                      'i_have_read_and_agree_to_the_website', context)),
              for (final (at, (name, slug)) in documents.indexed) ...[
                if (at > 0)
                  TextSpan(
                      text: Directionality.of(context) == TextDirection.rtl
                          ? '، '
                          : ', '),
                WidgetSpan(
                  alignment: PlaceholderAlignment.baseline,
                  baseline: TextBaseline.alphabetic,
                  child: InkWell(
                    onTap: switch (getPageBySlug(slug, pages)) {
                      final page? => () =>
                          RouterHelper.getHtmlViewRoute(page: page),
                      null => null,
                    },
                    child: Text(getTranslated(name, context)!,
                        textScaler: TextScaler.noScaling,
                        style: words.copyWith(
                            fontFamily: textBold.fontFamily,
                            fontWeight: textBold.fontWeight,
                            color: palette.primary,
                            decoration: getPageBySlug(slug, pages) == null
                                ? null
                                : TextDecoration.underline,
                            decorationColor: palette.primary)),
                  ),
                ),
              ],
            ])),
          ),
        ),
      ]);
    });
  }

  BusinessPageModel? getPageBySlug(
      String slug, List<BusinessPageModel>? pagesList) {
    BusinessPageModel? pageModel;
    if (pagesList != null && pagesList.isNotEmpty) {
      for (var page in pagesList) {
        if (page.slug == slug) {
          pageModel = page;
        }
      }
    }

    return pageModel;
  }
}
