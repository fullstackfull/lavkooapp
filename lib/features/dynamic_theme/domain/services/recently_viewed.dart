import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:syriapharmacy/features/storefront/storefront_scope.dart';

/// The products opened on this phone, the last of them first, each storefront's by itself.
///
/// They are kept here and nowhere else: the server is only asked what the products are, and signing
/// out forgets them.
abstract final class RecentlyViewed {
  static const int most = 24;
  static const String _key = 'theme_recently_viewed';

  static final ValueNotifier<int> _changes = ValueNotifier(0);

  /// Tells that another product was opened, or that all of them are forgotten.
  static Listenable get changes => _changes;

  static String get _here => '$_key::${StorefrontScope.current ?? ''}';

  static Future<List<int>> ids() async =>
      _read(await SharedPreferences.getInstance());

  static List<int> _read(SharedPreferences kept) => [
        for (final id in kept.getStringList(_here) ?? const <String>[])
          if (int.tryParse(id) case final id?) id,
      ];

  static Future<void> add(int id) async {
    final kept = await SharedPreferences.getInstance();
    final before = _read(kept);
    if (before.firstOrNull == id) return;

    await kept.setStringList(_here, [
      for (final id in {id, ...before}.take(most)) '$id',
    ]);
    _changes.value++;
  }

  static Future<void> forget() async {
    final kept = await SharedPreferences.getInstance();
    for (final key in kept.getKeys().where((key) => key.startsWith(_key))) {
      await kept.remove(key);
    }
    _changes.value++;
  }
}
