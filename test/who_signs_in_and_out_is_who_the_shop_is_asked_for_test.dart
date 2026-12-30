import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:provider/single_child_widget.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:syriapharmacy/data/datasource/remote/dio/dio_client.dart';
import 'package:syriapharmacy/data/datasource/remote/dio/logging_interceptor.dart';
import 'package:syriapharmacy/features/auth/domain/repositories/auth_repository.dart';
import 'package:syriapharmacy/features/notification/controllers/notification_controller.dart';
import 'package:syriapharmacy/features/notification/domain/services/notification_service_interface.dart';
import 'package:syriapharmacy/utill/app_constants.dart';

import 'app_screen_harness.dart';

/// Every request carries the pass of whoever is signed in. A customer who signed out was taken for signed in until the app was started
/// again, and one who signed in saw how many notices were new to the visitor before.
void main() {
  const pass = 'the pass of a customer';

  Future<(AuthRepository, _Shop)> appOf({bool isSignedIn = false}) async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      if (isSignedIn) AppConstants.userLoginToken: pass,
    });
    final preferences = await SharedPreferences.getInstance();
    final shop = _Shop();
    final client = DioClient(
        'https://shop.test', Dio()..httpClientAdapter = shop,
        loggingInterceptor: LoggingInterceptor(),
        sharedPreferences: preferences);

    return (
      AuthRepository(dioClient: client, sharedPreferences: preferences),
      shop
    );
  }

  test('nothing is asked with the pass of a customer who has left', () async {
    final (account, shop) = await appOf(isSignedIn: true);
    await account.setLanguageCode('en');
    expect(shop.passes.last, contains(pass));

    await account.clearSharedData();
    await account.setLanguageCode('en');

    expect(shop.passes.last, isNot(contains(pass)));
    expect(account.isLoggedIn(), isFalse);
  });

  testWidgets('the notices are read again for whoever has signed in',
      (tester) async {
    final (account, _) = await appOf();
    final notices = _Notices();
    await ScreenHarness.open(tester,
        screen: const SizedBox(),
        providers: <SingleChildWidget>[
          ChangeNotifierProvider<NotificationController>(
              create: (_) =>
                  NotificationController(notificationServiceInterface: notices))
        ]);

    await tester.runAsync(() => account.saveUserToken(pass));
    await tester.pump();

    expect(notices.askedFor, <int>[1]);
    expect(account.getUserToken(), pass);
  });
}

/// Answers everything, and keeps what each request said it came from.
class _Shop implements HttpClientAdapter {
  final List<String> passes = <String>[];

  @override
  Future<ResponseBody> fetch(RequestOptions options,
      Stream<Uint8List>? requestStream, Future<void>? cancelFuture) async {
    passes.add('${options.headers['Authorization']}');

    return ResponseBody.fromString('{}', 200, headers: <String, List<String>>{
      Headers.contentTypeHeader: <String>[Headers.jsonContentType],
    });
  }

  @override
  void close({bool force = false}) {}
}

class _Notices implements NotificationServiceInterface {
  final List<int> askedFor = <int>[];

  @override
  Future<dynamic> getList({int? offset = 1}) async {
    askedFor.add(offset!);

    return answered(<String, dynamic>{
      'total_size': 0,
      'new_notification': 0,
      'notification': <Object>[],
    });
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
