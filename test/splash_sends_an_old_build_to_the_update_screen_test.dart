import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:syriapharmacy/utill/app_constants.dart';
import 'package:syriapharmacy/utill/update_gate.dart';
import 'package:syriapharmacy/features/splash/domain/models/config_model.dart';

/// J-17.1 and J-17.2: the SPLASH SCREEN'S USE of the update rule, which `update_gate_test.dart` does not cover.
///
/// That file pins the rule -- given a minimum and an installed version, is an update required -- and it is thorough. What it cannot say
/// is that the app asks the question, asks it of the right version, and asks it FIRST. The criterion is about the order: a build below
/// the published minimum is sent to the update screen *before maintenance and before login*, because a customer whose build cannot read
/// the answers must not be handed a session, a maintenance screen or a dashboard built from answers it will misread.
///
/// The decision sits inside `_route()`, in a callback that reads three providers off a global context and routes with a static helper.
/// A widget test of it would have to stand up the whole app and then assert on a navigation that the helper performs; what it would
/// actually prove is that the harness works. So this is a reading of the source, and it is a reading of the two things source can
/// settle and runtime cannot easily: WHICH function decides, and IN WHAT ORDER the branches are tried.
///
/// `splash_screen.dart` holds TWO routing chains -- one for the first config load and one for a reload -- and the criterion has to hold
/// in both, so each is found and read rather than the first one being taken for the file.
void main() {
  final List<String> splash =
      File('lib/features/splash/screens/splash_screen.dart').readAsLinesSync();

  /// Every line that opens a branch of a routing chain, with its number.
  List<int> linesMatching(RegExp pattern) => <int>[
        for (int index = 0; index < splash.length; index++)
          if (pattern.hasMatch(splash[index])) index,
      ];

  group('the splash screen asks the update gate, and asks it first', () {
    test('every move to the update screen is made because the gate said so',
        () {
      final List<int> moves =
          linesMatching(RegExp(r'RouterHelper\.getUpdateRoute\('));

      expect(moves, isNotEmpty,
          reason:
              'nothing in the splash screen moves a build to the update screen any more');

      for (final int move in moves) {
        final int openedAt = splash
            .sublist(0, move)
            .lastIndexWhere((String line) => line.contains('if ('));

        expect(openedAt, isNonNegative,
            reason:
                'line ${move + 1} moves to the update screen under no condition at all');
        expect(splash[openedAt], contains('_updateIsRequired('),
            reason:
                'line ${move + 1} moves to the update screen on a condition that is not the gate: ${splash[openedAt].trim()}');
      }
    });

    test(
        'the gate is the first branch: before maintenance, and before a session is handed out',
        () {
      final List<int> asks = linesMatching(RegExp(r'if \(_updateIsRequired\('));

      expect(asks.length, 2,
          reason:
              'the file has two routing chains; each must open with the gate');

      for (final int ask in asks) {
        final List<String> rest = splash.sublist(ask + 1);
        final int maintenance = rest.indexWhere(
            (String line) => line.contains('maintenanceStatus == 1'));
        final int login =
            rest.indexWhere((String line) => line.contains('.isLoggedIn()'));

        expect(maintenance, isNonNegative,
            reason:
                'the chain at line ${ask + 1} has no maintenance branch after the gate');
        expect(login, isNonNegative,
            reason:
                'the chain at line ${ask + 1} has no login branch after the gate');
        expect(maintenance, lessThan(login),
            reason:
                'maintenance is decided before a session is handed out, and both after the gate');
      }

      // And nothing above the first chain routes anywhere: a branch inserted before the gate is the regression.
      final int firstRoute =
          linesMatching(RegExp(r'RouterHelper\.get\w+Route\(')).first;
      expect(
        firstRoute,
        greaterThan(asks.first),
        reason:
            'something routes at line ${firstRoute + 1}, before the update gate is asked at line ${asks.first + 1}',
      );
    });

    test('the gate is asked about THIS build, on THIS platform', () {
      final String source = splash.join('\n');
      final RegExpMatch? call =
          RegExp(r'UpdateGate\.isRequired\(([^;]*)\)', dotAll: true)
              .firstMatch(source);

      expect(call, isNotNull,
          reason: 'the splash screen no longer calls the gate');
      expect(
          call!.group(1), contains('installedVersion: AppConstants.appVersion'),
          reason:
              'the gate must be asked about the installed build, not about a number written in the screen');
      expect(call.group(1), contains('isIos: Platform.isIOS'),
          reason:
              'the platform must be the device\'s: the shop publishes a minimum per platform');
    });

    test('the screen compares no version of its own', () {
      final String source = splash.join('\n');

      expect(source, isNot(contains('appVersion >')),
          reason: 'the comparison belongs in the gate');
      expect(source, isNot(contains('appVersion <')),
          reason: 'the comparison belongs in the gate');
      expect(RegExp(r'\.version\s*[<>]').hasMatch(source), isFalse,
          reason: 'the comparison belongs in the gate');
    });
  });

  /// The other half of J-17.2, asked of the rule the screen uses rather than of the rule in the abstract: with the switch off, with no
  /// row for the platform, or with a blank minimum, the screen's own call answers no.
  group(
      'what the screen asks the gate, for the states that must not force an update',
      () {
    bool heldBack(UserAppVersionControl? control) => UpdateGate.isRequired(
          control: control,
          isIos: false,
          installedVersion: AppConstants.appVersion,
        );

    test(
        'a published minimum above this build holds it back, which is the control',
        () {
      expect(
          heldBack(UserAppVersionControl(
              forAndroid: ForAndroid(status: 1, version: '999.0.0', link: ''))),
          isTrue);
    });

    test('the switch off holds nothing back, whatever the minimum says', () {
      expect(
          heldBack(UserAppVersionControl(
              forAndroid: ForAndroid(status: 0, version: '999.0.0', link: ''))),
          isFalse);
      expect(
          heldBack(UserAppVersionControl(
              forAndroid:
                  ForAndroid(status: null, version: '999.0.0', link: ''))),
          isFalse);
    });

    test('a blank or absent minimum holds nothing back', () {
      expect(
          heldBack(UserAppVersionControl(
              forAndroid: ForAndroid(status: 1, version: '', link: ''))),
          isFalse);
      expect(
          heldBack(UserAppVersionControl(
              forAndroid: ForAndroid(status: 1, version: null, link: ''))),
          isFalse);
      expect(heldBack(UserAppVersionControl(forAndroid: null)), isFalse);
      expect(heldBack(null), isFalse,
          reason: 'a shop that published nothing holds nobody back');
    });

    test('the installed version the screen passes is a version at all', () {
      expect(RegExp(r'^\d+(\.\d+)*$').hasMatch(AppConstants.appVersion), isTrue,
          reason:
              'AppConstants.appVersion is ${AppConstants.appVersion}, which the gate cannot compare');
    });
  });
}
