import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import '../tool/start_weight.dart';

void main() {
  test(
      'a phone carries and waits for no more than it may before the first page',
      () {
    expect(overTheLimit(startWeight(), readLimits()), isEmpty,
        reason: 'dart run tool/start_weight.dart says how the limits are set');
  });

  test('a heavier picture, another wait and another package are each found',
      () {
    final Directory app = Directory.systemTemp.createTempSync('start');
    addTearDown(() => app.deleteSync(recursive: true));
    void write(String file, String text) => File('${app.path}/$file')
      ..createSync(recursive: true)
      ..writeAsStringSync(text);
    const String pubspec =
        'dependencies:\n  flutter:\n    sdk: flutter\n  # a word\n\n  dio: 1.0.0\n\nflutter:\n  assets:\n    - assets/images/\n  fonts:\n        - asset: assets/a.ttf\n';
    write('pubspec.yaml', pubspec);
    write('assets/images/a.png', 'a' * 2048);
    write('assets/a.ttf', 'a' * 1024);
    write('lib/main.dart',
        'Future<void> main() async {\n  // never await\n  await di.init();\n  runApp(App());\n  await later();\n}\n');
    write('lib/di_container.dart',
        'Future<void> init() async {\n  await open();\n}\n');

    final Map<String, int> now = startWeight(root: app.path);
    expect(now, <String, int>{
      'assets_kb': 3,
      'waits_before_the_first_page': 2,
      'packages': 2,
    });
    expect(overTheLimit(now, now), isEmpty);

    write('assets/images/b.png', 'b' * 1024);
    write('lib/di_container.dart',
        'Future<void> init() async {\n  await open();\n  await ask();\n}\n');
    write('pubspec.yaml',
        pubspec.replaceFirst('  dio: 1.0.0\n', '  dio: 1.0.0\n  big: any\n'));
    expect(overTheLimit(startWeight(root: app.path), now), hasLength(3));
  });
}
