import 'dart:convert';

import 'package:flutter/services.dart';

/// Draws a test with the letters of the app. The square ones a test has are wider than any of them, so a row can be too long in a test and
/// fit on every phone.
Future<void> readTheAppsLetters() async {
  final List<dynamic> families =
      json.decode(await rootBundle.loadString('FontManifest.json'))
          as List<dynamic>;
  for (final Map<String, dynamic> family
      in families.cast<Map<String, dynamic>>()) {
    final FontLoader letters = FontLoader(family['family'] as String);
    for (final Map<String, dynamic> font
        in (family['fonts'] as List<dynamic>).cast<Map<String, dynamic>>()) {
      letters.addFont(rootBundle.load(font['asset'] as String));
    }
    await letters.load();
  }
}
