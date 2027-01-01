import 'dart:math';

import 'package:flutter/material.dart';
import 'package:syriapharmacy/features/splash/controllers/splash_controller.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/features/splash/domain/models/config_model.dart';
import 'package:syriapharmacy/features/storefront/controllers/storefront_controller.dart';
import 'package:syriapharmacy/features/storefront/domain/models/order_market.dart';
import 'package:syriapharmacy/features/storefront/domain/models/storefront_country.dart';
import 'package:syriapharmacy/features/storefront/domain/models/storefront_money_block.dart';
import 'package:syriapharmacy/features/storefront/storefront_config.dart';
import 'package:syriapharmacy/features/storefront/storefront_money.dart';
import 'package:syriapharmacy/helper/amount_in_words.dart';
import 'package:syriapharmacy/utill/home_country.dart';

class PriceConverter {
  /// The storefront the customer is on when it trades in its own currency (GCC-05, J-05); null while storefronts are off and on the default
  /// storefront, which keep the platform's money (and the currency the customer chose in the settings).
  static StorefrontCountry? _storefrontOfOwnCurrency(BuildContext context) {
    if (!StorefrontConfig.enabled) {
      return null;
    }

    final StorefrontCountry storefront =
        Provider.of<StorefrontController>(context, listen: false).current;

    return StorefrontMoney.writesPricesOf(storefront, enabled: true)
        ? storefront
        : null;
  }

  /// The mark of [currencyCode] in the server's currency list, or null when the server sent none.
  static String? _symbolOf(ConfigModel? configModel, String currencyCode) {
    for (final CurrencyList currency
        in configModel?.currencyList ?? const <CurrencyList>[]) {
      if (currency.code == currencyCode) {
        return currency.symbol;
      }
    }

    return null;
  }

  /// The money the server named for this request, when it is the money of [currencyCode] (GCC-05, B-03).
  ///
  /// The block names the currency of the REQUEST, and an amount is not always in it: the amounts of an order are written in the currency
  /// the order was sold in (J-13.1), which is another market's money whenever the customer has moved since. So the currency is checked
  /// before the block is used, or this market's decimals and mark would be put on another market's money.
  ///
  /// Null when the shop sent no block, which is every shop that has storefronts off and the default storefront of every shop: the mark of
  /// the currency list, the global symbol position and the decimals the standard gives the currency then stand.
  static StorefrontMoneyBlock? _moneyNamedFor(
      ConfigModel? configModel, String currencyCode) {
    final StorefrontMoneyBlock? named = configModel?.storefrontMoney;

    return named != null && named.isMoneyOf(currencyCode) ? named : null;
  }

  /// The currency code of the storefront the customer is on when that storefront trades in its own currency, else null: the code the
  /// customer chose in the settings applies (`SplashController.myCurrency`), as it always has.
  static String? ownCurrencyCode(BuildContext context) =>
      _storefrontOfOwnCurrency(context)?.currency;

  /// The mark of that currency: the one the server named for this market's money, else the symbol of the server's currency list, else the
  /// currency code. Null when the customer is not on a storefront that trades in its own currency.
  static String? ownCurrencySymbol(BuildContext context) {
    final StorefrontCountry? storefront = _storefrontOfOwnCurrency(context);
    if (storefront == null) {
      return null;
    }

    final ConfigModel? configModel =
        Provider.of<SplashController>(context, listen: false).configModel;
    final String? symbol =
        _moneyNamedFor(configModel, storefront.currency)?.symbol ??
            _symbolOf(configModel, storefront.currency);

    return symbol == null || symbol.trim().isEmpty
        ? storefront.currency
        : symbol;
  }

  /// The currency code to send with an order, a payment or an analytics event: the storefront's own currency when it has one, else the
  /// currency the customer chose in the settings (which may be null before the config arrives).
  static String? currencyCodeToSend(BuildContext context) =>
      ownCurrencyCode(context) ??
      Provider.of<SplashController>(context, listen: false).myCurrency?.code;

  /// The mark to write beside an amount the customer types or reads outside the price helpers: the storefront's own, else the one of
  /// the currency chosen in the settings (null before the config arrives).
  static String? currencySymbolToShow(BuildContext context) =>
      ownCurrencySymbol(context) ??
      Provider.of<SplashController>(context, listen: false).myCurrency?.symbol;

  /// The currency code an analytics event is attributed in (J-05, GCC-05).
  ///
  /// An event names a currency beside a number, so the wrong code is not a cosmetic error: a basket of 12.500 dinars reported as 12.500
  /// Syrian pounds is a different amount of money, and every conversion of every market was being counted in one currency none of them
  /// trades in. So the code is the storefront's own when that storefront has one, the code the customer chose in the settings otherwise,
  /// and the money of the shop's own country only when neither is known yet.
  ///
  /// The context is nullable because these calls are made from controllers that run after an await, where `Get.context` can be gone; a
  /// missing context used to be a crash at the bang (`Get.context!`) in an analytics line, which is the least deserving place in the app
  /// to lose a session over.
  static String analyticsCurrencyCode(BuildContext? context) =>
      (context == null ? null : currencyCodeToSend(context)) ??
      HomeCountry.current.currency;

  /// The price written in the currency of the storefront the customer is on, when that storefront trades in its own currency
  /// (GCC-05, J-05); null while storefronts are off and on the default storefront, which keep the platform's money below.
  static String? _priceOfOwnCurrency(BuildContext context, double? price,
      {bool withSymbol = true}) {
    final StorefrontCountry? storefront = _storefrontOfOwnCurrency(context);
    if (storefront == null) {
      return null;
    }

    if (!withSymbol) {
      final ConfigModel? configModel =
          Provider.of<SplashController>(context, listen: false).configModel;

      return StorefrontMoney.formatWithoutSymbol(price,
          currencyCode: storefront.currency,
          decimals: _moneyNamedFor(configModel, storefront.currency)?.decimals);
    }

    return _priceIn(context, price, currencyCode: storefront.currency);
  }

  /// The price written in [currencyCode]: the decimals, the mark and the side the server named for this market's money, and, for each of the
  /// three the server named none, the decimals of that currency, the mark of the server's currency list (the code when it sent none) and the
  /// side the global config says — which is what every shop that sends no money block answers, so nothing moves for one that does not.
  static String _priceIn(BuildContext context, double? price,
      {required String currencyCode}) {
    final ConfigModel? configModel =
        Provider.of<SplashController>(context, listen: false).configModel;
    final StorefrontMoneyBlock? named =
        _moneyNamedFor(configModel, currencyCode);

    return StorefrontMoney.format(price,
        currencyCode: currencyCode,
        symbol: named?.symbol ?? _symbolOf(configModel, currencyCode),
        symbolOnRight: named?.symbolOnRight ??
            configModel?.currencySymbolPosition == 'right',
        decimals: named?.decimals,
        language: AmountInWords.languageOf(context));
  }

  /// A sum the server wrote out in a currency of its own, such as a payment that was started in another shop: with the decimals it was written
  /// with, because this market's money says nothing of that one.
  static String sumAsTold(
      BuildContext context, String sum, String currencyCode) {
    final ConfigModel? configModel =
        Provider.of<SplashController>(context, listen: false).configModel;

    return StorefrontMoney.format(double.tryParse(sum),
        currencyCode: currencyCode,
        symbol: _symbolOf(configModel, currencyCode),
        symbolOnRight: configModel?.currencySymbolPosition == 'right',
        decimals: sum.contains('.') ? sum.split('.').last.length : 0,
        language: AmountInWords.languageOf(context));
  }

  // static String convertPrice(BuildContext context, double? price,
  //     {double? discount, String? discountType}) {
  //   if (discount != null && discountType != null) {
  //     if (discountType == 'amount' || discountType == 'flat') {
  //       price = price! - discount;
  //     } else if (discountType == 'percent' || discountType == 'percentage') {
  //       price = price! - ((discount / 100) * price);
  //     }
  //   }
  //   final splashController =
  //       Provider.of<SplashController>(context, listen: false);
  //   final isNewMode = false; // splashController.isNewPricingMode; (Temporarily disabled)
  //   if (isNewMode && price != null) {
  //     if (price > 100.0) {
  //       price = (price / 100.0).truncateToDouble();
  //     }
  //   }
  //
  //   final configModel = splashController.configModel;
  //   if (configModel == null ||
  //       splashController.myCurrency == null ||
  //       splashController.usdCurrency == null) {
  //     return price?.toStringAsFixed(1) ?? '0.0';
  //   }
  //   bool singleCurrency = false; // configModel.currencyModel == 'single_currency';
  //   bool inRight = configModel.currencySymbolPosition == 'right';
  //
  //   try {
  //     return '${inRight ? '' : splashController.myCurrency!.symbol}'
  //         '${(singleCurrency ? price : price! * splashController.myCurrency!.exchangeRate! * (1 / splashController.usdCurrency!.exchangeRate!))!.toStringAsFixed(configModel.decimalPointSettings ?? 1).replaceAllMapped(RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (Match m) => '${m[1]},')}'
  //         '${inRight ? splashController.myCurrency!.symbol : ''}';
  //   } catch (e) {
  //     return price.toString();
  //   }
  // }
  /// What [price] comes to in [currencyCode], as a number to compare and not one to print, or null when the app cannot say. The money of a
  /// storefront that trades in its own currency is in that currency already and is never converted into another; the platform's is converted at
  /// the rates of the server's list, as every price on the screen is. Rounded to the decimals of the currency, which is what is charged.
  static double? amountIn(BuildContext context, double price,
      {required String currencyCode}) {
    final StorefrontCountry? storefront = _storefrontOfOwnCurrency(context);
    final SplashController splashController =
        Provider.of<SplashController>(context, listen: false);
    double? amount;

    if (storefront != null) {
      amount = storefront.currency == currencyCode ? price : null;
    } else {
      final double? ofThePlatform = splashController.usdCurrency?.exchangeRate;
      for (final CurrencyList currency
          in splashController.configModel?.currencyList ??
              const <CurrencyList>[]) {
        if (currency.code == currencyCode &&
            currency.exchangeRate != null &&
            ofThePlatform != null &&
            ofThePlatform > 0) {
          amount = price * currency.exchangeRate! / ofThePlatform;
        }
      }
    }

    return amount == null
        ? null
        : double.parse(
            amount.toStringAsFixed(StorefrontMoney.decimalsOf(currencyCode)));
  }

  static String convertPrice(BuildContext context, double? price,
      {double? discount, String? discountType}) {
    if (discount != null && discountType != null) {
      price = convertWithDiscount(context, price, discount, discountType);
    }

    return _priceOfOwnCurrency(context, price) ??
        _priceOfThePlatform(context, price);
  }

  /// The price written the way the platform has always written one: the currency the customer chose in the settings, at the rate of the
  /// server's currency list, with its mark on the side the config says. The money of the default storefront, and of every storefront while
  /// storefronts are off.
  static String _priceOfThePlatform(BuildContext context, double? price) {
    final splashController =
        Provider.of<SplashController>(context, listen: false);
    final isNewMode =
        false; // splashController.isNewPricingMode; (Temporarily disabled)
    if (isNewMode && price != null) {
      if (price > 100.0) {
        price = (price / 100.0).truncateToDouble();
      }
    }

    final configModel = splashController.configModel;
    if (configModel == null ||
        splashController.myCurrency == null ||
        splashController.usdCurrency == null) {
      return AmountInWords.figure(
          _beforeTheCurrencyIsKnown(splashController, price),
          language: AmountInWords.languageOf(context));
    }
    bool singleCurrency =
        false; // configModel.currencyModel == 'single_currency';
    bool inRight = configModel.currencySymbolPosition == 'right';

    try {
      final double finalPrice = singleCurrency
          ? price!
          : price! *
              splashController.myCurrency!.exchangeRate! *
              (1 / splashController.usdCurrency!.exchangeRate!);

      final String formattedPrice =
          _numberOfThePlatform(splashController, finalPrice);

      return StorefrontMoney.withMark(formattedPrice,
          mark: splashController.myCurrency!.symbol ?? '',
          onRight: inRight,
          language: AmountInWords.languageOf(context));
    } catch (e) {
      return price.toString();
    }
  }

  /// The decimals of [currencyCode] in the platform's money: the ones the server named for it, else those of the standard.
  static int _decimalsOfThePlatform(
          SplashController splashController, String currencyCode) =>
      StorefrontMoney.decimalsOf(currencyCode,
          named:
              splashController.configModel?.currencyDecimals.of(currencyCode));

  /// [amount], already in the currency the customer chose in the settings, with the decimals of that currency and a comma between thousands.
  static String _numberOfThePlatform(
      SplashController splashController, double? amount) {
    final String currencyCode = splashController.myCurrency?.code ?? '';

    return StorefrontMoney.formatWithoutSymbol(amount,
        currencyCode: currencyCode,
        decimals: _decimalsOfThePlatform(splashController, currencyCode));
  }

  /// [price] while the config, or the rates of its currencies, have not arrived: the number alone, because its mark is not known.
  static String _beforeTheCurrencyIsKnown(
          SplashController splashController, double? price) =>
      _numberOfThePlatform(splashController, price);

  /// How many decimals an amount the customer types may have: those of the currency whose mark [currencySymbolToShow] writes beside it.
  static int decimalsToType(BuildContext context) {
    final SplashController splashController =
        Provider.of<SplashController>(context, listen: false);
    final String? own = ownCurrencyCode(context);

    return own == null
        ? _decimalsOfThePlatform(
            splashController, splashController.myCurrency?.code ?? '')
        : StorefrontMoney.decimalsOf(own,
            named: _moneyNamedFor(splashController.configModel, own)?.decimals);
  }

  /// [amount], already in the money the app writes, as it is read in a sentence: with its mark, and at no rate.
  static String amountInWords(BuildContext context, double amount) =>
      AmountInWords.besideItsMark(
          AmountInWords.figure(amountToType(context, amount),
              language: AmountInWords.languageOf(context)),
          mark: currencySymbolToShow(context) ?? '',
          language: AmountInWords.languageOf(context)) ??
      '${amountToType(context, amount)} ${currencySymbolToShow(context) ?? ''}';

  /// [amount] as the digits of a box the customer types in: no mark and no comma, and an empty box while there is no amount.
  static String amountToType(BuildContext context, double? amount) =>
      amount?.toStringAsFixed(decimalsToType(context)) ?? '';

  /// An amount of an order, written in the currency the order was sold in when the order says it was sold on a storefront with its own currency
  /// (GCC-05, J-13.1): the amount as it is stored, with the decimals of that currency, whatever storefront the customer is on now and whatever
  /// currency they chose in the settings.
  ///
  /// An order of the default storefront keeps the platform's money, as every price of that storefront does, for a customer who is on it. For a
  /// customer who is on a storefront with its own currency the money of that storefront is not the order's, so the amounts are written in the
  /// currency the order records for them, and, when it records none the app can read, the way the platform writes an amount — which converts at
  /// the rate of the currency the customer chose, as it always has, rather than putting a number beside a currency it is not in.
  ///
  /// An order that names no storefront at all, and every build with storefronts off, is written by [convertPrice] exactly as it always was.
  static String convertOrderPrice(BuildContext context, double? price,
      {required OrderMarket? market}) {
    final String? currencyCode = market?.currencyToWrite();
    if (currencyCode != null) {
      return _priceIn(context, price, currencyCode: currencyCode);
    }

    if (!_notTheMoneyOfTheStorefront(context, market: market)) {
      return convertPrice(context, price);
    }

    final String? recorded = market?.currencyOfItsAmounts();

    return recorded != null
        ? _priceIn(context, price, currencyCode: recorded)
        : _priceOfThePlatform(context, price);
  }

  /// Whether the money of the storefront the customer is on is not the money the amounts of the order are in, while that storefront trades in
  /// its own currency: the order says it was sold on another storefront, or it records a rate that is not the one its amounts are stored at, so
  /// the app cannot read them as that storefront's money. Writing them in it would put a number beside a currency it is not in.
  static bool _notTheMoneyOfTheStorefront(BuildContext context,
      {required OrderMarket? market}) {
    final StorefrontCountry? storefront = _storefrontOfOwnCurrency(context);
    if (market == null || storefront == null) {
      return false;
    }

    final String? country = market.country;

    return (country != null && country != storefront.code) ||
        market.recordsAnotherRate();
  }

  /// What [quantity] pieces of [price] cost with their discount taken off, counted as the basket and the order count it: what is taken off is a
  /// whole number of coins, half a coin up, so a price on a product's page is the one that is charged.
  static double? convertWithDiscount(BuildContext context, double? price,
      double? discount, String? discountType,
      {int quantity = 1}) {
    if (price == null) return null;
    final double takenOff =
        calculation(price, discount ?? 0, discountType ?? '', quantity);

    return price * quantity - _inWholeCoins(context, takenOff);
  }

  /// [amount] in whole coins of the money it is charged in. Where the prices are kept in another money than the one they are written in, a stored
  /// figure is no number of coins and is left as it is.
  static double _inWholeCoins(BuildContext context, double amount) {
    final SplashController splashController =
        Provider.of<SplashController>(context, listen: false);
    final double? written = splashController.myCurrency?.exchangeRate;
    final double? kept = splashController.usdCurrency?.exchangeRate;
    final bool areKeptInTheMoneyWritten =
        _storefrontOfOwnCurrency(context) != null ||
            (written != null && written == kept);
    if (!areKeptInTheMoneyWritten) return amount;

    final num coins = pow(10, decimalsToType(context));

    // The least step of a double keeps 22.725, which is held as 22.72499…, a half and not less than one.
    return (amount * coins + 1e-7).roundToDouble() / coins;
  }

  static double calculation(
      double amount, double discount, String type, int quantity) {
    double calculatedAmount = 0;
    if (type == 'amount' || type == 'flat') {
      calculatedAmount = discount * quantity;
    } else if (type == 'percent' || type == 'percentage') {
      calculatedAmount = (discount / 100) * (amount * quantity);
    }
    return calculatedAmount;
  }

  static String percentageCalculation(BuildContext context, double? price,
      double? discount, String? discountType) {
    final configModel =
        Provider.of<SplashController>(context, listen: false).configModel;
    // A share is not a price: 15% has no need of the places a currency is written with.
    String share(String? written) =>
        '-${AmountInWords.percent((written ?? '0').contains('.') ? written!.replaceFirst(RegExp(r'\.?0+$'), '') : written ?? '0', language: AmountInWords.languageOf(context))}';
    if (configModel == null) {
      return share(discount?.toStringAsFixed(2));
    }
    return (discountType == 'percent' || discountType == 'percentage')
        ? share(discount?.toStringAsFixed(2))
        : '-${convertPrice(context, discount)}';
  }

  /// What [points] become in the wallet, at the rate the shop sent: how many points it asks for one unit of money.
  ///
  /// A storefront that trades in its own currency asks them for one unit of THAT currency, and its wallet is kept in it, so there is nothing
  /// to convert (E-49, J-427). Everywhere else the unit is the platform's, written through the exchange rate of the currency chosen in the
  /// settings, as it always was. A shop that has not said what a point is worth promises nothing.
  static double worthOfPoints(BuildContext context, double points,
      {required double? pointsPerUnit}) {
    if (pointsPerUnit == null || pointsPerUnit <= 0) {
      return 0;
    }

    final double unit = ownCurrencyCode(context) == null
        ? Provider.of<SplashController>(context, listen: false)
                .myCurrency
                ?.exchangeRate ??
            1
        : 1;

    return points / (pointsPerUnit / unit);
  }

  static String getUnitCurrency(BuildContext context, double? price) {
    final String? ownCurrencyPrice = _priceOfOwnCurrency(context, price);
    if (ownCurrencyPrice != null) {
      return ownCurrencyPrice;
    }

    final splashController =
        Provider.of<SplashController>(context, listen: false);
    final isNewMode =
        false; // splashController.isNewPricingMode; (Temporarily disabled)
    if (isNewMode && price != null) {
      if (price > 100.0) {
        price = (price / 100.0).truncateToDouble();
      }
    }

    final configModel = splashController.configModel;
    if (configModel == null || splashController.myCurrency == null) {
      return AmountInWords.figure(
          _beforeTheCurrencyIsKnown(splashController, price),
          language: AmountInWords.languageOf(context));
    }
    bool singleCurrency =
        false; // configModel.currencyModel == 'single_currency';
    bool inRight = configModel.currencySymbolPosition == 'right';

    return StorefrontMoney.withMark(
        _numberOfThePlatform(
            splashController, (singleCurrency ? price : price!)!),
        mark: splashController.myCurrency!.symbol ?? '',
        onRight: inRight,
        language: AmountInWords.languageOf(context));
  }

  /// The figure alone, as it is sent to the shop: the same in every language.
  static String convertPriceWithoutSymbol(BuildContext context, double? price,
      {double? discount, String? discountType}) {
    if (discount != null && discountType != null) {
      price = convertWithDiscount(context, price, discount, discountType);
    }
    final String? ownCurrencyPrice =
        _priceOfOwnCurrency(context, price, withSymbol: false);
    if (ownCurrencyPrice != null) {
      return ownCurrencyPrice;
    }

    final splashProvider =
        Provider.of<SplashController>(context, listen: false);
    final isNewMode =
        false; // splashProvider.isNewPricingMode; (Temporarily disabled)
    if (isNewMode && price != null) {
      if (price > 100.0) {
        price = (price / 100.0).truncateToDouble();
      }
    }

    final configModel = splashProvider.configModel;
    if (configModel == null ||
        splashProvider.myCurrency == null ||
        splashProvider.usdCurrency == null) {
      return _beforeTheCurrencyIsKnown(splashProvider, price);
    }

    return _numberOfThePlatform(
        splashProvider,
        price! *
            splashProvider.myCurrency!.exchangeRate! *
            (1 / splashProvider.usdCurrency!.exchangeRate!));
  }

  /// A count in short form: how many reviews a product has. An amount of money is never shortened.
  static String longToShortPrice(double amount,
      {bool withDecimalPoint = true}) {
    int decimalPoint = withDecimalPoint ? 2 : 0;

    if (amount.abs() >= 1e12) {
      return '${(amount / 1e12).toStringAsFixed(decimalPoint)}T';
    } else if (amount.abs() >= 1e9) {
      return '${(amount / 1e9).toStringAsFixed(decimalPoint)}B';
    } else if (amount.abs() >= 1e6) {
      return '${(amount / 1e6).toStringAsFixed(decimalPoint)}M';
    } else if (amount.abs() >= 1e3) {
      return '${(amount / 1e3).toStringAsFixed(decimalPoint)}K';
    } else {
      return amount.toStringAsFixed(decimalPoint);
    }
  }
}
