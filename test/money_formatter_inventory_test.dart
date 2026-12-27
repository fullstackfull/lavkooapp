import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

enum _Use {
  formatter,
  rating,
  health,
  fileSize,
  points,
  rounding,
  count,
  percent
}

/// What was decided about the uses of `toStringAsFixed` in one file: how many there are and what they write, so why none of them is an
/// amount of money written the way a screen should write it, through PriceConverter.
class _Looked {
  const _Looked({required this.count, required this.use, required this.reason});

  final int count;
  final _Use use;
  final String reason;
}

const Map<String, _Looked> _looked = <String, _Looked>{
  'lib/helper/price_converter.dart': _Looked(
      count: 9,
      use: _Use.formatter,
      reason:
          'the formatter itself: the digits of a box an amount is typed in, the total of an order compared with what a way of paying later takes, discounts in per cent and the short form of a count; every price is written by StorefrontMoney with the decimals of its currency'),
  'lib/features/storefront/storefront_money.dart': _Looked(
      count: 1,
      use: _Use.formatter,
      reason:
          'the decimals of the currency of every price; PriceConverter calls it'),
  'lib/common/basewidget/product_widget.dart': _Looked(
      count: 1,
      use: _Use.rating,
      reason: 'the average rating of a product card'),
  'lib/features/compare/screens/compare_product_screen.dart':
      _Looked(count: 1, use: _Use.rating, reason: 'the rating of a product'),
  'lib/features/dynamic_theme/renderers/collection_section_renderer.dart':
      _Looked(
          count: 1,
          use: _Use.rating,
          reason: 'what customers gave a product that is compared'),
  'lib/features/dynamic_theme/renderers/taxonomy_section_renderer.dart':
      _Looked(
          count: 2,
          use: _Use.rating,
          reason: 'the rating of an entry of a taxonomy section'),
  'lib/features/dynamic_theme/widgets/theme_shop_header.dart':
      _Looked(count: 1, use: _Use.rating, reason: 'the rating of a shop'),
  'lib/features/health/calculators/bmi_calculator_screen.dart': _Looked(
      count: 3,
      use: _Use.health,
      reason: 'a body mass index and a weight in kilograms'),
  'lib/features/health/calculators/dosage_converter_screen.dart':
      _Looked(count: 1, use: _Use.health, reason: 'a dosage in milligrams'),
  'lib/features/health/calculators/kids_dosage_screen.dart':
      _Looked(count: 1, use: _Use.health, reason: 'a dose of a medicine'),
  'lib/features/health/health_home_screen.dart': _Looked(
      count: 2,
      use: _Use.health,
      reason: 'the water drunk, in litres, and the sleep, in hours'),
  'lib/features/health/reminders/water_reminder_screen.dart': _Looked(
      count: 2,
      use: _Use.health,
      reason: 'the water drunk and its goal, in litres'),
  'lib/features/health/trackers/sleep_tracker_screen.dart':
      _Looked(count: 1, use: _Use.health, reason: 'the hours of rest'),
  'lib/features/loyaltyPoint/screens/loyalty_point_screen.dart': _Looked(
      count: 1,
      use: _Use.points,
      reason: 'the points of one movement of the customer, a count of points'),
  'lib/features/loyaltyPoint/widget/loyalty_point_info_widget.dart': _Looked(
      count: 2,
      use: _Use.points,
      reason:
          'the loyalty points of the customer, and the earn rate the shop sends as a percentage -- a count of points and a percentage, neither of them an amount of money'),
  'lib/features/more/widgets/square_item_widget.dart': _Looked(
      count: 1,
      use: _Use.points,
      reason:
          'the loyalty points; the wallet balance in the same widget goes through PriceConverter.convertPrice'),
  'lib/features/order_details/widgets/review_button_widget.dart': _Looked(
      count: 1, use: _Use.rating, reason: 'the rating given to an order'),
  'lib/features/order_details/widgets/review_reply_widget.dart': _Looked(
      count: 1, use: _Use.rating, reason: 'the rating given to an order'),
  'lib/features/product_details/widgets/cart_bottom_sheet_widget.dart': _Looked(
      count: 1,
      use: _Use.rating,
      reason:
          'the rating of the product in the sheet that adds it to the cart; its prices go through PriceConverter.convertPrice'),
  'lib/features/product_details/widgets/shop_info_widget.dart': _Looked(
      count: 1,
      use: _Use.rating,
      reason: 'the average rating of the shop of a product'),
  'lib/features/home/widgets/home_sections.dart': _Looked(
      count: 1,
      use: _Use.rating,
      reason:
          'the average rating of a product; its prices go through PriceConverter'),
  'lib/features/media_guidance/media_guidance_widget.dart': _Looked(
      count: 1,
      use: _Use.fileSize,
      reason: 'how large a file to upload may be, in megabytes'),
  'lib/features/product_details/widgets/product_title_widget.dart':
      _Looked(count: 1, use: _Use.rating, reason: 'the rating of a product'),
  'lib/features/restock/widgets/restock_list_item_widget.dart':
      _Looked(count: 1, use: _Use.rating, reason: 'the rating of a product'),
  'lib/features/review/widgets/overall_rating_widget.dart': _Looked(
      count: 1, use: _Use.rating, reason: 'the average rating of reviews'),
  'lib/features/shop/widgets/seller_card.dart':
      _Looked(count: 1, use: _Use.rating, reason: 'the rating of a shop'),
  'lib/features/shop/widgets/shop_info_widget.dart':
      _Looked(count: 1, use: _Use.rating, reason: 'the rating of a shop'),
  'lib/features/wallet/widgets/wallet_bonus_widget.dart':
      _Looked(count: 1, use: _Use.percent, reason: 'a bonus in per cent'),
  'lib/features/wishlist/widgets/wishlist_widget.dart':
      _Looked(count: 1, use: _Use.rating, reason: 'the rating of a product'),
  'lib/helper/image_size_checker.dart': _Looked(
      count: 4,
      use: _Use.fileSize,
      reason: 'the size of a file to upload, in megabytes or kilobytes'),
};

final RegExp _otherWays =
    RegExp(r'toStringAsPrecision|toStringAsExponential|NumberFormat');

int _otherWaysIn(String source) => source
    .split('\n')
    .where((String line) => !line.trimLeft().startsWith('//'))
    .fold(0,
        (int total, String line) => total + _otherWays.allMatches(line).length);

/// What every use of `NumberFormat`, `toStringAsPrecision` and `toStringAsExponential` in the app writes. None of them is money: a shop
/// card and a product's shop header both write how many products the shop has, in short form,
/// and a section of the theme writes the figures a shop tells of itself.
const Map<String, _Looked> _lookedAtOtherWays = <String, _Looked>{
  'lib/features/dynamic_theme/renderers/content_section_renderer.dart': _Looked(
      count: 1,
      use: _Use.count,
      reason:
          'the figures a shop tells of itself, such as how many customers, written whole; a band of prices goes through PriceConverter'),
  'lib/features/loyaltyPoint/widget/loyalty_point_converter_dialogue_widget.dart':
      _Looked(
          count: 1,
          use: _Use.points,
          reason: 'how many points one unit of money is worth'),
  'lib/features/shop/widgets/seller_card.dart': _Looked(
      count: 1,
      use: _Use.count,
      reason: 'how many products a shop has, in short form'),
  'lib/features/product_details/widgets/shop_info_widget.dart': _Looked(
      count: 1,
      use: _Use.count,
      reason:
          'how many products the shop of the product has, in short form; its prices go through PriceConverter'),
};

/// J-05 criterion 3: the cart, the checkout, the orders, the wallet and the coupons write every amount through one formatter, PriceConverter.
/// The way an amount escapes it is a screen that writes the number itself, and the way a screen does that is `toStringAsFixed`, so every
/// use of it in the app is listed above with what it writes. A new use, a new file and a changed count fail until someone has looked at the
/// number: is it money? And no file of those five features that writes an amount through PriceConverter formats a number with
/// `toStringAsFixed` itself, but a rounding that PriceConverter then writes.
///
/// A line that is a comment is not a use. This sees `toStringAsFixed`, `toStringAsPrecision`, `toStringAsExponential` and `NumberFormat`; an
/// amount a screen writes by interpolating the number into a string is not seen by it.
void main() {
  final Map<String, String> sources = <String, String>{
    for (final FileSystemEntity entity
        in Directory('lib').listSync(recursive: true))
      if (entity is File && entity.path.endsWith('.dart'))
        entity.path: entity.readAsStringSync(),
  };

  final RegExp numberToText = RegExp(r'\btoStringAsFixed\b');

  int usesIn(String source) => source
      .split('\n')
      .where((String line) => !line.trimLeft().startsWith('//'))
      .fold(
          0,
          (int total, String line) =>
              total + numberToText.allMatches(line).length);

  group('every use of toStringAsFixed in the app', () {
    test('is in the files that were looked at, and in no other', () {
      final Set<String> found = <String>{
        for (final MapEntry<String, String> source in sources.entries)
          if (usesIn(source.value) > 0) source.key,
      };

      expect(found, _looked.keys.toSet(),
          reason:
              'a file that writes a number with toStringAsFixed has to be looked at: is the number an amount of money? Money is written by PriceConverter.');
    });

    test('is as many in each file as were looked at', () {
      final Map<String, String> changed = <String, String>{
        for (final MapEntry<String, _Looked> entry in _looked.entries)
          if (usesIn(sources[entry.key] ?? '') != entry.value.count)
            entry.key:
                'looked at ${entry.value.count}, found ${usesIn(sources[entry.key] ?? '')}',
      };

      expect(changed, isEmpty,
          reason:
              'a use added to or taken from a file has to be looked at: is the number an amount of money?');
    });
  });

  group(
      'the amounts of the cart, the checkout, the orders, the wallet and the coupons',
      () {
    const List<String> features = <String>[
      'cart',
      'checkout',
      'order',
      'order_details',
      'wallet',
      'coupon',
    ];

    bool isOfTheFiveFeatures(String path) => features
        .any((String feature) => path.startsWith('lib/features/$feature/'));

    final Map<String, String> writtenByPriceConverter = <String, String>{
      for (final MapEntry<String, String> source in sources.entries)
        if (isOfTheFiveFeatures(source.key) &&
            source.value.contains('PriceConverter.'))
          source.key: source.value,
    };

    test('are written by files that were found, in each of the five features',
        () {
      expect(writtenByPriceConverter, isNotEmpty);
      for (final String feature in features) {
        expect(
            writtenByPriceConverter.keys.where(
                (String path) => path.startsWith('lib/features/$feature/')),
            isNotEmpty,
            reason: feature);
      }
    });

    test(
        'are written by no file that formats a number with toStringAsFixed, but a rounding that PriceConverter then writes',
        () {
      final Map<String, int> formatting = <String, int>{
        for (final MapEntry<String, String> source
            in writtenByPriceConverter.entries)
          if (usesIn(source.value) > 0 &&
              _looked[source.key]?.use != _Use.percent)
            source.key: usesIn(source.value),
      };
      final Map<String, int> roundings = <String, int>{
        for (final MapEntry<String, _Looked> entry in _looked.entries)
          if (entry.value.use == _Use.rounding) entry.key: entry.value.count,
      };

      expect(formatting, roundings);
    });

    test('are written by no other way of writing a number with decimals', () {
      final Set<String> found = <String>{
        for (final MapEntry<String, String> source in sources.entries)
          if (isOfTheFiveFeatures(source.key) && _otherWaysIn(source.value) > 0)
            source.key,
      };

      expect(found, isEmpty);
    });
  });

  /// The six directories above are not every screen that writes an amount: the wallet balance of the "more" screen, the amounts of a
  /// refund and the coupons of a shop's page are outside them, and a `NumberFormat` added to any of those would have gone unseen. So
  /// every other way of writing a number with decimals is accounted for across the whole of `lib`, in the way the uses of
  /// `toStringAsFixed` are, and a new one fails until someone has looked at the number.
  group('every other way of writing a number with decimals in the app', () {
    test('is in the files that were looked at, and in no other', () {
      final Set<String> found = <String>{
        for (final MapEntry<String, String> source in sources.entries)
          if (_otherWaysIn(source.value) > 0) source.key,
      };

      expect(found, _lookedAtOtherWays.keys.toSet(),
          reason:
              'a file that writes a number by another route has to be looked at: is the number an amount of money? Money is written by PriceConverter.');
    });

    test('is as many in each file as were looked at', () {
      final Map<String, String> changed = <String, String>{
        for (final MapEntry<String, _Looked> entry
            in _lookedAtOtherWays.entries)
          if (_otherWaysIn(sources[entry.key] ?? '') != entry.value.count)
            entry.key:
                'looked at ${entry.value.count}, found ${_otherWaysIn(sources[entry.key] ?? '')}',
      };

      expect(changed, isEmpty,
          reason:
              'a use added to or taken from a file has to be looked at: is the number an amount of money?');
    });
  });
}
