import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:syriapharmacy/data/datasource/remote/dio/dio_client.dart';
import 'package:syriapharmacy/data/datasource/remote/dio/logging_interceptor.dart';
import 'package:syriapharmacy/data/local/cache_response.dart';
import 'package:syriapharmacy/features/dynamic_theme/domain/models/theme_schema.dart';
import 'package:syriapharmacy/features/dynamic_theme/domain/repositories/dynamic_theme_repository.dart';
import 'package:syriapharmacy/features/dynamic_theme/engine/capability_registry.dart';
import 'package:syriapharmacy/features/dynamic_theme/engine/section_renderer_registry.dart';
import 'package:syriapharmacy/features/dynamic_theme/engine/theme_engine.dart';
import 'package:syriapharmacy/utill/app_constants.dart';

class _RecordingAdapter implements HttpClientAdapter {
  final List<RequestOptions> sent = <RequestOptions>[];

  Map<String, dynamic> answer = <String, dynamic>{};

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    sent.add(options);

    return ResponseBody.fromString(
      jsonEncode(answer),
      200,
      headers: <String, List<String>>{
        Headers.contentTypeHeader: <String>[Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

/// J-06.5 and J-06.6: the request says what this build can draw, and the build draws the app's payload and only that.
///
/// Both sat on a reading. J-06.5's own evidence said the registry test "runs in no CI job", so the one assertion the criterion
/// rested on had no result anywhere; J-06.6's said there was no app test with per-platform payloads at all.
///
/// What is at stake is a blank home screen. The server decides what to send by asking this build what it can draw -- not by
/// comparing version numbers, which is a guess about what a binary contains -- so if the question stops being asked, or is asked
/// with a list that does not match the renderers that are registered, the server either sends a section nothing can draw or
/// withholds one the build could have drawn. And because the same storefront can publish different sections for the app and for
/// the web, a build that ignored the answer's own contents would draw the website's page on a phone.
///
/// So: the REQUEST is driven through the real repository and the real client with an adapter that records what left, and the
/// DRAWING is driven through the real registry with a payload that carries types this build does not have.
void main() {
  late _RecordingAdapter adapter;
  late DynamicThemeRepository repository;
  late AppDatabase pages;

  setUp(() async {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    SharedPreferences.setMockInitialValues(<String, Object>{});
    adapter = _RecordingAdapter();
    // The repository keeps the page it was answered; handed its own database so the test does not
    // reach the app's one, which needs a platform channel no test run has.
    pages = AppDatabase.forTesting(NativeDatabase.memory());
    repository = DynamicThemeRepository(
      dioClient: DioClient(
        'https://shop.test',
        Dio()..httpClientAdapter = adapter,
        loggingInterceptor: LoggingInterceptor(),
        sharedPreferences: await SharedPreferences.getInstance(),
      ),
      localDatabase: pages,
    );
  });

  tearDown(() => pages.close());

  group('what the request tells the server (J-06.5)', () {
    test('every type this build renders is named, and nothing else is',
        () async {
      await repository.fetchPayload();

      final List<String> named = (adapter.sent.single
              .headers[ThemeCapabilities.componentsHeader]! as String)
          .split(',');

      expect(named, ThemeCapabilities.components,
          reason:
              'the header is the list, in its stable order: a CDN varies on it, so the order is part of the key');
      expect(named, isNotEmpty);
    });

    /// The list is a `const` so that it can be compared against the registry, and this is that comparison. A renderer registered
    /// but not declared is a section the server will never send; a type declared but not registered arrives with nothing to draw
    /// it. Both are silent in production and both are one line of this test.
    test(
        'the list and the renderers that are actually registered are the same set',
        () {
      final Set<String> registered =
          ThemeEngine.buildRegistry().registeredTypes.toSet();
      final Set<String> declared = ThemeCapabilities.components.toSet();

      expect(declared.difference(registered), isEmpty,
          reason:
              'declared with no renderer: the server would send a section nothing can draw');
      expect(registered.difference(declared), isEmpty,
          reason:
              'registered but not declared: the server would never send a section this build could draw');
    });

    test('the engine and schema generations travel with it', () async {
      await repository.fetchPayload();

      final Map<String, dynamic> headers = adapter.sent.single.headers;

      expect(headers[ThemeCapabilities.engineHeader],
          '${ThemeCapabilities.engineVersion}');
      expect(headers[ThemeCapabilities.schemaHeader],
          '${ThemeCapabilities.schemaVersion}');
    });

    test(
        'the revision check asks the same question, so the two answers cannot be negotiated differently',
        () async {
      await repository.fetchRevision();

      // The client makes a request of its own beside this one (an interceptor's), so the revision
      // request is found by its address rather than taken as the only one that left.
      final RequestOptions revision = adapter.sent.firstWhere(
          (RequestOptions asked) => asked.uri.path
              .endsWith(AppConstants.themeVersionUri.split('?').first),
          orElse: () =>
              throw StateError('the revision check asked no theme address'));

      expect(revision.headers[ThemeCapabilities.componentsHeader],
          ThemeCapabilities.components.join(','),
          reason:
              'the revision check must negotiate exactly as the payload request does');
      expect(revision.headers[ThemeCapabilities.engineHeader],
          '${ThemeCapabilities.engineVersion}');
    });

    test(
        'and the request says which device it is for, which is what the server collapses its overrides onto',
        () async {
      await repository.fetchPayload();

      expect(adapter.sent.single.uri.queryParameters['device'],
          anyOf('mobile', 'tablet'));
    });

    test(
        'the page asked for is the one named, so a second page is a second request and not a filtered first',
        () async {
      await repository.fetchPayload(page: 'home');
      await repository.fetchPayload(page: 'offers');

      expect(
          adapter.sent
              .map((RequestOptions options) =>
                  options.uri.queryParameters['page'])
              .toList(),
          <String>['home', 'offers']);
    });
  });

  group('what the build draws (J-06.6)', () {
    /// A payload of the website's own sections, which this build has no renderer for. The page must survive it: one section
    /// costs one section, never the page, and nothing of the web's page may appear.
    test(
        'a section type this build does not have draws nothing, and does not take the page with it',
        () {
      final ThemeSectionSchema webOnly = ThemeSectionSchema.fromJson(
        <String, dynamic>{
          'uuid': 'web-only-1',
          'id': 1,
          'type': 'website_mega_menu'
        },
      );

      expect(ThemeEngine.buildRegistry().supports(webOnly.type), isFalse,
          reason:
              'this build has no renderer for a section the website publishes');
      expect(ThemeCapabilities.supports(webOnly.type), isFalse,
          reason:
              'and it does not claim to, so the server is not asked for it');
    });

    test(
        'a type this build DOES have is both claimed and drawable, which is the control',
        () {
      final String mine = ThemeCapabilities.components.first;

      expect(ThemeCapabilities.supports(mine), isTrue);
      expect(ThemeEngine.buildRegistry().supports(mine), isTrue);
    });

    testWidgets(
        'a page of app sections and web sections together draws the app ones and skips the rest',
        (WidgetTester tester) async {
      const List<(String, String)> mixed = <(String, String)>[
        ('web-1', 'website_mega_menu'),
        ('web-2', 'website_footer_columns'),
        ('app-1', 'spacer'),
      ];

      final SectionRendererRegistry registry = ThemeEngine.buildRegistry();
      final List<String> drawn = <String>[];
      await tester.pumpWidget(MaterialApp(
        home: Builder(builder: (BuildContext context) {
          for (final (String uuid, String type) in mixed) {
            final ThemeSectionSchema section = ThemeSectionSchema.fromJson(
                <String, dynamic>{'uuid': uuid, 'id': 1, 'type': type});
            if (registry.render(context, section) != null) {
              drawn.add(section.uuid);
            }
          }

          return const SizedBox();
        }),
      ));

      expect(drawn, <String>['app-1'],
          reason:
              'the web sections are passed over and the app section is drawn');
    });
  });
}
