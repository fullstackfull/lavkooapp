import 'dart:collection';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/date_symbols.dart';
import 'package:intl/intl.dart';
import 'package:syriapharmacy/features/storefront/storefront_scope.dart';
import 'package:syriapharmacy/utill/home_country.dart';

/// What the months are called in Arabic. Iraq and the countries of the Levant write one set of names, the Gulf and Egypt another, and the
/// language alone cannot say which. The country says it: the one whose shop the customer is in, which is the shop's own country while it
/// sells in no other. The server goes by the same rule (`NamesOfTheMonths` there).
///
/// Every date of the app and every calendar of Flutter's is written with the one set of Arabic names that `intl` holds, so they are changed
/// there and nowhere else. Each name asks for the country when it is written: a customer who goes to another country's shop reads the months
/// of that one from then on.
abstract final class NamesOfTheMonths {
  static const Set<String> _countriesOfTheLevant = <String>{
    'IQ',
    'SY',
    'LB',
    'JO',
    'PS',
  };

  static const List<String> _ofTheLevant = <String>[
    'كانون الثاني',
    'شباط',
    'آذار',
    'نيسان',
    'أيار',
    'حزيران',
    'تموز',
    'آب',
    'أيلول',
    'تشرين الأول',
    'تشرين الثاني',
    'كانون الأول',
  ];

  /// The words of Flutter's own widgets, in the place of `GlobalMaterialLocalizations.delegate`: that one puts Flutter's names of the
  /// months into `intl` as it loads, so they are changed after it.
  static const LocalizationsDelegate<MaterialLocalizations> delegate =
      _WordsOfFlutter();

  static bool get _areThoseOfTheLevant => _countriesOfTheLevant
      .contains(StorefrontScope.current ?? HomeCountry.current.code);

  static void _nameThem() {
    // `intl` keeps the names it used last until it is asked for another language, and Flutter may have replaced those since.
    DateFormat.MMMM('en').format(DateTime(2000));

    final DateSymbols arabic = DateFormat.MMMM('ar').dateSymbols;
    if (arabic.MONTHS is _Names) {
      return;
    }

    final List<String> initials = <String>[
      for (final String name in _ofTheLevant) name.substring(0, 1),
    ];
    arabic
      ..MONTHS = _Names(arabic.MONTHS, _ofTheLevant)
      ..STANDALONEMONTHS = _Names(arabic.STANDALONEMONTHS, _ofTheLevant)
      ..SHORTMONTHS = _Names(arabic.SHORTMONTHS, _ofTheLevant)
      ..STANDALONESHORTMONTHS =
          _Names(arabic.STANDALONESHORTMONTHS, _ofTheLevant)
      ..NARROWMONTHS = _Names(arabic.NARROWMONTHS, initials)
      ..STANDALONENARROWMONTHS =
          _Names(arabic.STANDALONENARROWMONTHS, initials);
  }
}

/// Twelve names: those of the country the app is in at the moment one of them is read.
class _Names extends UnmodifiableListView<String> {
  _Names(super.elsewhere, this._inTheLevant);

  final List<String> _inTheLevant;

  @override
  String operator [](int index) => NamesOfTheMonths._areThoseOfTheLevant
      ? _inTheLevant[index]
      : super[index];
}

class _WordsOfFlutter extends LocalizationsDelegate<MaterialLocalizations> {
  const _WordsOfFlutter();

  static const LocalizationsDelegate<MaterialLocalizations> _flutters =
      GlobalMaterialLocalizations.delegate;

  @override
  bool isSupported(Locale locale) => _flutters.isSupported(locale);

  @override
  Future<MaterialLocalizations> load(Locale locale) {
    final Future<MaterialLocalizations> words = _flutters.load(locale);
    NamesOfTheMonths._nameThem();

    return words;
  }

  @override
  bool shouldReload(_WordsOfFlutter old) => false;
}
