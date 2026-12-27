import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// "Request to API call limit excited" and its like were read by Arabic customers when their network was away.
void main() {
  test('the sentences of a failed request are written in both languages', () {
    for (final language in ['ar', 'en']) {
      final words =
          jsonDecode(File('assets/language/$language.json').readAsStringSync())
              as Map;
      for (final key in [
        'no_internet_connection',
        'internal_server_error',
        'too_many_requests',
        'RETRY',
      ]) {
        expect(words[key], isA<String>(), reason: '$language: $key');
        expect(RegExp('[\u0600-\u06FF]').hasMatch(words[key] as String),
            language == 'ar',
            reason: '$language: $key');
      }
    }
  });
}
