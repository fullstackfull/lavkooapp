import 'package:flutter_test/flutter_test.dart';
import 'package:syriapharmacy/common/page/shop_out_of_reach.dart';
import 'package:syriapharmacy/features/deep_link/launch_link.dart';
import 'package:syriapharmacy/features/maintenance/maintenance_screen.dart';
import 'package:syriapharmacy/features/update/screen/update_screen.dart';
import 'package:syriapharmacy/helper/app_start.dart';
import 'package:syriapharmacy/helper/route_healper.dart';
import 'package:syriapharmacy/push_notification/models/notification_body.dart';
import 'package:syriapharmacy/utill/app_constants.dart';

import 'the_app_as_it_starts.dart';

/// Who opens the app by a link passes the same gates as who opens it by its icon, and is told as much where the shop cannot be reached.
void main() {
  const Map<String, Object> aNewPhone = <String, Object>{
    AppConstants.languageCode: 'en',
    AppConstants.countryCode: 'US',
  };
  const String link = '/product/balm?utm_source=letter';

  tearDown(() {
    LaunchLink.isStarting = false;
    LaunchLink.take();
  });

  testWidgets('a build that is too old is sent to the update', (tester) async {
    final TheShop shop = _AsksForAnUpdate();
    await TheAppAsItStarts.on(tester, shop, fromLink: link, device: aNewPhone);

    expect(find.byType(UpdateScreen), findsOneWidget);

    // One that is touched later comes no further.
    RouterHelper.goRoutes.go(link);
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(UpdateScreen), findsOneWidget);

    await TheAppAsItStarts.outlastTheOpening(tester);
  });

  testWidgets('a shop that is closed says so', (tester) async {
    await TheAppAsItStarts.on(tester, TheShop(),
        fromLink: link, device: aNewPhone);

    expect(find.byType(MaintenanceScreen), findsOneWidget);

    await TheAppAsItStarts.outlastTheOpening(tester);
  });

  testWidgets('a phone without a network is not left on the opening',
      (tester) async {
    await TheAppAsItStarts.on(tester, TheShop()..outOfReach = true,
        fromLink: link, device: aNewPhone);

    expect(find.byType(ShopOutOfReach), findsOneWidget);
    expect(LaunchLink.waits, isTrue, reason: 'it opens when the shop is there');

    await TheAppAsItStarts.outlastTheOpening(tester);
  });

  group('what the first page waits for', () {
    const Duration each = Duration(milliseconds: 100);

    testWidgets('is the slowest of it, not all of it in turn', (tester) async {
      final Stopwatch one = Stopwatch();
      await tester.runAsync(() async {
        one.start();
        await AppStart.untilTheFirstPage(
          files: () => Future<void>.delayed(each),
          services: () => Future<void>.delayed(each),
          push: () => Future<NotificationBody?>.delayed(each),
          link: () => Future<void>.delayed(each),
        );
        one.stop();
      });

      expect(one.elapsed, lessThan(each * 2));
    });

    test('is not a link that cannot be read, nor what goes on beside it',
        () async {
      final List<String> started = <String>[];
      final NotificationBody? push = await AppStart.untilTheFirstPage(
        files: () async {},
        services: () async {},
        push: () async => NotificationBody(type: 'wallet'),
        link: () async => throw StateError('no link'),
      );
      AppStart.besideTheFirstPage([
        () => throw StateError('one that fails'),
        () => started.add('the next'),
      ]);

      expect(push?.type, 'wallet');
      expect(started, ['the next']);
    });
  });
}

class _AsksForAnUpdate extends TheShop {
  _AsksForAnUpdate() {
    isOpen = true;
  }

  @override
  Map<String, Object?> get more => <String, Object?>{
        'user_app_version_control': <String, Object?>{
          for (final String phone in ['for_android', 'for_ios'])
            phone: <String, Object?>{
              'status': 1,
              'version': '999.0.0',
              'link': ''
            },
        },
      };
}
