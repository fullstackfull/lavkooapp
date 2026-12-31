import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:syriapharmacy/data/datasource/remote/dio/dio_client.dart';
import 'package:syriapharmacy/data/datasource/remote/dio/logging_interceptor.dart';
import 'package:syriapharmacy/data/model/api_response.dart';
import 'package:syriapharmacy/data/services/analytics_reporter.dart';
import 'package:syriapharmacy/di_container.dart';
import 'package:syriapharmacy/features/dynamic_theme/controllers/dynamic_theme_controller.dart';
import 'package:syriapharmacy/features/dynamic_theme/domain/models/theme_schema.dart';
import 'package:syriapharmacy/features/dynamic_theme/engine/theme_engine.dart';
import 'package:syriapharmacy/features/dynamic_theme/screens/dynamic_home_view.dart';

import '../a_shop_of_fakes.dart';
import 'a_section_of_each_type.dart';
import 'what_is_drawn.dart';
import 'worn.dart';

const _howMany = 14;

/// Takes what the app reports to have been seen.
class _Counted implements HttpClientAdapter {
  final List<String> seen = <String>[];

  @override
  Future<ResponseBody> fetch(RequestOptions options,
      Stream<Uint8List>? requestStream, Future<void>? cancelFuture) async {
    if (options.data case {'events': final List events}) {
      seen.addAll([for (final event in events) '${event['entity_id']}']);
    }

    return ResponseBody.fromString('{}', 200);
  }

  @override
  void close({bool force = false}) {}
}

class _ALongHome extends FakeThemeService {
  final List<String> asked = <String>[];

  @override
  Future<ThemeRevision> getRevision() async => const ThemeRevision(
      revision: 1, checksum: 'c', schemaVersion: 1, engineVersion: 1);

  @override
  Future<ApiResponseModel<ThemePayload?>> getPayload(
          {String page = 'home', String? knownChecksum}) async =>
      ApiResponseModel.withSuccess(ThemePayload.fromJson({
        'page': page,
        'revision': 1,
        'checksum': page,
        'schema_version': 1,
        'engine_version': 1,
        'sections': [
          if (page == 'home')
            for (var place = 1; place <= _howMany; place++)
              aSection('product_slider')
                ..['id'] = place
                ..['uuid'] = 'part-$place'
                ..['source'] = {
                  'kind': 'api',
                  'endpoint': '/api/v1/products/of/$place',
                  'params': <String, dynamic>{},
                },
        ],
      }));

  @override
  Future<ApiResponseModel> getSectionData(SectionSource source) {
    asked.add('${source.endpoint}');
    return super.getSectionData(source);
  }
}

void main() {
  setUpAll(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    PicturesOnTheirWay.install();
  });

  Finder parts() => find.byType(SectionBoundary, skipOffstage: false);

  testWidgets(
      'what is far below is neither built nor asked for until the page is read '
      'so far, and stays once it was', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final shop = _ALongHome();
    final settings = await SharedPreferences.getInstance();
    final counted = _Counted();
    final client = DioClient('https://shop.test', Dio(),
        loggingInterceptor: LoggingInterceptor(), sharedPreferences: settings);
    client.dio!.httpClientAdapter = counted;
    sl.registerSingleton<DioClient>(client);
    addTearDown(sl.reset);
    AnalyticsReporter.resetSectionViews();
    final reads = ScrollController();
    addTearDown(reads.dispose);

    await tester.pumpWidget(MultiProvider(
      providers: aShopOfFakes(
          DynamicThemeController(dynamicThemeServiceInterface: shop),
          ThemeEngine.buildRegistry(),
          settings),
      child: wearing(
        lookOf(),
        CustomScrollView(
          controller: reads,
          scrollCacheExtent: const ScrollCacheExtent.viewport(1),
          slivers: const [DynamicHomeSections.sliver()],
        ),
      ),
    ));
    for (var one = 0; one < 4; one++) {
      await tester.pump(const Duration(milliseconds: 400));
    }

    final first = shop.asked.toSet().length;
    expect(first, greaterThan(1), reason: 'a little ahead of the reader');
    expect(first, lessThan(_howMany ~/ 2));
    expect(parts().evaluate().length, first);

    Future<void> untilItIsReported() async {
      await tester.pump(const Duration(seconds: 1));
      await tester.pump(const Duration(seconds: 3));
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 50)));
    }

    reads.jumpTo(1);
    await untilItIsReported();
    expect(counted.seen, isNotEmpty);
    expect(counted.seen.length, lessThan(first),
        reason: 'what was only made ready was not seen');

    for (var step = 0; step < 60; step++) {
      reads.jumpTo(
          (reads.offset + 300).clamp(0, reads.position.maxScrollExtent));
      await tester.pump(const Duration(milliseconds: 300));
    }
    await tester.pump(const Duration(seconds: 1));
    expect(shop.asked.toSet().length, _howMany);
    expect(parts().evaluate().length, _howMany);

    await untilItIsReported();
    expect(counted.seen, [for (var one = 1; one <= _howMany; one++) '$one'],
        reason: 'each is counted once, as it came on screen');

    final asked = shop.asked.length;
    reads.jumpTo(0);
    await tester.pump(const Duration(seconds: 1));
    expect(shop.asked.length, asked,
        reason: 'going back up asks for nothing a second time');
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 5));
  });
}
