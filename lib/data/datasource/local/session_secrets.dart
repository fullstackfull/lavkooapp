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

  /// Says in the settings that the secure store has not answered at all in one start of the app.
  static const String _silence = 'secure_store_was_silent';

  /// Whether that is so for the second start in a row.
  bool _isSilentAgain = false;

  /// What the secure store failed to give, though the phone was open.
  final Set<String> _failed = <String>{};

  /// Whether the secrets are in the secure store, for whoever has to know. The app works either way.
  bool get isSecure => _works;

  /// What was written or taken away since the start: a late answer about it is an old one.
  final Set<String> _touched = <String>{};
  Future<void> _reading = Future<void>.value();

  /// Tells that the secure store has answered after the app had stopped waiting for it, and somebody is known who was not.
  Listenable get cameLate => _cameLate;
  final ValueNotifier<int> _cameLate = ValueNotifier<int>(0);

  /// Reads the secrets, and moves what an older release left in the settings file. To be waited for before the first request is built, and
  /// never longer than the one patience there is for all of them together. What comes later is taken when it comes.
  Future<void> open() async {
    await _forgetThePassword();

    _works = true;
    bool isEachRead = true;
    Future<void> read(String key) async {
      try {
        final String? kept = await _keptFor(key);
        if (!_touched.contains(key)) _held[key] = kept;
      } catch (error) {
        _works = isEachRead = false;
        if (await _isOpen()) _failed.add(key);
        if (kDebugMode) {
          debugPrint('[secrets] the secure store does not answer: '
              '${error.runtimeType}');
        }
      }
    }

    Future<void> readAll() async {
      await Future.wait(
          <Future<void>>[for (final key in AppConstants.secretKeys) read(key)]);
    }

    final Future<void> reading = _reading = readAll();
    try {
      await reading.timeout(_patience);
      await _settings.remove(_silence);
    } on TimeoutException {
      _works = false;
      _isSilentAgain = _settings.getBool(_silence) ?? false;
      await _settings.setBool(_silence, true);
      final Map<String, String?> known = <String, String?>{..._held};
      unawaited(reading.then((_) {
        _works = isEachRead;
        _isSilentAgain = false;
        unawaited(_settings.remove(_silence));
        if (!mapEquals(known, _held)) _cameLate.value++;
      }));
    }
    // A store that failed at one of them is not trusted with the others: from here on the settings file is read and written.
    if (!_works) {
      _held.removeWhere((String key, String? value) =>
          value == null || _settings.containsKey(key));
    }
  }

  /// Whether the secure store holds a secret it has not given yet.
  bool isAwaited(String key) =>
      !_held.containsKey(key) &&
      !_settings.containsKey(key) &&
      (_settings.getBool(_markOf(key)) ?? false);

  /// Whether it will not come any more: reading it failed, or the store has not answered since the start before this one. The mark stays,
  /// so a store that works again gives it back to whoever did not have to do without it meanwhile.
  bool isGivenUp(String key) =>
      isAwaited(key) && (_failed.contains(key) || _isSilentAgain);

  /// Until all of them have come, and no longer than the start waits for them.
  Future<void> theRest() => _reading.timeout(_patience, onTimeout: () {});

  Future<String?> _keptFor(String key) async {
    final String? old = _settings.getString(key);
    if (old != null) {
      if (!await _isKept(key, old)) throw StateError('not kept');
      if (_touched.contains(key)) return null;
      await _letGoOf(key);
      return old;
    }

    if (_settings.getBool(_markOf(key)) ?? false) {
      try {
        return await _storage.read(key: key);
      } catch (_) {
        return _storage.read(key: key);
      }
    }

    // An iPhone that is not open gives no settings either, and the mark may be there.
    if (await _isOpen()) await _storage.delete(key: key);
    return null;
  }

  /// False for an iPhone that was not unlocked since it was switched on.
  Future<bool> _isOpen() async =>
      await _storage.isCupertinoProtectedDataAvailable() != false;

  Future<bool> _isKept(String key, String secret) async {
    await _storage.write(key: key, value: secret);
    return await _storage.read(key: key) == secret;
  }

  /// The settings file lets go of a secret only once the secure store has given the same one back.
  Future<void> _letGoOf(String key) async {
    await _settings.setBool(_markOf(key), true);
    await _settings.remove(key);
  }

  String? read(String key) =>
      _held.containsKey(key) ? _held[key] : _settings.getString(key);

  bool has(String key) => read(key) != null;

  /// Held at once, before anything is waited for. The answer comes when it is kept.
  Future<void> write(String key, String secret) {
    _touched.add(key);
    if (!_works) {
      _held.remove(key);
      return _settings.setString(key, secret);
    }

    _held[key] = secret;
    return _afterTheLast(() async {
      try {
        if (!await _isKept(key, secret).timeout(_patience)) {
          throw StateError('not kept');
        }
        await _letGoOf(key);
      } catch (_) {
        _works = false;
        if (_held[key] == secret) await _settings.setString(key, secret);
      }
    });
  }

  /// Gone at once. What the secure store does not give up is not read again, for the settings no longer say that it is there.
  Future<void> remove(String key) {
    _touched.add(key);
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
