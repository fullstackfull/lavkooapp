import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:syriapharmacy/data/datasource/remote/dio/dio_client.dart';
import 'package:syriapharmacy/data/services/app_faults.dart';
import 'package:syriapharmacy/utill/app_constants.dart';

/// The app's side of the Monitoring panel's crash-free rate.
///
/// A crash produces no request — the server cannot tell it from a quiet evening — so the app
/// reports the one thing only it knows: that it launched, and whether the previous run died.
/// Counters, and no device ids or user ids ever leave the phone. Where in the code it broke goes
/// with them only while the shop asks for it, and as [AppFaults] says.
///
/// The mechanics are deliberately dumb. An uncaught error increments a persisted counter (writing
/// a network call from inside a dying process is how a crash reporter causes a second crash); the
/// NEXT launch sends `{sessions: 1, crashes: N}` and clears the counter only after the server's
/// 204. Every path swallows its own failures — monitoring must never be the reason the app
/// misbehaves.
class AppHealthReporter {
  const AppHealthReporter._();

  /// A ceiling on the pending counter: one broken run can throw thousands of errors, and "it
  /// crashed a lot" is fully said by a small number.
  static const int _maxPending = 50;

  /// Install the uncaught-error hook. Call once, before runApp.
  ///
  /// Only [PlatformDispatcher.onError] counts: genuinely uncaught errors, the ones that end a
  /// session. What [FlutterError.onError] hears is noted and not counted: a widget that could not
  /// be drawn is a fault and no crash, and in a store build nothing else says that it is missing.
  static void install() {
    final drawn = FlutterError.onError;
    FlutterError.onError = (details) {
      final stack = details.stack;
      if (stack != null) _note(details.exception, stack);
      drawn?.call(details);
    };

    final previous = PlatformDispatcher.instance.onError;

    PlatformDispatcher.instance.onError = (error, stack) {
      _recordCrash();
      _note(error, stack);
      return previous?.call(error, stack) ?? false;
    };
  }

  /// Report one launch, plus whatever the previous run left behind. Fire-and-forget.
  static Future<void> reportLaunch(DioClient dioClient) async {
    try {
      final preferences = await SharedPreferences.getInstance();
      final pendingCrashes =
          preferences.getInt(AppConstants.pendingCrashCount) ?? 0;

      final faults = AppFaults(preferences);
      final told = faults.pending;
      final response = await dioClient.post(AppConstants.appHealthUri, data: {
        'platform': Platform.isIOS ? 'ios' : 'android',
        'app_version': AppConstants.appVersion,
        'sessions': 1,
        'crashes': pendingCrashes,
        'anrs': 0,
        if (told.isNotEmpty) 'faults': told,
      });

      // Cleared only after the 204: a report that never arrived stays owed, not forgotten.
      if (pendingCrashes > 0 && (response.statusCode ?? 0) < 400) {
        await preferences.remove(AppConstants.pendingCrashCount);
      }
      if ((response.statusCode ?? 0) == 204) {
        await faults.hear(response.headers.value(AppFaults.header));
      }
    } catch (error) {
      if (kDebugMode) debugPrint('[health] launch report failed: $error');
    }
  }

  static Future<void> _note(Object error, StackTrace stack) async {
    try {
      await AppFaults(await SharedPreferences.getInstance()).note(error, stack);
    } catch (_) {}
  }

  static Future<void> _recordCrash() async {
    try {
      final preferences = await SharedPreferences.getInstance();
      final pending = preferences.getInt(AppConstants.pendingCrashCount) ?? 0;
      if (pending >= _maxPending) return;
      await preferences.setInt(AppConstants.pendingCrashCount, pending + 1);
    } catch (_) {}
  }
}
