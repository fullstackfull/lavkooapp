import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:syriapharmacy/data/datasource/local/session_secrets.dart';
import 'package:syriapharmacy/data/datasource/remote/dio/dio_client.dart';
import 'package:syriapharmacy/data/datasource/remote/dio/logging_interceptor.dart';
import 'package:syriapharmacy/features/auth/domain/models/user_log_data.dart';
import 'package:syriapharmacy/features/auth/domain/repositories/auth_repository.dart';
import 'package:syriapharmacy/utill/app_constants.dart';

/// The Keystore or the Keychain of a phone, which may be broken in one of the ways phones are.
class _Phone extends FlutterSecureStorage {
  final Map<String, String> kept = <String, String>{};
  bool refusesToWrite = false;
  bool refusesToRead = false;
  bool refusesToDelete = false;
  bool keepsSomethingElse = false;
  bool neverAnswers = false;

  Future<T> _answer<T>(bool refuses, T Function() what) async {
    if (neverAnswers) await Future<void>.delayed(const Duration(seconds: 2));
    if (refuses) throw PlatformException(code: 'KeyStoreException');
    return what();
  }

  @override
  Future<String?> read(
          {required String key,
          AppleOptions? iOptions,
          AndroidOptions? aOptions,
          LinuxOptions? lOptions,
          WebOptions? webOptions,
          AppleOptions? mOptions,
          WindowsOptions? wOptions}) =>
      _answer(refusesToRead, () => kept[key]);

  @override
  Future<void> write(
          {required String key,
          required String? value,
          AppleOptions? iOptions,
          AndroidOptions? aOptions,
          LinuxOptions? lOptions,
          WebOptions? webOptions,
          AppleOptions? mOptions,
          WindowsOptions? wOptions}) =>
      _answer(refusesToWrite,
          () => kept[key] = keepsSomethingElse ? 'something else' : value!);

  @override
  Future<void> delete(
          {required String key,
          AppleOptions? iOptions,
          AndroidOptions? aOptions,
          LinuxOptions? lOptions,
          WebOptions? webOptions,
          AppleOptions? mOptions,
          WindowsOptions? wOptions}) =>
      _answer(refusesToDelete, () => kept.remove(key));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const String token = 'pass-of-a-customer';
  const String secret = 'secret-of-a-guest';
  late SharedPreferences settings;
  late _Phone phone;

  Future<void> settingsWith(Map<String, Object> values) async {
    SharedPreferences.setMockInitialValues(values);
    settings = await SharedPreferences.getInstance();
  }

  Future<SessionSecrets> start() async {
    final SessionSecrets secrets = SessionSecrets(settings,
        storage: phone, patience: const Duration(milliseconds: 60));
    await secrets.open();
    return secrets;
  }

  /// Whether any file of settings holds [words], under whatever name.
  bool isReadable(String words) => settings
      .getKeys()
      .any((String key) => '${settings.get(key)}'.contains(words));

  setUp(() async {
    phone = _Phone();
    await settingsWith(<String, Object>{});
  });

  group('the first start after the update', () {
    test('moves the token and the guest, and nobody is signed out', () async {
      await settingsWith(<String, Object>{
        AppConstants.userLoginToken: token,
        AppConstants.guestSecret: secret,
      });

      final SessionSecrets secrets = await start();

      expect(secrets.read(AppConstants.userLoginToken), token);
      expect(secrets.read(AppConstants.guestSecret), secret);
      expect(phone.kept.values, containsAll(<String>[token, secret]));
      expect(isReadable(token) || isReadable(secret), isFalse);

      expect((await start()).read(AppConstants.userLoginToken), token,
          reason: 'and the start after it finds them where they are now');
    });

    test('keeps the old one while the new one was not given back', () async {
      for (final void Function(_Phone) breaks in <void Function(_Phone)>[
        (_Phone it) => it.refusesToWrite = true,
        (_Phone it) => it.refusesToRead = true,
        (_Phone it) => it.keepsSomethingElse = true,
        (_Phone it) => it.neverAnswers = true,
      ]) {
        phone = _Phone();
        breaks(phone);
        await settingsWith(
            <String, Object>{AppConstants.userLoginToken: token});

        final SessionSecrets secrets = await start();

        expect(secrets.read(AppConstants.userLoginToken), token);
        expect(settings.getString(AppConstants.userLoginToken), token);
        expect(secrets.isSecure, isFalse);
      }
    });

    test('leaves the password nowhere and the name where it was', () async {
      await settingsWith(<String, Object>{
        AppConstants.userLogData: jsonEncode(<String, String?>{
          'country_code': '+963',
          'phone_number': '+963944000000',
          'password': 'Open-Sesame-1',
          'email': null,
        }),
        AppConstants.userPassword: 'Open-Sesame-1',
      });

      await start();

      expect(isReadable('Open-Sesame-1'), isFalse);
      expect(phone.kept.values, isNot(contains(contains('Open-Sesame-1'))));
      expect(
          UserLogData.fromJson(
                  jsonDecode(settings.getString(AppConstants.userLogData)!))
              .phoneNumber,
          '+963944000000');
    });

    test('leaves the password nowhere on a phone that keeps no secrets',
        () async {
      phone.refusesToWrite = phone.refusesToDelete = true;
      await settingsWith(<String, Object>{
        AppConstants.userLogData: '{"email":"a@b.test","password":"Open-1"}',
      });
      await start();
      expect(isReadable('Open-1'), isFalse);

      await settingsWith(<String, Object>{
        AppConstants.userLogData: 'not to be read, password Open-1',
      });
      await start();
      expect(isReadable('Open-1'), isFalse);
    });
  });

  group('from then on', () {
    test('a sign-in is there at once and is written into no file', () async {
      final SessionSecrets secrets = await start();

      final Future<void> kept =
          secrets.write(AppConstants.userLoginToken, token);
      expect(secrets.read(AppConstants.userLoginToken), token);
      await kept;

      expect(isReadable(token), isFalse);
      expect((await start()).read(AppConstants.userLoginToken), token);
    });

    test('a sign-out is over at once, however soon it follows', () async {
      final SessionSecrets secrets = await start();

      final Future<void> kept =
          secrets.write(AppConstants.userLoginToken, token);
      final Future<void> gone = secrets.remove(AppConstants.userLoginToken);
      expect(secrets.has(AppConstants.userLoginToken), isFalse);
      await Future.wait(<Future<void>>[kept, gone]);

      expect(phone.kept, isEmpty);
      expect((await start()).has(AppConstants.userLoginToken), isFalse);
    });

    test('a sign-out is over even where the phone does not let go', () async {
      final SessionSecrets secrets = await start();
      await secrets.write(AppConstants.userLoginToken, token);

      phone.refusesToDelete = true;
      await secrets.remove(AppConstants.userLoginToken);

      expect((await start()).has(AppConstants.userLoginToken), isFalse);
      phone.refusesToDelete = false;
      expect((await start()).has(AppConstants.userLoginToken), isFalse);
      expect(phone.kept, isEmpty);
    });

    test('the app works on a phone whose secure store broke', () async {
      final SessionSecrets secrets = await start();
      phone.refusesToWrite = true;

      await secrets.write(AppConstants.userLoginToken, token);
      expect(secrets.read(AppConstants.userLoginToken), token);
      expect((await start()).read(AppConstants.userLoginToken), token);

      phone.refusesToWrite = false;
      expect((await start()).read(AppConstants.userLoginToken), token);
      expect(isReadable(token), isFalse, reason: 'it is moved once it can be');
    });

    test('a store that does not answer once signs nobody out for good',
        () async {
      await (await start()).write(AppConstants.userLoginToken, token);

      phone.refusesToRead = true;
      await start();
      phone.refusesToRead = false;

      expect((await start()).read(AppConstants.userLoginToken), token);
    });

    test('what an app that was removed left in the phone signs nobody in',
        () async {
      phone.kept[AppConstants.userLoginToken] = token;

      expect((await start()).has(AppConstants.userLoginToken), isFalse);
      expect(phone.kept, isEmpty);
    });
  });

  test('the requests and the sign-in ask the same keeper', () async {
    final Map<String, String> kept = <String, String>{};
    FlutterSecureStorage.setMockInitialValues(kept);
    await settingsWith(<String, Object>{
      AppConstants.userLoginToken: token,
      AppConstants.guestSecret: secret,
    });
    await SessionSecrets.of(settings).open();

    final DioClient client = DioClient('https://shop.test', Dio(),
        loggingInterceptor: LoggingInterceptor(), sharedPreferences: settings);
    final AuthRepository account =
        AuthRepository(dioClient: client, sharedPreferences: settings);

    expect(client.dio!.options.headers['Authorization'], 'Bearer $token');
    expect(client.guestHeaders, <String, String>{
      AppConstants.guestProofHeader: secret,
    });
    expect(account.isLoggedIn(), isTrue);

    await settings.setString(
        AppConstants.signedOutAt, DateTime.utc(2026).toIso8601String());
    await account.saveUserToken('the-next-pass');
    expect(settings.get(AppConstants.signedOutAt), isNull,
        reason: 'somebody is here again, and may hear of offers');
    expect(account.getUserToken(), 'the-next-pass');
    expect(kept[AppConstants.userLoginToken], 'the-next-pass');
    expect(isReadable('the-next-pass') || isReadable(token), isFalse);
  });

  test('a backup of an Android phone leaves the settings and the secrets out',
      () {
    final String manifest =
        File('android/app/src/main/AndroidManifest.xml').readAsStringSync();
    expect(manifest, contains('android:allowBackup="false"'));
    expect(manifest,
        contains('android:dataExtractionRules="@xml/data_extraction_rules"'));

    final String rules =
        File('android/app/src/main/res/xml/data_extraction_rules.xml')
            .readAsStringSync();
    for (final String way in <String>['cloud-backup', 'device-transfer']) {
      final String part =
          rules.substring(rules.indexOf('<$way'), rules.indexOf('</$way>'));
      expect(part, contains('<exclude domain="sharedpref" path="." />'));
      expect(part, isNot(contains('<include')));
    }
  });
}
