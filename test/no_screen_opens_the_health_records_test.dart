import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// The health centre keeps its records on the phone for whoever holds it, with no word of which customer they are of. So
/// no screen leads to it, and one may only once each record is kept for one customer.
void main() {
  Iterable<File> dartFilesOf(String folder) => Directory(folder)
      .listSync(recursive: true)
      .whereType<File>()
      .where((file) => file.path.endsWith('.dart'));

  bool isOfTheHealthCentre(File file) =>
      file.path.replaceAll(r'\', '/').contains('lib/features/health/');

  final RegExp screen = RegExp(
    r'^class (\w+) extends State(?:ful|less)Widget',
    multiLine: true,
  );

  final Set<String> screens = {
    for (final file in dartFilesOf('lib/features/health'))
      for (final found in screen.allMatches(file.readAsStringSync()))
        if (!found[1]!.startsWith('_')) found[1]!,
  };

  List<String> openedIn(String code) => [
        for (final name in screens)
          if (RegExp('\\b$name\\b').hasMatch(code)) name,
      ];

  test('the health centre has its screens, and a line that opens one is seen',
      () {
    expect(screens, contains('HealthHomeScreen'));
    expect(screens, contains('BloodPressureScreen'));
    expect(openedIn('builder: (_) => const HealthHomeScreen(),'),
        ['HealthHomeScreen']);
  });

  test('no screen outside the health centre opens one of its screens', () {
    final List<String> found = [
      for (final file in dartFilesOf('lib'))
        if (!isOfTheHealthCentre(file))
          for (final name in openedIn(file.readAsStringSync()))
            '${file.path}: $name',
    ];

    expect(found, isEmpty, reason: found.join('\n'));
  });

  test('its stored records name no customer yet, which is why it stays shut',
      () {
    final String tables =
        File('lib/features/health/data/health_database_helper.dart')
            .readAsStringSync();

    expect(tables, contains('health_records_history'));
    expect(tables, isNot(contains('customer')),
        reason:
            'The records are kept for one customer now: read the two tests above again.');
  });

  test('an address is looked up on the platform\'s own server alone', () {
    final RegExp lookup = RegExp(
      r'nominatim|maps\.googleapis\.com|places\.googleapis\.com|photon\.komoot',
      caseSensitive: false,
    );
    final List<String> found = [
      for (final file in dartFilesOf('lib'))
        if (lookup.hasMatch(file.readAsStringSync())) file.path,
    ];

    expect(found, isEmpty, reason: found.join('\n'));
  });
}
