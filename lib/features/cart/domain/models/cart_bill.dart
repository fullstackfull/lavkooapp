import 'package:syriapharmacy/features/cart/domain/models/cart_model.dart';
import 'package:syriapharmacy/features/shipping/domain/models/chosen_shipping_method.dart';
import 'package:syriapharmacy/helper/cart_healper.dart';

/// What one shop sends of a basket.
class CartGroup {
  CartGroup._(this.lines, this.places);

  final List<CartModel> lines;

  /// Where each of [lines] stands in the whole basket.
  final List<int> places;

  /// The first line, which carries what holds for all of them: the shop, how it sends, from how much on.
  CartModel get shop => lines.first;

  String? get id => shop.cartGroupId;

  Iterable<CartModel> get chosen =>
      lines.where((line) => line.isChecked ?? false);

  bool get isAnyChosen => chosen.isNotEmpty;
  bool get areAllChosen => chosen.length == lines.length;

  /// Whether something of it has to be carried to the customer.
  bool get isCarried => chosen.any((line) => line.productType == 'physical');

  double get worth => chosen.fold(0, (sum, line) => sum + worthOf(line));

  /// A shop that is left out of the order asks for no least amount, as at the server.
  bool get isTooLittle =>
      isAnyChosen && worth < (shop.minimumOrderAmountInfo ?? 0);

  CartModel? get tooFewOf => chosen
      .where(
          (line) => line.quantity! < (line.productInfo?.minimumOrderQty ?? 1))
      .firstOrNull;

  CartModel? get moreThanThereIsOf =>
      chosen.where(isMoreThanThereIs).firstOrNull;

  static bool isMoreThanThereIs(CartModel line) =>
      line.productType == 'physical' &&
      line.quantity! > (line.productInfo?.totalCurrentStock ?? 0);

  FreeDeliveryOrderAmount? get freeDelivery =>
      shop.freeDeliveryOrderAmount?.status == 1
          ? shop.freeDeliveryOrderAmount
          : null;

  /// What a line comes to, with what is off it taken away.
  static double worthOf(CartModel line) =>
      (line.price! - line.discount!) * line.quantity!;

  static List<CartGroup> of(List<CartModel> lines) {
    final groups = <String?, CartGroup>{};
    for (final (place, line) in lines.indexed) {
      groups.putIfAbsent(line.cartGroupId, () => CartGroup._([], []))
        ..lines.add(line)
        ..places.add(place);
    }
    // The checkout and the shop's page read these two from the first line.
    for (final group in groups.values) {
      group.shop.isGroupChecked = group.areAllChosen;
      group.shop.isGroupItemChecked = group.isAnyChosen;
    }
    return groups.values.toList();
  }
}

/// What a basket comes to, counted from its lines as the shop gave them.
class CartBill {
  CartBill(
    this.lines, {
    required List<ChosenShippingMethodModel> sending,
    required this.isTaxApart,
    this.coupon = 0,
  })  : _sending = sending,
        groups = CartGroup.of(lines);

  final List<CartModel> lines;
  final List<CartGroup> groups;
  final List<ChosenShippingMethodModel> _sending;

  /// Whether the tax comes on top of the prices instead of being in them.
  final bool isTaxApart;

  /// What a coupon takes off.
  final double coupon;

  Iterable<CartModel> get chosen =>
      lines.where((line) => line.isChecked ?? false);

  int get pieces => chosen.fold(0, (sum, line) => sum + line.quantity!);

  bool get isCarried => groups.any((group) => group.isCarried);

  /// The products, with what is off each of them taken away already.
  double get amount => groups.fold(0, (sum, group) => sum + group.worth);

  double get discount =>
      chosen.fold(0, (sum, line) => sum + line.discount! * line.quantity!);

  double get tax => isTaxApart ? CartHelper().calculateVatTax(lines) : 0;

  double get shipping {
    final byTheOrder = isCarried
        ? _sending
            .where((way) => way.isCheckItemExist == 1)
            .fold(0.0, (sum, way) => sum + way.shippingCost!)
        : 0.0;
    return chosen.fold(
        byTheOrder, (sum, line) => sum + (line.shippingCost ?? 0));
  }

  /// What the shops give of the shipping, because enough was taken from them.
  double get freeDelivery => groups.where((group) => group.isAnyChosen).fold(
      0, (sum, group) => sum + (group.freeDelivery?.shippingCostSaved ?? 0));

  double get total => amount + tax + shipping - freeDelivery - coupon;

  /// Whether there is more to the total than the products themselves.
  bool get hasMoreThanProducts =>
      discount > 0 || tax > 0 || shipping > 0 || freeDelivery > 0 || coupon > 0;
}
