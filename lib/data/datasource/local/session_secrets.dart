import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:syriapharmacy/utill/app_constants.dart';

/// What lets a request speak for somebody: the token of a signed-in customer and the secret of a guest ([AppConstants.secretKeys]).
///
/// They live in the phone's own secure store, the Android Keystore or the iOS Keychain, and not in the settings file. The secure store
/// answers later, and the app asks at once (the headers of a request, whether somebody is signed in), so both are read at the start
/// ([open]) and held in memory from then on.
///
/// Where the secure store does not work, on this phone or in a test that opens none, everything stays in the settings file, as it was
/// before: nobody is signed out by a phone that cannot keep a secret. The next start tries again.
class SessionSecrets {
  SessionSecrets(this._settings,
      {FlutterSecureStorage storage = _phoneStorage, Duration? patience})
      : _storage = storage,
        _patience = patience ?? const Duration(seconds: 4);

  /// The one keeper of these settings. Whoever holds the settings reaches the same one.
  factory SessionSecrets.of(SharedPreferences settings) =>
      _keepers[settings] ??= SessionSecrets(settings);

  static final Expando<SessionSecrets> _keepers = Expando<SessionSecrets>();

  static const FlutterSecureStorage _phoneStorage = FlutterSecureStorage(
    // Not carried to another phone, and there once the phone was unlocked since it was switched on: a push may start the app.
    iOptions: IOSOptions(
        accessibility: KeychainAccessibility.first_unlock_this_device),
  );

  final SharedPreferences _settings;
  final FlutterSecureStorage _storage;
  final Duration _patience;

  final Map<String, String?> _held = <String, String?>{};
  bool _works = false;

  /// What is written and taken away goes one after the other: a sign-out may follow a sign-in before the phone has answered.
  Future<void> _last = Future<void>.value();

  /// Says in the settings that the secure store holds [key] for THIS installation. The Keychain outlives an app that is removed, and what
  /// a former one left there signs nobody in.
  static String _markOf(String key) => 'kept_securely_$key';

  /// Whether the secrets are in the secure store, for whoever has to know. The app works either way.
  bool get isSecure => _works;

  /// Reads the secrets, and moves what an older release left in the settings file. To be waited for before the first request is built.
  Future<void> open() async {
    await _forgetThePassword();

    _works = true;
    for (final String key in AppConstants.secretKeys) {
      try {
        _held[key] = await _keptFor(key);
      } catch (error) {
        _works = false;
        if (kDebugMode) {
          debugPrint('[secrets] the secure store does not answer: '
              '${error.runtimeType}');
        }
      }
    }
    // A store that failed at one of them is not trusted with the others: from here on the settings file is read and written.
    if (!_works) {
      _held.removeWhere((String key, String? value) =>
          value == null || _settings.containsKey(key));
    }
  }

  Future<String?> _keptFor(String key) async {
    final String? old = _settings.getString(key);
    if (old != null) {
      await _keep(key, old);
      return old;
    }

    if (_settings.getBool(_markOf(key)) ?? false) {
      try {
        return await _storage.read(key: key).timeout(_patience);
      } catch (_) {
        return _storage.read(key: key).timeout(_patience);
      }
    }

    await _storage.delete(key: key).timeout(_patience);
    return null;
  }

  /// The settings file lets go of a secret only once the secure store has given the same one back.
  Future<void> _keep(String key, String secret) async {
    await _storage.write(key: key, value: secret).timeout(_patience);
    final String? kept = await _storage.read(key: key).timeout(_patience);
    if (kept != secret) throw StateError('not kept');

    await _settings.setBool(_markOf(key), true);
    await _settings.remove(key);
  }

  String? read(String key) =>
      _held.containsKey(key) ? _held[key] : _settings.getString(key);

  bool has(String key) => read(key) != null;

  /// Held at once, before anything is waited for. The answer comes when it is kept.
  Future<void> write(String key, String secret) {
    if (!_works) {
      _held.remove(key);
      return _settings.setString(key, secret);
    }

    _held[key] = secret;
    return _afterTheLast(() async {
      try {
        await _keep(key, secret);
      } catch (_) {
        _works = false;
        if (_held[key] == secret) await _settings.setString(key, secret);
      }
    });
  }

  /// Gone at once. What the secure store does not give up is not read again, for the settings no longer say that it is there.
  Future<void> remove(String key) {
    final Future<void> forgotten = Future.wait(<Future<bool>>[
      _settings.remove(key),
      if (_settings.containsKey(_markOf(key))) _settings.remove(_markOf(key)),
    ]);
    if (!_works) {
      _held.remove(key);
      return forgotten;
    }

    _held[key] = null;
    return _afterTheLast(() async {
      await forgotten;
      try {
        await _settings.remove(_markOf(key));
        await _storage.delete(key: key).timeout(_patience);
      } catch (_) {}
    });
  }

  Future<void> _afterTheLast(Future<void> Function() step) =>
      _last = _last.then((_) => step());

  /// "Remember me" kept the password beside the name. The name stays, the password goes, whatever the secure store says.
  Future<void> _forgetThePassword() async {
    await _settings.remove(AppConstants.userPassword);

    final String? remembered = _settings.getString(AppConstants.userLogData);
    if (remembered == null) return;
    try {
      final Map<String, dynamic> who =
          jsonDecode(remembered) as Map<String, dynamic>;
      if (!who.containsKey('password')) return;
      who.remove('password');
      await _settings.setString(AppConstants.userLogData, jsonEncode(who));
    } catch (_) {
      await _settings.remove(AppConstants.userLogData);
    }
  }
}
