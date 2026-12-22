import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/features/order/controllers/order_controller.dart';
import 'package:syriapharmacy/features/storefront/order_country_name.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';
import 'package:syriapharmacy/utill/dimensions.dart';

/// The market a customer narrows their own order history to (A2-08, the app's half).
///
/// The website's history page has had this filter and the app had only the market LABEL on each row, so a customer with
/// orders in two markets could see which market each order was sold in and could not ask for one market's orders. The
/// server has taken the filter the whole time: `?storefront=` on the order list, narrowed by
/// `OrderMarketReading::narrowToPickedMarket`.
///
/// **It is offered only to a customer who has bought in more than one market**, which is the rule the website applies
/// through `marketsOfCustomer()`: a filter that offers one market is a control that can only answer what the screen
/// already shows. `OrderController.marketsToOffer` is empty for such a customer and empty while storefronts are off --
/// the orders then name no market at all -- so this widget renders NOTHING on today's platform and the history screen
/// is exactly what it is now.
///
/// "Every market" is the first choice and the one a history starts on, deliberately: a history narrowed by default to
/// the storefront the app happens to be serving would hide a customer's own past the moment they switched markets.
class OrderMarketFilterWidget extends StatelessWidget {
  const OrderMarketFilterWidget({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<OrderController>(
      builder: (BuildContext context, OrderController orderController, _) {
        final List<String> markets = orderController.marketsToOffer;

        if (markets.isEmpty) {
          return const SizedBox.shrink();
        }

        return Padding(
          padding: const EdgeInsets.symmetric(
              horizontal: Dimensions.paddingSizeLarge,
              vertical: Dimensions.paddingSizeExtraSmall),
          child: Row(
            children: [
              Text(
                '${getTranslated('market', context)}:',
                style: titilliumRegular.copyWith(
                    fontSize: Dimensions.fontSizeSmall,
                    color: Theme.of(context).hintColor),
              ),
              const SizedBox(width: Dimensions.paddingSizeSmall),
              Expanded(
                child: DropdownButton<String?>(
                  key: const Key('order-history-market-filter'),
                  isExpanded: true,
                  underline: const SizedBox.shrink(),
                  value: orderController.pickedMarket,
                  onChanged: (String? market) =>
                      orderController.pickMarket(market),
                  items: <DropdownMenuItem<String?>>[
                    DropdownMenuItem<String?>(
                      value: null,
                      child: Text(getTranslated('all', context) ?? 'All',
                          style: titilliumRegular.copyWith(
                              fontSize: Dimensions.fontSizeSmall)),
                    ),
                    ...markets.map((String market) => DropdownMenuItem<String?>(
                          value: market,
                          child: Text(OrderCountryName.ofCode(context, market),
                              style: titilliumRegular.copyWith(
                                  fontSize: Dimensions.fontSizeSmall)),
                        )),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
