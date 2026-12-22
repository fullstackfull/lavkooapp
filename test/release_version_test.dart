import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:syriapharmacy/features/splash/domain/models/config_model.dart';
import 'package:syriapharmacy/utill/app_constants.dart';
import 'package:syriapharmacy/utill/update_gate.dart';

/// Two things about the version the app reports, and the second one is new.
///
/// It is not below the floor the shop publishes: if it were, every build would be held at the update screen, and the shop's `link` is empty,
/// so the customer would have nowhere to go. AND it is the version pubspec.yaml declares: until 2026-12-17 it was not, and that gap is what
/// kept the app past its own gate -- pubspec said `3.0.6+48`, the app reported the template's `16.2.1`, and nothing here compared the two.
/// A reported version no build has is wrong in four places at once (the gate, `X-App-Version`, the shop's Monitoring, and the "Version" line
/// in More), so both halves are checked here. The reasons are written on `AppConstants.appVersion`.
void main() {
  /// What /api/v1/config published as `user_app_version_control` on 2026-11-11: 14.1 with the switch on, for both platforms. The platform's
  /// own installer seeds exactly this (`fullstackfull/lavkoo` `app/Traits/UpdateClass.php:292`), so it is the floor a fresh shop publishes.
  UserAppVersionControl liveFloor() => UserAppVersionControl(
        forAndroid: ForAndroid(status: 1, version: '14.1', link: ''),
        forIos: ForAndroid(status: 1, version: '14.1', link: ''),
      );

  /// The `version:` line of pubspec.yaml, as the version name and the build number it is written from.
  (String, int) declaredRelease() {
    final RegExp versionLine =
        RegExp(r'^version:\s*([0-9][^\s+]*)\+([0-9]+)\s*$', multiLine: true);
    final RegExpMatch? match =
        versionLine.firstMatch(File('pubspec.yaml').readAsStringSync());
    expect(match, isNotNull,
        reason: 'pubspec.yaml declares no `version: <name>+<build>` line');
    return (match!.group(1)!, int.parse(match.group(2)!));
  }

  test('the live floor does not hold back the version the app reports', () {
    for (final bool isIos in [false, true]) {
      expect(
        UpdateGate.isRequired(
          control: liveFloor(),
          isIos: isIos,
          installedVersion: AppConstants.appVersion,
        ),
        isFalse,
        reason: '${AppConstants.appVersion} is below the live floor of 14.1 '
            'on ${isIos ? 'iOS' : 'Android'}. Change the app version and the '
            "shop's floor together, as AppConstants.appVersion explains.",
      );
    }
  });

  test('the same floor still holds back a build numbered 3.0.6', () {
    // The control for the case above. If the gate had been disabled rather
    // than satisfied, BOTH builds would reach the shop and the case above
    // would prove nothing. 3.0.6 is what pubspec declared until 2026-12-17,
    // and it is still refused.
    expect(
      UpdateGate.isRequired(
        control: liveFloor(),
        isIos: false,
        installedVersion: '3.0.6',
      ),
      isTrue,
      reason: 'the gate no longer refuses a build below the published floor, '
          'so meeting the floor has turned into disabling the check',
    );
  });

  test('the version the app reports is the version it ships', () {
    // The drift this file did not watch for. A constant kept in step with
    // pubspec by hand is what hid the lock-out: the app reported a number no
    // build had, the comparison above passed on it, and the build a customer
    // actually ran was held at the update screen.
    final (String declared, _) = declaredRelease();

    expect(
      AppConstants.appVersion,
      declared,
      reason: 'AppConstants.appVersion is ${AppConstants.appVersion} and '
          'pubspec.yaml declares $declared. Whichever is wrong, the app '
          'reports a version it does not ship: to the update gate, to '
          "X-App-Version, to the shop's Monitoring and to the customer. "
          'Raise both together.',
    );
  });

  test('the build number only goes up', () {
    // A store rejects a build at or below one it already holds. 48 is the
    // highest this repository has ever declared; what Google Play and App
    // Store Connect actually hold is unread, which pubspec.yaml says.
    final (_, int build) = declaredRelease();

    expect(
      build,
      greaterThan(48),
      reason: 'the build number is at or below the highest this repository '
          'has declared, so a submission would be rejected before review',
    );
  });
}
