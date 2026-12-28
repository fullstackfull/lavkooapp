import 'package:flutter/material.dart';
import 'package:syriapharmacy/features/storefront/domain/models/order_market.dart';
import 'package:syriapharmacy/features/storefront/order_country_name.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';

/// The flag of a country the shop sells in, beside its name.
class MarketFlag extends StatelessWidget {
  const MarketFlag(this.country, {super.key, this.width = 24});

  /// The country's code, such as `SA`.
  final String country;
  final double width;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final height = width * .7;

    return ExcludeSemantics(
      child: Container(
        width: width,
        height: height,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: look.garden.fill,
          borderRadius: BorderRadius.circular(width * .16),
        ),
        foregroundDecoration: BoxDecoration(
          borderRadius: BorderRadius.circular(width * .16),
          border: Border.all(color: look.garden.line, width: .8),
        ),
        child: Image.asset(
          'flags/${country.toLowerCase()}.png',
          package: 'country_code_picker',
          fit: BoxFit.cover,
          cacheWidth: (width * MediaQuery.devicePixelRatioOf(context)).round(),
          errorBuilder: (context, _, __) => Icon(Icons.public_rounded,
              size: height * .9, color: look.garden.secondInk),
        ),
      ),
    );
  }
}

/// The country an order was sold in, beside its flag. Nothing where the shop tells none.
class MarketOfOrder extends StatelessWidget {
  const MarketOfOrder(this.market, {super.key, required this.style});

  final OrderMarket? market;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    final name = OrderCountryName.of(context, market);
    if (name == null) return const SizedBox.shrink();

    return Row(mainAxisSize: MainAxisSize.min, children: [
      MarketFlag(market!.countryToShow()!, width: 20),
      const SizedBox(width: 7),
      Flexible(child: Text(name, style: style)),
    ]);
  }
}
