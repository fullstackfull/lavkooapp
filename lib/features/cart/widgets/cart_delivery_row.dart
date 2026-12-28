import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/common/page/lavkoo_figures.dart';
import 'package:syriapharmacy/common/page/lavkoo_need.dart';
import 'package:syriapharmacy/features/shipping/controllers/shipping_controller.dart';
import 'package:syriapharmacy/features/shipping/domain/models/shipping_method_model.dart';
import 'package:syriapharmacy/features/shipping/widgets/shipping_method_bottom_sheet_widget.dart';
import 'package:syriapharmacy/helper/price_converter.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';

/// How the products are sent and what that costs, or that it has to be chosen; it opens the ways
/// there are.
class CartDeliveryRow extends StatelessWidget {
  const CartDeliveryRow({
    super.key,
    required this.groupId,
    required this.sellerId,
    this.isMissing = false,
  });

  /// The shop's part of the basket, or null where one way holds for all of it.
  final String? groupId;
  final int? sellerId;

  /// The order cannot go on without it, and the customer has asked to go on.
  final bool isMissing;

  /// The ways the whole basket can be sent stand under this name and in this place.
  static const String _wholeBasket = 'all_cart_group';

  static void choose(BuildContext context,
      {String? groupId, required int? sellerId}) {
    final place = groupId == null
        ? 0
        : context.read<ShippingController>().placeOf(groupId);
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => ShippingMethodBottomSheetWidget(
        groupId: groupId ?? _wholeBasket,
        sellerIndex: place < 0 ? 0 : place,
        sellerId: sellerId,
      ),
    );
  }

  ShippingMethodModel? _chosen(ShippingController shipping) {
    final list = shipping.shippingList;
    final place = groupId == null ? 0 : shipping.placeOf(groupId);
    if (list == null || place < 0 || place >= list.length) return null;
    if (shipping.chosenShippingList.isEmpty) return null;
    final ways = list[place];
    final at = ways.shippingIndex ?? -1;
    return at < 0 ? null : ways.shippingMethodList?.elementAtOrNull(at);
  }

  @override
  Widget build(BuildContext context) {
    final chosen = _chosen(context.watch<ShippingController>());

    return LavkooNeed(
      icon: Icons.local_shipping_outlined,
      title: chosen?.title ?? getTranslated('choose_shipping_method', context)!,
      note: switch (chosen?.duration) {
        // The time is written in the language of whoever set it up.
        final time? =>
          '${getTranslated('shipping_time', context)}: \u2068$time\u2069',
        null => null,
      },
      trailing: switch (chosen?.cost) {
        final cost? => LavkooMoney(PriceConverter.convertPrice(context, cost),
            size: 17, color: LavkooLook.of(context).palette.text),
        null => null,
      },
      isGiven: chosen != null,
      isMissing: isMissing,
      onTap: () => choose(context, groupId: groupId, sellerId: sellerId),
    );
  }
}
