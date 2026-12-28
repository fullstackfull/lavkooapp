import 'package:syriapharmacy/features/order/domain/models/order_model.dart';

/// What an order cost. A sale at the counter keeps its lines and not its sum, so its sum is made of them.
extension OrderAmount on Orders {
  double? get amountToShow {
    if (orderType != 'POS') return orderAmount;
    final lines = details ?? const <Details>[];
    if (lines.isEmpty) return -(extraDiscount ?? 0);

    final things =
        lines.fold<double>(0, (sum, line) => sum + line.price! * line.qty!);
    final off = lines.fold<double>(0, (sum, line) => sum + line.discount!);
    final extra = extraDiscountType == 'percent'
        ? things * (extraDiscount! / 100)
        : extraDiscount ?? 0;

    return things +
        (totalTaxAmount ?? 0) -
        off +
        (shippingCost ?? 0) -
        (discountAmount ?? 0) -
        extra;
  }

  /// The photographs of what is in it.
  List<String> get photos => [
        for (final line in details ?? const <Details>[])
          line.product?.thumbnailFullUrl?.path ?? ''
      ];
}
