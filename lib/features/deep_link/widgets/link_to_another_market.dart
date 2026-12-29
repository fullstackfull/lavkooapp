import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/basewidget/custom_button_widget.dart';
import 'package:syriapharmacy/common/page/lavkoo_sheet.dart';
import 'package:syriapharmacy/features/storefront/domain/models/storefront_country.dart';
import 'package:syriapharmacy/features/storefront/widgets/market_window.dart';
import 'package:syriapharmacy/features/storefront/widgets/storefront_chooser_sheet.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';

/// Asks whether to follow a link into the market it was made for, with that market and the customer's own before their eyes. Closes with
/// true where the link is followed.
class LinkToAnotherMarket extends StatelessWidget {
  const LinkToAnotherMarket(
      {super.key, required this.there, required this.here});

  final StorefrontCountry there;
  final StorefrontCountry? here;

  @override
  Widget build(BuildContext context) => LavkooSheet(
        title: getTranslated('deep_link_other_market_title', context) ?? '',
        note: (getTranslated('deep_link_other_market_body', context) ?? '')
            .replaceAll(
                '{store}', StorefrontChooserSheet.nameOf(context, there.code)),
        action: Row(children: [
          Expanded(
            child: CustomButton(
                isBorder: true,
                buttonText: getTranslated('deep_link_stay_here', context),
                onTap: () => Navigator.of(context).pop(false)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: CustomButton(
                buttonText: getTranslated('deep_link_open_there', context),
                onTap: () => Navigator.of(context).pop(true)),
          ),
        ]),
        child: here == null
            ? const SizedBox.shrink()
            : TwoMarkets(
                MarketWindow(here!, isHere: true), MarketWindow(there)),
      );
}
