import 'package:shared_preferences/shared_preferences.dart';
import 'package:syriapharmacy/features/storefront/storefront_cache_key.dart';

typedef KeptAnswer = ({String body, DateTime since});

/// Where the client keeps the answers it may show again, for the next minutes and for a phone without a connection.
abstract interface class KeptAnswers {
  Future<KeptAnswer?> of(String key);

  Future<void> keep(String key, String body, {required DateTime since});

  Future<void> forgetAll();

  Future<void> forgetStorefront(String code);
}

/// How much of them the phone holds.
abstract final class KeptAnswersLimit {
  /// One that is older says nothing a shopper could still trust, connection or not.
  static const Duration age = Duration(days: 14);

  /// Of one answer, and of all together, in letters.
  static const int one = 1024 * 1024;
  static const int all = 8 * one;
}

/// Among the settings of the app, which are read whole at every start: where a build without the database keeps them, and where those of
/// earlier versions still lie.
class KeptAmongTheSettings implements KeptAnswers {
  const KeptAmongTheSettings(this.settings);

  final SharedPreferences settings;

  static const String _before = 'api_cache_';
  static const String _time = '_time';

  @override
  Future<KeptAnswer?> of(String key) async {
    final String? body = settings.getString('$_before$key');
    final int? time = settings.getInt('$_before$key$_time');
    if (body == null || time == null) return null;

    return (body: body, since: DateTime.fromMillisecondsSinceEpoch(time));
  }

  @override
  Future<void> keep(String key, String body, {required DateTime since}) async {
    settings.setString('$_before$key', body);
    settings.setInt('$_before$key$_time', since.millisecondsSinceEpoch);
  }

  @override
  Future<void> forgetAll() async => _forget((_) => true);

  /// The answers of every other storefront, and of a build made before storefronts were on, are left where they are.
  @override
  Future<void> forgetStorefront(String code) async =>
      _forget((String key) => StorefrontCacheKey.isScopedTo(
          key.endsWith(_time)
              ? key.substring(0, key.length - _time.length)
              : key,
          storefrontCode: code));

  void _forget(bool Function(String key) isMeant) {
    for (final String key in settings.getKeys().toList()) {
      if (key.startsWith(_before) && isMeant(key)) settings.remove(key);
    }
  }
}
