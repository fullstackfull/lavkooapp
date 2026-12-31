import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:syriapharmacy/data/services/app_faults.dart';
import 'package:syriapharmacy/features/privacy/privacy_consent.dart';

void main() {
  final StackTrace way = StackTrace.fromString('''
#0      Cart.add (package:app/cart.dart:12:3)
#1      Cart.fill.<anonymous closure> (package:app/cart.dart:30:5)
<asynchronous suspension>
#2      _rootRun (dart:async/zone.dart:1399:13)
#3      sara@example.com said so
''');

  late SharedPreferences settings;
  late AppFaults faults;

  Future<void> phone({bool? agreed}) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    settings = await SharedPreferences.getInstance();
    faults = AppFaults(settings);
    await PrivacyConsent(settings).hear(const <String, Object>{'ask': true});
    if (agreed != null) await PrivacyConsent(settings).say(yes: agreed);
  }

  test('nothing is kept before the shop asks and the customer agreed',
      () async {
    await phone(agreed: true);
    await faults.note(StateError('x'), way);
    expect(settings.containsKey('app_faults'), isFalse);

    for (final bool? agreed in <bool?>[null, false]) {
      await phone(agreed: agreed);
      await faults.hear(AppFaults.wanted);
      await faults.note(StateError('x'), way);
      expect(faults.pending, isEmpty);
    }
  });

  test('the places in the code are kept, and no word of the error', () async {
    await phone(agreed: true);
    await faults.hear(AppFaults.wanted);
    await faults.note(StateError('sara@example.com could not pay'), way);
    await faults.note(StateError('another'), way);

    expect(faults.pending, <Map<String, Object?>>[
      <String, Object?>{
        'error': 'StateError',
        'times': 2,
        'trace': <String>[
          'Cart.add (package:app/cart.dart:12:3)',
          'Cart.fill.<anonymous closure> (package:app/cart.dart:30:5)',
          '_rootRun (dart:async/zone.dart:1399:13)',
        ],
      },
    ]);
    expect(
        jsonEncode(settings.getString('app_faults')), isNot(contains('sara')));
  });

  test('a report that arrived empties it, and a shop that stops asking ends it',
      () async {
    await phone(agreed: true);
    await faults.hear(AppFaults.wanted);
    for (int i = 0; i < 9; i++) {
      await faults.note(StateError('x'),
          StackTrace.fromString('#0      f$i (package:app/a.dart:1:1)'));
    }
    expect(faults.pending, hasLength(5));

    await faults.hear(AppFaults.wanted);
    expect(faults.pending, isEmpty);
    await faults.note(StateError('x'), way);
    await PrivacyConsent(settings).say(yes: false);
    expect(faults.pending, isEmpty, reason: 'a no holds for what waits too');

    await faults.hear(null);
    expect(settings.containsKey('app_faults'), isFalse);
  });
}
