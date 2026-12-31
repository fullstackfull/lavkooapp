import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:syriapharmacy/data/datasource/remote/dio/dio_client.dart';
import 'package:syriapharmacy/data/datasource/remote/dio/logging_interceptor.dart';
import 'package:syriapharmacy/data/services/analytics_reporter.dart';
import 'package:syriapharmacy/di_container.dart' as di;
import 'package:syriapharmacy/features/dynamic_theme/domain/models/theme_schema.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/section_taps.dart';

/// Keeps what the app would have told the shop; nothing leaves the test.
class _Listener implements HttpClientAdapter {
  final List<String> told = <String>[];

  @override
  Future<ResponseBody> fetch(RequestOptions options,
      Stream<Uint8List>? requestStream, Future<void>? cancelFuture) async {
    final events = (options.data as Map<String, dynamic>)['events'] as List;
    told.addAll(events.map((event) => jsonEncode(event)));
    return ResponseBody.fromString('', 204);
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  testWidgets('a product taken from a section says so, and no other does',
      (tester) async {
    SharedPreferences.setMockInitialValues(const <String, Object>{});
    final listener = _Listener();
    final dio = Dio()..httpClientAdapter = listener;
    di.sl.registerSingleton<DioClient>(DioClient('https://shop.test', dio,
        loggingInterceptor: LoggingInterceptor(),
        sharedPreferences: await SharedPreferences.getInstance()));
    addTearDown(di.sl.reset);

    final section = ThemeSectionSchema.fromJson(const <String, dynamic>{
      'id': 12,
      'uuid': 'the-rail',
      'type': 'product_slider',
      'settings': <String, dynamic>{},
      'experiment': <String, dynamic>{'key': 'rail', 'variant': 'b'},
    });
    var pressed = 0;
    await tester.pumpWidget(Directionality(
      textDirection: TextDirection.rtl,
      child: Column(children: [
        SectionTaps(
          section: section,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => pressed++,
            child: const SizedBox(height: 200, width: 300, key: Key('card')),
          ),
        ),
      ]),
    ));

    await tester.drag(find.byKey(const Key('card')), const Offset(0, 80));
    AnalyticsReporter.productTaken(7);
    expect(AnalyticsReporter.cameFrom(7), isNull,
        reason: 'a finger that scrolls takes nothing');

    await tester.tap(find.byKey(const Key('card')));
    expect(pressed, 1, reason: 'the tap still reaches the card');
    await tester.runAsync(() async {
      AnalyticsReporter.productTaken(7);
      await Future<void>.delayed(const Duration(milliseconds: 200));
    });
    expect(AnalyticsReporter.cameFrom(7), '12|rail:b');
    expect(listener.told, <String>[
      '{"name":"section_clicked","entity_type":"theme_section","entity_id":"12","properties":{"experiment":"rail:b"}}',
    ]);

    AnalyticsReporter.productTaken(8);
    expect(AnalyticsReporter.cameFrom(8), isNull,
        reason: 'the tap was for the product before');
    AnalyticsReporter.productTaken(7);
    expect(AnalyticsReporter.cameFrom(7), '12|rail:b',
        reason: 'the basket is told later, from the page of the product');
  });
}
