import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Whether this build carries a key for its maps. Without one the map is a grey field, so it is not shown.
abstract final class MapKey {
  static const MethodChannel _phone = MethodChannel('com.lavkoo.app/map');

  /// What stands where a key was never put in.
  static const String _placeholder = 'YOUR_MAP_KEY_HERE';

  static Future<bool>? _isThere;

  /// An iPhone does not tell; there the shop's word is enough, as ever.
  static Future<bool> isThere() => _isThere ??= _ask();

  static Future<bool> _ask() async {
    try {
      final String key =
          (await _phone.invokeMethod<String>('key') ?? '').trim();

      return key.isNotEmpty && key != _placeholder;
    } on MissingPluginException {
      return true;
    } on PlatformException {
      return true;
    }
  }

  @visibleForTesting
  static void askAgain() => _isThere = null;
}
