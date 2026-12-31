import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:syriapharmacy/features/privacy/privacy_consent.dart';
import 'package:syriapharmacy/utill/app_constants.dart';

/// Where in its code the app broke, kept until the next start and told to the shop's own server.
///
/// Only while the shop asks for it, which the answer to the launch report says in [header], and only of a customer who may be measured. What is
/// kept is the kind of error and the places in the code: the words of an error may quote what somebody typed, so they are never read here.
class AppFaults {
  const AppFaults(this._settings);

  static const String header = 'x-app-faults';
  static const String wanted = 'wanted';

  static const int _mostKinds = 5;
  static const int _mostPlaces = 40;
  static const int _mostTimes = 1000;

  /// `#4      Cart.add (package:app/cart.dart:12:3)`, as Dart writes a step of the way.
  static final RegExp _step = RegExp(
      r'^#\d+\s+(.+ \((?:package:[\w./-]+|dart:[\w./-]+)(?::\d+){0,2}\))$');

  final SharedPreferences _settings;

  bool get _mayBeKept =>
      _read()['wanted'] == true && PrivacyConsent(_settings).mayMeasure;

  /// What the next report carries. Empty where nothing may be told.
  List<Map<String, Object?>> get pending =>
      _mayBeKept ? _faults() : const <Map<String, Object?>>[];

  Future<void> note(Object error, StackTrace stack) async {
    if (!_mayBeKept) return;
    final List<String> places = <String>[
      for (final String line in '$stack'.split('\n'))
        if (_step.firstMatch(line.trimRight()) case final RegExpMatch step)
          step.group(1)!,
    ].take(_mostPlaces).toList();
    if (places.isEmpty) return;

    final String kind =
        '${error.runtimeType}'.replaceAll(RegExp(r'[^\w$].*$'), '');
    final List<Map<String, Object?>> faults = _faults();
    final int known = faults.indexWhere((Map<String, Object?> fault) =>
        fault['error'] == kind &&
        (fault['trace']! as List<Object?>).first == places.first);
    if (known < 0 && faults.length >= _mostKinds) return;
    known < 0
        ? faults
            .add(<String, Object?>{'error': kind, 'times': 1, 'trace': places})
        : faults[known]['times'] =
            ((faults[known]['times']! as int) + 1).clamp(1, _mostTimes);
    await _write(isWanted: true, faults: faults);
  }

  /// What the shop said to the last report. What was told is forgotten, and what is not asked for any more as well.
  Future<void> hear(String? said) async {
    final bool isWanted = said == wanted;
    if (isWanted || _settings.containsKey(AppConstants.appFaults)) {
      await _write(isWanted: isWanted, faults: const <Map<String, Object?>>[]);
    }
  }

  Future<void> _write(
          {required bool isWanted,
          required List<Map<String, Object?>> faults}) =>
      isWanted
          ? _settings.setString(AppConstants.appFaults,
              jsonEncode(<String, Object>{'wanted': true, 'faults': faults}))
          : _settings.remove(AppConstants.appFaults);

  List<Map<String, Object?>> _faults() => <Map<String, Object?>>[
        for (final Object? fault
            in _read()['faults'] as List<Object?>? ?? const <Object?>[])
          Map<String, Object?>.of(fault! as Map<String, Object?>),
      ];

  Map<String, Object?> _read() {
    try {
      return jsonDecode(_settings.getString(AppConstants.appFaults) ?? '{}')
          as Map<String, Object?>;
    } on Object {
      return const <String, Object?>{};
    }
  }
}
