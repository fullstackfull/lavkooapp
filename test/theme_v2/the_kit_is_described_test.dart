import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// The design kit is there for whoever builds the next page: a part nobody can find is built a
/// second time.
void main() {
  const folders = ['lib/theme/experience', 'lib/common/page'];
  final part = RegExp(
      r'^(?:(?:abstract|sealed|final|base) )*class ([A-Z]\w*)(?:<[^>]*>)?\s+'
      r'extends (?:\w*Widget|PaneOutline|Decoration)\b',
      multiLine: true);

  final described = {
    for (final name in RegExp(r'`(\w+)')
        .allMatches(File('docs/design-system.md').readAsStringSync()))
      name[1]!
  };
  final parts = {
    for (final folder in folders)
      for (final file in Directory(folder).listSync().whereType<File>())
        for (final found in part.allMatches(file.readAsStringSync()))
          found[1]!: file.path
  };

  test('every part of the kit stands on the page that describes it', () {
    expect(parts.length, greaterThan(70));
    expect([
      for (final MapEntry(key: name, value: file) in parts.entries)
        if (!described.contains(name)) '$name in $file'
    ], isEmpty, reason: 'Give each a line in docs/design-system.md.');
  });

  test('the page names no test and no file that is not there', () {
    final page = File('docs/design-system.md').readAsStringSync();
    final tests = RegExp(r'`(?:test/theme_v2/)?(\w+_test)(?:\.dart)?`')
        .allMatches(page)
        .map((found) => found[1]!);

    expect(tests, isNotEmpty);
    expect([
      for (final name in tests)
        if (!File('test/theme_v2/$name.dart').existsSync()) name
    ], isEmpty);
  });
}
