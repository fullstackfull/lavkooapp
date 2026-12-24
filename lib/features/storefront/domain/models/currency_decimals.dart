import 'package:syriapharmacy/features/storefront/domain/models/storefront_money_block.dart';

/// How many decimals the shop writes each of its currencies with (B-03, J-109), where a storefront keeps the platform's money.
///
/// `GET /api/v1/config` carries it as `currency_decimals`, by currency code, because there the customer may read prices in any currency of
/// the shop's list. A shop that does not send it is read as [none], and the app then writes those prices as it always has: in whole numbers.
/// A storefront that trades in its own currency is told its decimals by [StorefrontMoneyBlock] instead.
class CurrencyDecimals {
  const CurrencyDecimals._(this._byCode);

  static const CurrencyDecimals none = CurrencyDecimals._(<String, int>{});

  final Map<String, int> _byCode;

  /// Total and never throwing: a code whose number is none a currency has is left out, and an answer that is no map is [none].
  factory CurrencyDecimals.fromJson(Object? json) {
    if (json is! Map) {
      return none;
    }

    final Map<String, int> byCode = <String, int>{};
    json.forEach((Object? code, Object? sent) {
      final int? decimals = StorefrontMoneyBlock.decimalsIn(sent);
      if (decimals != null) {
        byCode['$code'.trim().toUpperCase()] = decimals;
      }
    });

    return CurrencyDecimals._(byCode);
  }

  /// The decimals of [currencyCode], or null when the shop named none for it.
  int? of(String? currencyCode) => _byCode[currencyCode?.trim().toUpperCase()];
}
