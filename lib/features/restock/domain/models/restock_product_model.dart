import 'dart:math' as math;

import 'package:syriapharmacy/features/product/domain/models/product_model.dart';

/// The products a customer asked to be told of, as far as they were read.
class RestockProductModel {
  RestockProductModel({this.data, this.totalSize, this.limit, this.offset});

  RestockProductModel.fromJson(Map<String, dynamic> json)
      : data = [
          for (final one in json['data'] as List? ?? const [])
            AwaitedProduct.fromJson(one),
        ],
        totalSize = json['total_size'],
        limit = json['limit'],
        offset = json['offset'];

  List<AwaitedProduct>? data;
  int? totalSize;
  String? limit;
  String? offset;
}

/// A product the customer waits for, and which kind of it.
class AwaitedProduct {
  AwaitedProduct({this.id, this.variant, this.fcmTopic, this.product});

  AwaitedProduct.fromJson(Map<String, dynamic> json)
      : id = json['id'],
        variant = json['variant'],
        fcmTopic = json['fcm_topic'],
        product =
            json['product'] == null ? null : Product.fromJson(json['product']);

  final int? id;

  /// What the shop's list of kinds calls the awaited one, without spaces.
  final String? variant;

  /// What the phone listens to for news of it.
  final String? fcmTopic;
  final Product? product;

  /// The awaited kind in the words it is chosen by, its colour and its options. Empty where the product has no kinds.
  late final List<String> kind = _wordsOf(variant ?? '');

  /// Whether as many of that kind are there again as one has to buy.
  bool get isBack {
    final least = math.max(1, product?.minimumOrderQuantity ?? 1);
    final offered = (product?.variation ?? const [])
        .where((one) => one.type?.replaceAll(' ', '') == variant)
        .firstOrNull;

    return (offered?.qty ?? product?.currentStock ?? 0) >= least;
  }

  List<String> _wordsOf(String code) {
    if (code.isEmpty) return const [];
    final colours = product?.colors ?? const [];
    final choices = [
      if (colours.isNotEmpty) [for (final one in colours) one.name ?? ''],
      for (final one in product?.choiceOptions ?? const <ChoiceOptions>[])
        one.options ?? const <String>[],
    ];

    return _read(code, choices) ?? [code];
  }

  /// One word of each of [choices] whose names, put together, are [code].
  static List<String>? _read(String code, List<List<String>> choices) {
    if (choices.isEmpty) return code.isEmpty ? const [] : null;

    for (final word in choices.first) {
      final bare = word.replaceAll(' ', '');
      final isLast = choices.length == 1;
      final beginning = isLast ? bare : '$bare-';
      if (!code.startsWith(beginning)) continue;
      final others =
          _read(code.substring(beginning.length), choices.sublist(1));
      if (others != null) return [word.trim(), ...others];
    }
    return null;
  }
}
