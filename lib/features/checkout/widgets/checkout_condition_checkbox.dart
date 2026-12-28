import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/common/page/lavkoo_tick.dart';
import 'package:syriapharmacy/features/checkout/controllers/checkout_controller.dart';
import 'package:syriapharmacy/features/checkout/domain/models/legal_documents_shown.dart';
import 'package:syriapharmacy/features/product_details/widgets/order_refusal.dart';
import 'package:syriapharmacy/features/splash/controllers/splash_controller.dart';
import 'package:syriapharmacy/features/splash/domain/models/business_pages_model.dart';
import 'package:syriapharmacy/helper/route_healper.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_shake.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// What the customer agrees to with an order. The order cannot be sent before, and whoever tries is told so here.
class CheckoutConditionCheckBox extends StatelessWidget {
  const CheckoutConditionCheckBox({super.key, this.timesTried = 0});

  /// How often the customer touched the button of the order without having agreed.
  final int timesTried;

  @override
  Widget build(BuildContext context) {
    final checkout = context.watch<CheckoutController>();
    final pages = context.read<SplashController>().defaultBusinessPages;
    final agreed =
        getTranslated('i_have_read_and_agree_to_the_website', context)!;
    // The one list the request also carries (`LegalDocumentsShown`), so the claim an order makes can never name a
    // document this screen did not show, and a document added here is claimed without anybody remembering to.
    final documents = [
      ('terms_condition', 'terms-and-conditions'),
      ('privacy_policy', 'privacy-policy'),
      if (LegalDocumentsShown.of(pages).contains('refund-policy'))
        ('refund_policy', 'refund-policy'),
    ];
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final comma = isArabic ? '، ' : ', ';

    final line = Row(children: [
      LavkooTick(
          label: agreed,
          isChosen: checkout.isAcceptTerms,
          onTap: checkout.toggleTermsCheck),
      const SizedBox(width: 2),
      Expanded(
        child: Text.rich(
          TextSpan(
            style: textRegular.copyWith(
                fontSize: 13,
                height: 1.6,
                color: LavkooLook.of(context).palette.mutedText),
            children: [
              TextSpan(text: '$agreed '),
              for (final (at, (name, slug)) in documents.indexed) ...[
                if (at > 0)
                  TextSpan(
                      text: at < documents.length - 1
                          ? comma
                          : isArabic
                              ? ' '
                              : ' and '),
                WidgetSpan(
                  alignment: PlaceholderAlignment.baseline,
                  baseline: TextBaseline.alphabetic,
                  child: _Document(
                      getTranslated(name, context)!, _pageOf(slug, pages),
                      // The Arabic "and" is written on to the word it stands before.
                      joinedBy:
                          isArabic && at == documents.length - 1 ? 'و' : null),
                ),
              ],
            ],
          ),
        ),
      ),
    ]);

    return Column(children: [
      OrderRefusal(timesTried > 0 && !checkout.isAcceptTerms
          ? getTranslated('agree_to_go_on', context)
          : null),
      LavkooShake(refusals: timesTried, child: line),
    ]);
  }

  static BusinessPageModel? _pageOf(
          String slug, List<BusinessPageModel>? pages) =>
      pages?.where((page) => page.slug == slug).lastOrNull;
}

/// The name of a document, which opens it where the shop has written it.
class _Document extends StatelessWidget {
  const _Document(this.name, this.page, {this.joinedBy});

  final String name;
  final BusinessPageModel? page;
  final String? joinedBy;

  @override
  Widget build(BuildContext context) {
    final palette = LavkooLook.of(context).palette;
    final page = this.page;

    return InkWell(
      onTap:
          page == null ? null : () => RouterHelper.getHtmlViewRoute(page: page),
      child: Text.rich(
          TextSpan(children: [
            if (joinedBy case final joinedBy?) TextSpan(text: joinedBy),
            TextSpan(
                text: name,
                style: textBold.copyWith(
                    fontSize: 13,
                    height: 1.6,
                    color: palette.primary,
                    decoration: page == null ? null : TextDecoration.underline,
                    decorationColor: palette.primary)),
          ]),
          // The words around it are scaled already.
          textScaler: TextScaler.noScaling,
          style: textRegular.copyWith(
              fontSize: 13, height: 1.6, color: palette.mutedText)),
    );
  }
}
