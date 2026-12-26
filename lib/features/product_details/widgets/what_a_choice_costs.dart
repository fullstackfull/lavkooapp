import 'package:flutter/widgets.dart';
import 'package:syriapharmacy/features/product_details/domain/models/product_details_model.dart';
import 'package:syriapharmacy/helper/price_converter.dart';

/// What one kind of a product costs and whether it is there: found by the name the basket finds it by, and priced as the sheet it is chosen in prices it.
class ChoiceCost {
  const ChoiceCost._(
      {required this.price, required this.before, required this.isThere});

  final String price;

  /// Null where nothing is taken off.
  final String? before;
  final bool isThere;

  /// Null where the shop has no such kind.
  static ChoiceCost? of(BuildContext context, ProductDetailsModel product,
      {required int shade, required List<int> options}) {
    final kinds = product.variation ?? const [];
    double? price = product.unitPrice;
    int stock = product.currentStock ?? 0;

    if (kinds.isNotEmpty) {
      final name = [
        if (product.colors?.isNotEmpty ?? false)
          product.colors![shade].name ?? '',
        for (final (index, choice) in (product.choiceOptions ?? []).indexed)
          choice.options![options[index]].trim(),
      ].join('-').replaceAll(' ', '');
      final kind = kinds
          .where((kind) => kind.type?.replaceAll(' ', '') == name)
          .firstOrNull;
      if (kind == null) return null;
      price = kind.price;
      stock = kind.qty ?? 0;
    }

    final clearance = product.clearanceSale;
    final isCleared = (clearance?.discountAmount ?? 0) > 0;
    final discount = isCleared ? clearance?.discountAmount : product.discount;

    return ChoiceCost._(
      price: PriceConverter.convertPrice(context, price,
          discount: discount,
          discountType:
              isCleared ? clearance?.discountType : product.discountType),
      before: (discount ?? 0) > 0
          ? PriceConverter.convertPrice(context, price)
          : null,
      isThere: product.productType != 'physical' || stock > 0,
    );
  }
}
