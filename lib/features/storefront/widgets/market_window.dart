import 'package:flutter/material.dart';
import 'package:syriapharmacy/features/storefront/domain/models/storefront_country.dart';
import 'package:syriapharmacy/features/storefront/widgets/market_flag.dart';
import 'package:syriapharmacy/features/storefront/widgets/storefront_chooser_sheet.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_window.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// A market as a window of the shop's front. A ring stands round the one the customer is in, and the light is out in one that has closed.
class MarketWindow extends StatelessWidget {
  const MarketWindow(this.market,
      {super.key, this.isHere = false, this.isShut = false});

  final StorefrontCountry market;
  final bool isHere;
  final bool isShut;

  @override
  Widget build(BuildContext context) => Opacity(
        opacity: isShut ? .5 : 1,
        child: SizedBox(
          width: 118,
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            LavkooNiche(
              width: 118,
              height: 146,
              isChosen: isHere,
              child: Center(child: MarketFlag(market.code, width: 62)),
            ),
            const SizedBox(height: 8),
            Text(StorefrontChooserSheet.nameOf(context, market.code),
                textAlign: TextAlign.center,
                style: textBold.copyWith(
                    fontSize: 14,
                    height: 1.4,
                    color: LavkooLook.of(context).palette.text)),
          ]),
        ),
      );
}

/// Two markets beside each other, the one a sentence speaks of first standing first.
class TwoMarkets extends StatelessWidget {
  const TwoMarkets(this.first, this.second, {super.key});

  final MarketWindow first;
  final MarketWindow second;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
        child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [first, const SizedBox(width: 24), second]),
      );
}
