import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:syriapharmacy/features/media_guidance/media_guidance_widget.dart';
import 'package:syriapharmacy/features/media_guidance/media_specifications.dart';
import 'package:syriapharmacy/localization/app_localization.dart';

class _Read extends LocalizationsDelegate<AppLocalization> {
  const _Read(this.words);

  final AppLocalization words;

  @override
  bool isSupported(Locale locale) => true;

  @override
  Future<AppLocalization> load(Locale locale) =>
      SynchronousFuture<AppLocalization>(words);

  @override
  bool shouldReload(covariant LocalizationsDelegate<AppLocalization> old) =>
      false;
}

/// The line under an upload field comes from the server's own rules, so that the app never promises a size the server refuses.
void main() {
  final Map<String, dynamic> answer = jsonDecode(
          File('test/fixtures/media_specifications.json').readAsStringSync())
      as Map<String, dynamic>;

  late AppLocalization english;

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    english = AppLocalization(const Locale('en'));
    await english.load();
  });
  tearDown(MediaSpecifications.forget);

  Future<void> show(WidgetTester tester, Widget field) async {
    await tester.pumpWidget(MaterialApp(
      locale: const Locale('en'),
      supportedLocales: const <Locale>[Locale('en')],
      localizationsDelegates: <LocalizationsDelegate<dynamic>>[
        _Read(english),
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ],
      home: Scaffold(body: field),
    ));
    await tester.pumpAndSettle();
  }

  testWidgets(
      'the size, the shape, the formats and the weight are written once the server has said them',
      (WidgetTester tester) async {
    await show(tester,
        const MediaGuidanceWidget(of: 'product', otherwise: 'less than 1 MB'));
    expect(find.text('less than 1 MB'), findsOneWidget);

    MediaSpecifications.read(answer);
    await tester.pump();

    expect(find.text('less than 1 MB'), findsNothing);
    for (final String part in <String>['1200 × 1200', '1:1', 'WEBP', '2 MB']) {
      expect(find.textContaining(part), findsOneWidget, reason: part);
    }
  });

  testWidgets(
      'a file has no size in pixels, and a field the server does not know keeps its own words',
      (WidgetTester tester) async {
    MediaSpecifications.read(answer);
    await show(
        tester,
        const Column(children: <Widget>[
          MediaGuidanceWidget(of: 'vendor_document'),
          MediaGuidanceWidget(
              of: 'something_newer', otherwise: 'its own words'),
          MediaGuidanceWidget(of: 'something_newer'),
        ]));

    expect(find.textContaining('PDF'), findsOneWidget);
    expect(find.textContaining('pixels'), findsNothing);
    expect(find.text('its own words'), findsOneWidget);
  });

  test('an answer that is no table changes nothing', () {
    for (final Object? odd in <Object?>[
      null,
      '',
      <String>[],
      <String, dynamic>{'specifications': 3}
    ]) {
      MediaSpecifications.read(odd);
      expect(MediaSpecifications.table.value, isEmpty);
    }
  });

  test('every name a field asks for stands in the table of the server', () {
    final Set<String> known =
        (answer['specifications'] as Map<String, dynamic>).keys.toSet();
    final RegExp named =
        RegExp(r"(?:MediaGuidanceWidget\(\s*of:|media:|media =)\s*'([a-z_]+)'");
    final Set<String> asked = <String>{
      for (final FileSystemEntity file
          in Directory('lib').listSync(recursive: true))
        if (file is File && file.path.endsWith('.dart'))
          for (final RegExpMatch match
              in named.allMatches(file.readAsStringSync()))
            match.group(1)!,
    };

    expect(asked.length, greaterThanOrEqualTo(5));
    expect(asked.difference(known), isEmpty);
  });
}
