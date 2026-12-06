import 'package:flutter/widgets.dart';
import 'package:syriapharmacy/features/storefront/domain/models/order_market.dart';
import 'package:syriapharmacy/features/storefront/widgets/storefront_chooser_sheet.dart';

/// The country an order was sold in, written for the customer to read beside the order (GCC-05, J-13.1): its name in the language of the app,
/// or its code when the app has no name for it.
class OrderCountryName {
  const OrderCountryName._();

  /// Null while storefronts are off and when the order names no country, so a screen that has nothing to write leaves out the line.
  static String? of(BuildContext context, OrderMarket? market) {
    final String? country = market?.countryToShow();

    return country == null ? null : ofCode(context, country);
  }

  /// The same name for a country the screen already holds the CODE of, which is what a history's market filter offers
  /// (A2-08): its name in the language of the app, or the code itself when the app has no name for it.
  ///
  /// It is here rather than in the order feature on purpose. `existing_orders_not_gated_test` refuses any source under
  /// `lib/features/order/` that names `Storefront` -- the guard that keeps a customer's own order history from ever
  /// being held back by the selling gate -- and naming a country means asking the chooser. So the asking lives on this
  /// side of that line, exactly as [of] already does for the order widget.
  static String ofCode(BuildContext context, String country) =>
      StorefrontChooserSheet.nameOf(context, country);
}
