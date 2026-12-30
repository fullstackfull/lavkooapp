import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// What stands under `kDebugMode` is not in the app a customer has. The push that tells of a blocked account stood there: the account was
/// left on the telephone of a developer, and nowhere else.
void main() {
  test('what the app does is not written under kDebugMode', () {
    final List<String> found = <String>[];

    for (final File file in Directory('lib')
        .listSync(recursive: true)
        .whereType<File>()
        .where((File file) => file.path.endsWith('.dart'))) {
      final String code = file.readAsStringSync();
      for (final RegExpMatch opening
          in RegExp(r'if \(kDebugMode\) \{').allMatches(code)) {
        final String block = _blockFrom(code, opening.end);
        if (RegExp(r'Provider\.of<|RouterHelper\.|\bawait ').hasMatch(block)) {
          found.add(
              '${file.path}:${'\n'.allMatches(code.substring(0, opening.start)).length + 1}');
        }
      }
    }

    expect(found, isEmpty);
  });
}

String _blockFrom(String code, int start) {
  int open = 1;
  int at = start;
  while (open > 0 && at < code.length) {
    if (code[at] == '{') open++;
    if (code[at] == '}') open--;
    at++;
  }

  return code.substring(start, at);
}
