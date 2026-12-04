import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:syriapharmacy/features/storefront/controllers/storefront_controller.dart';
import 'package:syriapharmacy/features/storefront/domain/models/storefront_country.dart';
import 'package:syriapharmacy/features/storefront/domain/services/storefront_service_interface.dart';
import 'package:syriapharmacy/features/storefront/storefront_change_notifier.dart';
import 'package:syriapharmacy/features/storefront/storefront_choice.dart';
import 'package:syriapharmacy/features/storefront/storefront_switcher.dart';
import 'package:syriapharmacy/features/storefront/stored_storefronts.dart';
import 'package:syriapharmacy/utill/app_constants.dart';

/// What the server is asked for after a choice, written into the log of the test so the order of everything the switch does is one list.
class _RecordingService implements StorefrontServiceInterface {
  _RecordingService(this._log, this._preferences);

  final List<String> _log;
  final SharedPreferences _preferences;

  @override
  Future<bool> refreshStorefronts() async {
    _log.add(
        'server asked, choice then ${_preferences.getString(AppConstants.storefrontCountry)}');
    return false;
  }
}

class _RecordingNotifier extends StorefrontChangeNotifier {
  _RecordingNotifier(this._log)
      : super(
          clearHttpCache: (String code) {},
          clearLocalCache: (String code) async {},
          isSignedIn: () => false,
          enabled: true,
        );

  final List<String> _log;

  @override
  Future<void> storefrontChanged({
    required StorefrontCountry previous,
    required StorefrontCountry current,
  }) async {
    _log.add('listeners told ${previous.code} -> ${current.code}');
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late List<String> log;
  late SharedPreferences preferences;

  /// [languageStep] wires the two language seams, with [reading] as the language the customer is on. Left out, the switcher is built
  /// without them, which is what every case above this group measures and what the five other construction sites in the suite do.
  Future<StorefrontSwitcher> switcher({
    bool enabled = true,
    Map<String, Object> stored = const <String, Object>{},
    List<StorefrontCountry>? listed,
    bool languageStep = false,
    String? reading,
  }) async {
    SharedPreferences.setMockInitialValues(stored);
    preferences = await SharedPreferences.getInstance();
    if (listed != null) {
      await StoredStorefronts(preferences).save(listed);
    }

    return StorefrontSwitcher(
      storefrontController: StorefrontController(
        storefrontServiceInterface: _RecordingService(log, preferences),
        storefrontChoice: StorefrontChoice(preferences, enabled: enabled),
      ),
      applyHeaders: () => log.add(
          'headers rebuilt, choice then ${preferences.getString(AppConstants.storefrontCountry)}'),
      changeNotifier: _RecordingNotifier(log),
      theLanguageTheyAreReading: languageStep ? () => reading : null,
      moveTheLanguageTo: languageStep
          ? (Locale language) async => log.add(
              'language moved to ${language.languageCode}_${language.countryCode}')
          : null,
    );
  }

  setUp(() => log = <String>[]);

  test(
      'saves the choice, asks the server, rebuilds the headers, then tells the listeners, in that order',
      () async {
    final StorefrontSwitcher subject = await switcher();

    final StorefrontSwitch result =
        await subject.switchTo(StorefrontCountry.unitedArabEmirates);

    expect(result, StorefrontSwitch.switched);
    expect(log, <String>[
      'server asked, choice then AE',
      'headers rebuilt, choice then AE',
      'listeners told SA -> AE',
    ]);
    expect(preferences.getString(AppConstants.storefrontCountry), 'AE');
  });

  test('tells the listeners which storefront the customer came from', () async {
    final StorefrontSwitcher subject = await switcher(stored: <String, Object>{
      AppConstants.storefrontCountry: 'KW',
    });

    await subject.switchTo(StorefrontCountry.qatar);

    expect(log.last, 'listeners told KW -> QA');
  });

  test('does nothing when the customer chose the storefront they were on',
      () async {
    final StorefrontSwitcher subject = await switcher(stored: <String, Object>{
      AppConstants.storefrontCountry: 'AE',
    });

    final StorefrontSwitch result =
        await subject.switchTo(StorefrontCountry.unitedArabEmirates);

    expect(result, StorefrontSwitch.unchanged);
    expect(log, isEmpty);
  });

  test(
      'nothing chosen yet is the Saudi storefront, so choosing it does nothing',
      () async {
    final StorefrontSwitcher subject = await switcher();

    expect(await subject.switchTo(StorefrontCountry.saudiArabia),
        StorefrontSwitch.unchanged);
    expect(log, isEmpty);
  });

  test(
      'does nothing, and says so, when the choice cannot be saved, which is every choice while storefronts are off',
      () async {
    final StorefrontSwitcher subject = await switcher(enabled: false);

    final StorefrontSwitch result =
        await subject.switchTo(StorefrontCountry.unitedArabEmirates);

    expect(result, StorefrontSwitch.failed);
    expect(log, isEmpty);
    expect(preferences.containsKey(AppConstants.storefrontCountry), isFalse);
  });

  group('following the list the server answers with (J-01)', () {
    test(
        'moves a customer whose storefront the server no longer lists to the default one, the way a choice moves them',
        () async {
      final StorefrontSwitcher subject = await switcher(
        stored: <String, Object>{AppConstants.storefrontCountry: 'KW'},
        listed: <StorefrontCountry>[
          StorefrontCountry.saudiArabia,
          StorefrontCountry.unitedArabEmirates,
        ],
      );

      final StorefrontSwitch result = await subject.followTheServersList();

      expect(result, StorefrontSwitch.switched);
      expect(log, <String>[
        'server asked, choice then KW',
        'server asked, choice then SA',
        'headers rebuilt, choice then SA',
        'listeners told KW -> SA',
      ]);
      expect(preferences.getString(AppConstants.storefrontCountry), 'SA');
    });

    test('leaves a customer on a storefront the server still lists', () async {
      final StorefrontSwitcher subject = await switcher(
        stored: <String, Object>{AppConstants.storefrontCountry: 'AE'},
        listed: <StorefrontCountry>[
          StorefrontCountry.saudiArabia,
          StorefrontCountry.unitedArabEmirates,
        ],
      );

      final StorefrontSwitch result = await subject.followTheServersList();

      expect(result, StorefrontSwitch.unchanged);
      expect(log, <String>['server asked, choice then AE']);
      expect(preferences.getString(AppConstants.storefrontCountry), 'AE');
    });

    test('a storefront the server lists as browse-only is still a storefront the customer may stay on',
        () async {
      final StorefrontSwitcher subject = await switcher(
        stored: <String, Object>{AppConstants.storefrontCountry: 'KW'},
        listed: <StorefrontCountry>[
          StorefrontCountry.saudiArabia,
          StorefrontCountry.kuwait,
        ],
      );

      expect(await subject.followTheServersList(), StorefrontSwitch.unchanged);
      expect(preferences.getString(AppConstants.storefrontCountry), 'KW');
    });

    test('does nothing before the server has answered once, because there is then nothing to judge by',
        () async {
      final StorefrontSwitcher subject = await switcher(
        stored: <String, Object>{AppConstants.storefrontCountry: 'KW'},
      );

      final StorefrontSwitch result = await subject.followTheServersList();

      expect(result, StorefrontSwitch.unchanged);
      expect(log, <String>['server asked, choice then KW']);
      expect(preferences.getString(AppConstants.storefrontCountry), 'KW');
    });

    test('a customer on the default storefront stays on it even when the list leaves it out',
        () async {
      final StorefrontSwitcher subject = await switcher(
        listed: <StorefrontCountry>[
          StorefrontCountry.unitedArabEmirates,
          StorefrontCountry.kuwait,
        ],
      );

      final StorefrontSwitch result = await subject.followTheServersList();

      expect(result, StorefrontSwitch.unchanged);
      expect(log, <String>['server asked, choice then null']);
      expect(preferences.containsKey(AppConstants.storefrontCountry), isFalse);
    });

    test('does nothing, and asks nothing, while storefronts are off', () async {
      final StorefrontSwitcher subject = await switcher(
        enabled: false,
        stored: <String, Object>{AppConstants.storefrontCountry: 'KW'},
        listed: <StorefrontCountry>[StorefrontCountry.saudiArabia],
      );

      final StorefrontSwitch result = await subject.followTheServersList();

      expect(result, StorefrontSwitch.unchanged);
      expect(log, isEmpty);
      expect(preferences.getString(AppConstants.storefrontCountry), 'KW');
    });
  });

  group('a storefront the server redirects (J-08)', () {
    StorefrontCountry kuwaitStoppedAs(String mode, {String? redirectTo}) =>
        StorefrontCountry(
          code: 'KW',
          path: '/kw',
          currency: 'KWD',
          stopMode: mode,
          redirectTo: redirectTo,
        );

    test('moves its customer to the storefront it names, as a choice does',
        () async {
      final StorefrontSwitcher subject = await switcher(
        stored: <String, Object>{AppConstants.storefrontCountry: 'KW'},
        listed: <StorefrontCountry>[
          StorefrontCountry.saudiArabia,
          kuwaitStoppedAs(StorefrontCountry.redirectMode, redirectTo: 'SA'),
        ],
      );

      final StorefrontSwitch result = await subject.followTheServersList();

      expect(result, StorefrontSwitch.switched);
      expect(log, <String>[
        'server asked, choice then KW',
        'server asked, choice then SA',
        'headers rebuilt, choice then SA',
        'listeners told KW -> SA',
      ]);
      expect(preferences.getString(AppConstants.storefrontCountry), 'SA');
    });

    test('moves the customer of any other storefront to the one it names',
        () async {
      final StorefrontSwitcher subject = await switcher(
        stored: <String, Object>{AppConstants.storefrontCountry: 'KW'},
        listed: <StorefrontCountry>[
          StorefrontCountry.saudiArabia,
          StorefrontCountry.unitedArabEmirates,
          kuwaitStoppedAs(StorefrontCountry.redirectMode, redirectTo: 'AE'),
        ],
      );

      expect(await subject.followTheServersList(), StorefrontSwitch.switched);
      expect(preferences.getString(AppConstants.storefrontCountry), 'AE');
    });

    test('keeps the customer of a storefront stopped in any other mode',
        () async {
      for (final String mode in <String>[
        StorefrontCountry.browseOnlyMode,
        StorefrontCountry.maintenanceMode,
      ]) {
        final StorefrontSwitcher subject = await switcher(
          stored: <String, Object>{AppConstants.storefrontCountry: 'KW'},
          listed: <StorefrontCountry>[
            StorefrontCountry.saudiArabia,
            kuwaitStoppedAs(mode, redirectTo: 'SA'),
          ],
        );

        expect(await subject.followTheServersList(), StorefrontSwitch.unchanged,
            reason: mode);
        expect(preferences.getString(AppConstants.storefrontCountry), 'KW',
            reason: mode);
      }
    });

    test('keeps the customer when the storefront it names is not listed',
        () async {
      final StorefrontSwitcher subject = await switcher(
        stored: <String, Object>{AppConstants.storefrontCountry: 'KW'},
        listed: <StorefrontCountry>[
          StorefrontCountry.saudiArabia,
          kuwaitStoppedAs(StorefrontCountry.redirectMode, redirectTo: 'OM'),
        ],
      );

      expect(await subject.followTheServersList(), StorefrontSwitch.unchanged);
      expect(preferences.getString(AppConstants.storefrontCountry), 'KW');
    });

    test('keeps the customer when the storefront it names is redirected too',
        () async {
      final StorefrontSwitcher subject = await switcher(
        stored: <String, Object>{AppConstants.storefrontCountry: 'KW'},
        listed: <StorefrontCountry>[
          StorefrontCountry.saudiArabia,
          StorefrontCountry(
            code: 'AE',
            path: '/ae',
            currency: 'AED',
            stopMode: StorefrontCountry.redirectMode,
            redirectTo: 'KW',
          ),
          kuwaitStoppedAs(StorefrontCountry.redirectMode, redirectTo: 'AE'),
        ],
      );

      expect(await subject.followTheServersList(), StorefrontSwitch.unchanged);
      expect(preferences.getString(AppConstants.storefrontCountry), 'KW');
    });

    test('keeps the customer when the server sends no destination', () async {
      final StorefrontSwitcher subject = await switcher(
        stored: <String, Object>{AppConstants.storefrontCountry: 'KW'},
        listed: <StorefrontCountry>[
          StorefrontCountry.saudiArabia,
          kuwaitStoppedAs(StorefrontCountry.redirectMode),
        ],
      );

      expect(await subject.followTheServersList(), StorefrontSwitch.unchanged);
      expect(preferences.getString(AppConstants.storefrontCountry), 'KW');
    });

    test('does nothing while storefronts are off', () async {
      final StorefrontSwitcher subject = await switcher(
        enabled: false,
        stored: <String, Object>{AppConstants.storefrontCountry: 'KW'},
        listed: <StorefrontCountry>[
          StorefrontCountry.saudiArabia,
          kuwaitStoppedAs(StorefrontCountry.redirectMode, redirectTo: 'SA'),
        ],
      );

      expect(await subject.followTheServersList(), StorefrontSwitch.unchanged);
      expect(log, isEmpty);
    });
  });

  /// I1-16, the half that was missing: `MarketLanguageChoice` has answered which language a market leaves the customer on since round 10,
  /// and until 2026-12-04 nothing in `lib/` or `test/` called it -- so a customer reading Arabic who switched to a market that presents
  /// only English stayed on a language that market does not present. The caller is here, in the one place both a customer's own choice and
  /// the server's list pass through, and it adds the one question the choice object cannot answer: whether this build ships the language.
  group('the language the market leaves the customer on (I1-16)', () {
    StorefrontCountry kuwaitPresenting(List<String> languages,
            {String? defaultLanguage}) =>
        StorefrontCountry(
          code: 'KW',
          path: '/kw',
          currency: 'KWD',
          languages: languages,
          defaultLanguage: defaultLanguage,
        );

    test(
        'moves them to the market\'s language, after the headers and BEFORE the listeners are told',
        () async {
      final StorefrontSwitcher subject =
          await switcher(languageStep: true, reading: 'en');

      final StorefrontSwitch result = await subject
          .switchTo(kuwaitPresenting(<String>['ar'], defaultLanguage: 'ar'));

      expect(result, StorefrontSwitch.switched);
      // The order is the point: `storefrontChanged` refetches what the old market held, and a refetch that went out before the language
      // moved would come back in the language the customer is leaving and be thrown away again.
      expect(log, <String>[
        'server asked, choice then KW',
        'headers rebuilt, choice then KW',
        'language moved to ar_SA',
        'listeners told SA -> KW',
      ]);
    });

    test(
        'and the locale it moves to carries a country code, which the device store dereferences',
        () async {
      final StorefrontSwitcher subject =
          await switcher(languageStep: true, reading: 'ar');

      await subject
          .switchTo(kuwaitPresenting(<String>['en'], defaultLanguage: 'en'));

      // `LocalizationController._saveLanguage` writes `locale.countryCode!`, so a locale built without one crashes the switch rather
      // than moving the language. The pair is the one `AppConstants.languages` carries for that language, which is what the language
      // sheet builds too.
      expect(log.last, 'listeners told SA -> KW');
      expect(log, contains('language moved to en_US'));
    });

    test('keeps the language they are reading where the new market presents it',
        () async {
      final StorefrontSwitcher subject =
          await switcher(languageStep: true, reading: 'ar');

      await subject.switchTo(
          kuwaitPresenting(<String>['ar', 'en'], defaultLanguage: 'en'));

      expect(log, isNot(contains(startsWith('language moved'))),
          reason:
              'keeping it means changing nothing: a customer reading a language the market presents is not moved to its default');
    });

    test(
        'moves nobody to a language this build ships no strings for, which the market cannot know',
        () async {
      final StorefrontSwitcher subject =
          await switcher(languageStep: true, reading: 'en');

      await subject.switchTo(
          kuwaitPresenting(<String>['tr'], defaultLanguage: 'tr'));

      // The market presents Turkish and the customer reads a language it does not present, so the choice object answers 'tr' -- and
      // this build has no Turkish strings, so moving them would leave them reading the KEYS. `AppConstants.languages` is the whole
      // answer, and it holds Arabic and English.
      expect(log, isNot(contains(startsWith('language moved'))));
      expect(log.last, 'listeners told SA -> KW',
          reason: 'the switch itself still happens: an untranslatable language is not a failed switch');
    });

    test(
        'moves nobody for a market that presents no list, which is every market today',
        () async {
      final StorefrontSwitcher subject =
          await switcher(languageStep: true, reading: 'en');

      await subject.switchTo(StorefrontCountry.kuwait);

      expect(log, isNot(contains(startsWith('language moved'))),
          reason:
              'the server answers no per-market languages yet, so the whole step is dormant in the build that ships');
    });

    test('moves nobody when the switch itself changed nothing', () async {
      final StorefrontSwitcher subject = await switcher(
        languageStep: true,
        reading: 'en',
        stored: <String, Object>{AppConstants.storefrontCountry: 'KW'},
      );

      final StorefrontSwitch result = await subject
          .switchTo(kuwaitPresenting(<String>['ar'], defaultLanguage: 'ar'));

      expect(result, StorefrontSwitch.unchanged);
      expect(log, isEmpty);
    });

    test('a caller that wires no language step switches exactly as before',
        () async {
      final StorefrontSwitcher subject = await switcher();

      await subject
          .switchTo(kuwaitPresenting(<String>['ar'], defaultLanguage: 'ar'));

      expect(log, <String>[
        'server asked, choice then KW',
        'headers rebuilt, choice then KW',
        'listeners told SA -> KW',
      ]);
    });

    test(
        'but a wired step whose reader answers nothing is NOT the same as no step',
        () async {
      final StorefrontSwitcher subject =
          await switcher(languageStep: true, reading: null);

      await subject.switchTo(
          kuwaitPresenting(<String>['ar', 'en'], defaultLanguage: 'en'));

      // With no language to keep, the market's own default is the only answer there is -- so a caller that defaulted this seam to null
      // would move every customer on every switch. That is why the switcher skips the step when the seam is absent instead.
      expect(log, contains('language moved to en_US'));
    });

    // The step is SKIPPED when either seam is missing, which is right -- a default reader would move a customer the caller never
    // offered to move -- and it also means the app's one construction site can leave the step out and nothing anywhere goes red.
    // So that site is read. A structural pin, the convention this repository already uses for `main.dart`
    // (`storefront_cache_inventory_test` reads it the same way), and it says only that the two seams are passed: what they then do
    // is every case above. What is NOT reachable from here is `LocalizationController.setLanguage` itself, which needs `Get.context`
    // for the auth and theme controllers of the tree.
    test('the app\'s one construction site wires both seams', () {
      final String main = File('lib/main.dart').readAsStringSync();

      expect(
          RegExp(r'return StorefrontSwitcher\([\s\S]*?'
                  r'theLanguageTheyAreReading: \(\) =>\s*localization\.locale\.languageCode,[\s\S]*?'
                  r'moveTheLanguageTo: localization\.setLanguage,')
              .hasMatch(main),
          isTrue,
          reason:
              'both seams, or the switcher skips the step and every case above goes on passing over a caller that asks nothing');
      expect(
          RegExp(r'final LocalizationController localization =\s*'
                  r'Provider\.of<LocalizationController>\(context, listen: false\);')
              .hasMatch(main),
          isTrue,
          reason:
              'the controller of the TREE and not the locator\'s: setLanguage reaches into the tree for the auth and theme '
              'controllers, so the instance the screens are built on is the only one that can do it');
    });

    test(
        'the server\'s own list moves the language too, because both paths go through one funnel',
        () async {
      final StorefrontSwitcher subject = await switcher(
        languageStep: true,
        reading: 'en',
        stored: <String, Object>{AppConstants.storefrontCountry: 'KW'},
        // Kuwait is not in the list, so the customer is moved to the market the answer names its default -- and that market presents
        // only Arabic. A customer moved by the shop rather than by their own choice is the case this half exists for: nobody chose to
        // leave a market that presents the language they were reading.
        listed: <StorefrontCountry>[
          const StorefrontCountry(
            code: 'SA',
            path: '/sa',
            currency: 'SAR',
            isDefault: true,
            languages: <String>['ar'],
            defaultLanguage: 'ar',
          ),
        ],
      );

      expect(await subject.followTheServersList(), StorefrontSwitch.switched);
      expect(log, contains('language moved to ar_SA'));
    });
  });
}
