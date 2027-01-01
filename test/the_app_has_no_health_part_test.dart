import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// The owner had the health part taken out on 2026-12-31: its trackers, calculators, reminders and news. The app writes no reading of a
/// person's body, and carries none of the pictures and tables of it.
void main() {
  test('neither its pages nor what they drew with is in the app', () {
    for (final String gone in <String>[
      'lib/features/health',
      'assets/images/health',
      'assets/json',
      'assets/music',
    ]) {
      expect(Directory(gone).existsSync(), isFalse, reason: gone);
    }
    expect(File('pubspec.yaml').readAsStringSync(),
        isNot(contains('images/health')));
  });

  test('no word of its pages is left in a language', () {
    for (final FileSystemEntity file
        in Directory('assets/language').listSync()) {
      final String words = (file as File).readAsStringSync();
      for (final String word in <String>[
        'bloodPressure',
        'bloodSugar',
        'pregnancyTracker',
        'medicationReminder'
      ]) {
        expect(words, isNot(contains('"$word"')), reason: file.path);
      }
    }
  });

  test('the phone is asked for no alarm of a medicine', () {
    expect(
        File('android/app/src/main/AndroidManifest.xml').readAsStringSync(),
        allOf(isNot(contains('RECEIVE_BOOT_COMPLETED')),
            isNot(contains('ScheduledNotification'))));
  });
}
