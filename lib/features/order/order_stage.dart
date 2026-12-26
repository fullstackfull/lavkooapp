import 'package:flutter/widgets.dart';
import 'package:syriapharmacy/common/page/lavkoo_parts.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';

/// How far an order has come, read from the state the server gives it.
abstract final class OrderStage {
  /// What an order goes through when nothing stops it.
  static const List<String> way = [
    'pending',
    'confirmed',
    'processing',
    'out_for_delivery',
    'delivered',
  ];

  /// How many stations of [way] are behind the order, or null when it left the way: cancelled, returned, not delivered.
  static int? reached(String? status) {
    final at = way.indexOf(status ?? '');
    return at < 0 ? null : at + 1;
  }

  static LavkooTone tone(String? status) => switch (status) {
        'delivered' || 'confirmed' => LavkooTone.good,
        'pending' || 'processing' || 'out_for_delivery' => LavkooTone.waiting,
        'canceled' ||
        'failed' ||
        'fail_to_delivered' ||
        'returned' =>
          LavkooTone.bad,
        _ => LavkooTone.calm,
      };
}

/// How many products, in words that agree with the number.
String countOfItems(BuildContext context, int count) {
  final key = switch (count) {
    1 => 'items_one',
    2 => 'items_two',
    >= 3 && <= 10 => 'items_few',
    _ => 'items_many',
  };
  final words = getTranslated(key, context);
  return words == null || words == key
      ? '$count ${getTranslated('products', context)}'
      : words.replaceFirst('%s', '$count');
}
