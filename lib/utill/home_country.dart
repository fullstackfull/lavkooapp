import 'package:flutter/foundation.dart';

/// The country this shop is a shop of. The server writes the same one in `config/home.php`.
///
/// It is what the app goes by where nothing else names a country: before the shop has answered for the first time, and always in a shop
/// that sells in its own country alone.
class HomeCountry {
  const HomeCountry({required this.code, required this.currency});

  static const HomeCountry ofThisShop =
      HomeCountry(code: 'SA', currency: 'SAR');

  /// Two letters, in capitals.
  final String code;

  /// The currency it trades in, by the three letters it is known by everywhere.
  final String currency;

  static HomeCountry _current = ofThisShop;

  static HomeCountry get current => _current;

  /// The tests are written for a shop of Saudi Arabia, whichever shop they run in: `test/flutter_test_config.dart`.
  @visibleForTesting
  static set current(HomeCountry country) => _current = country;
}
