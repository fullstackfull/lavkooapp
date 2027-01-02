import 'package:syriapharmacy/features/storefront/domain/models/storefront_country.dart';
import 'package:syriapharmacy/helper/amount_in_words.dart';

/// How the prices of a storefront with its own currency are written (GCC-05, J-05).
///
/// A storefront other than the default one trades in its own currency and the server sends its amounts as they are priced, in that
/// currency: nothing is converted from another storefront's amounts. So an amount is shown as it came, with the decimals of its
/// currency (three for the Kuwaiti and Bahraini dinar and the Omani rial, two for the riyals, the dirham and the pounds), and never
/// multiplied by the exchange rate of a currency list that belongs to another storefront.
///
/// The default storefront keeps the platform's money, converted at the rate of the currency the customer chose, and `PriceConverter` writes
/// that number through [formatWithoutSymbol] too, so one rule says the decimals of every amount in the app.
class StorefrontMoney {
  const StorefrontMoney._();

  static const int _defaultDecimals = 2;

  /// ISO 4217, as the server's `WorldCurrency` has it: the currencies that are not written with two decimals.
  static const Map<int, Set<String>> _currenciesOfOtherDecimals =
      <int, Set<String>>{
    0: <String>{
      'BIF', 'CLP', 'DJF', 'GNF', 'ISK', 'JPY', 'KMF', 'KRW', 'PYG', //
      'RWF', 'UGX', 'UYI', 'VND', 'VUV', 'XAF', 'XOF', 'XPF',
    },
    3: <String>{'BHD', 'IQD', 'JOD', 'KWD', 'LYD', 'OMR', 'TND'},
    4: <String>{'CLF', 'UYW'},
  };

  /// The currencies whose coins are used by nobody: an amount without a fraction is written without one, "25,000" and never "25,000.000". It
  /// is about writing alone. An amount that does hold a fraction shows it, so that what is read is what is charged, and a shop that writes its
  /// money with a number of its own keeps that number.
  static const Set<String> _writtenWhole = <String>{'IQD'};

  static final RegExp _hasLetters = RegExp(r'[A-Za-z؀-ۿ]');

  /// Whether the prices of [storefront] are written by this class: storefronts are on and it is not the default storefront.
  static bool writesPricesOf(StorefrontCountry storefront,
          {required bool enabled}) =>
      enabled && storefront.code != StorefrontCountry.defaultCountry.code;

  /// The decimals an amount of a currency is written with: the number the server [named] for it when it named one, else the number ISO 4217
  /// gives it, which is two for all but a few.
  ///
  /// The server is preferred because its register of markets defines the decimals of a currency, while the table above is this app's copy of
  /// the standard. The table is the answer for a shop whose version of the server names none, so that 13.99 is 13.99 there as well and never
  /// 14 (F-045).
  static int decimalsOf(String currencyCode, {int? named}) {
    if (named != null) {
      return named;
    }

    final String code = currencyCode.trim().toUpperCase();
    for (final MapEntry<int, Set<String>> currencies
        in _currenciesOfOtherDecimals.entries) {
      if (currencies.value.contains(code)) {
        return currencies.key;
      }
    }

    return _defaultDecimals;
  }

  /// [amount] with the decimals of [currencyCode] and a comma between thousands, without a symbol. A missing, infinite or not-a-number
  /// amount is written as zero, and an amount that rounds to zero carries no minus sign.
  static String formatWithoutSymbol(double? amount,
      {required String currencyCode, int? decimals}) {
    final int places = decimalsOf(currencyCode, named: decimals);
    final double value =
        amount == null || amount.isNaN || amount.isInfinite ? 0 : amount;

    final String fixed = value.abs().toStringAsFixed(places);
    final List<String> parts = fixed.split('.');
    final String whole = _groupThousands(parts.first);
    final bool showsItsFraction = parts.length > 1 &&
        !(_writtenWhole.contains(currencyCode.trim().toUpperCase()) &&
            places == decimalsOf(currencyCode) &&
            double.parse(parts[1]) == 0);
    final String number = showsItsFraction ? '$whole.${parts[1]}' : whole;

    return value < 0 && double.parse(fixed) != 0 ? '-$number' : number;
  }

  /// [amount] with its currency mark on the left, or on the right when [symbolOnRight] is true. The mark is [symbol], or the currency
  /// code when the server sent none; a mark made of letters is set apart from the number by a space ("KWD 12.500", "12.500 KWD"), a
  /// sign such as a dollar is not. A [language] that writes amounts in a way of its own keeps it, whichever side the server names.
  static String format(double? amount,
      {required String currencyCode,
      String? symbol,
      bool symbolOnRight = false,
      int? decimals,
      String? language}) {
    final String number = formatWithoutSymbol(amount,
        currencyCode: currencyCode, decimals: decimals);
    final String trimmed = symbol?.trim() ?? '';

    return withMark(number,
        mark: trimmed.isEmpty ? currencyCode.trim().toUpperCase() : trimmed,
        onRight: symbolOnRight,
        language: language);
  }

  /// [number], written as "1,234.50", beside [mark]: set apart by a space when the mark is made of letters, and against it when it is a sign;
  /// or as [language] writes the two.
  static String withMark(String number,
      {required String mark, required bool onRight, String? language}) {
    final String gap = _hasLetters.hasMatch(mark) ? ' ' : '';

    return AmountInWords.besideItsMark(
            AmountInWords.figure(number, language: language),
            mark: mark,
            language: language) ??
        (onRight ? '$number$gap$mark' : '$mark$gap$number');
  }

  static String _groupThousands(String digits) {
    final StringBuffer grouped = StringBuffer();

    for (int index = 0; index < digits.length; index++) {
      if (index > 0 && (digits.length - index) % 3 == 0) {
        grouped.write(',');
      }
      grouped.write(digits[index]);
    }

    return grouped.toString();
  }
}
