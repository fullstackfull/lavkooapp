import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:syriapharmacy/data/model/api_response.dart';
import 'package:syriapharmacy/features/wishlist/controllers/wishlist_controller.dart';
import 'package:syriapharmacy/features/wishlist/domain/services/wishlist_service_interface.dart';

import '../app_screen_harness.dart';

class _Wishes implements WishlistServiceInterface {
  final List<(String, Completer<ApiResponseModel>)> asked = [];

  Future<ApiResponseModel> _ask(String what) {
    asked.add((what, Completer()));
    return asked.last.$2.future;
  }

  @override
  Future<dynamic> add(int productID) => _ask('add $productID');

  @override
  Future<dynamic> delete(int productID) => _ask('delete $productID');

  @override
  Future<dynamic> getList({int? offset = 1}) => _ask('list');

  @override
  Future<dynamic> getWishList({int? offset = 1, String? search = ''}) =>
      _ask('list');
}

/// The heart is what the server holds: filled when it answered, asked once however often tapped.
void main() {
  late _Wishes server;
  late WishListController wishes;

  Future<void> open(WidgetTester tester) async {
    server = _Wishes();
    wishes = WishListController(wishlistServiceInterface: server);
    await ScreenHarness.open(tester, screen: const Scaffold());
  }

  Future<void> letGo(WidgetTester tester) async {
    await tester.pump();
    await tester.pump(const Duration(seconds: 6));
  }

  testWidgets('fills after the server\'s yes and not before', (tester) async {
    await open(tester);
    wishes
      ..addWishList(7)
      ..addWishList(7);
    await tester.pump();

    expect(server.asked.map((ask) => ask.$1), ['add 7']);
    expect(wishes.addedIntoWish, isEmpty);
    expect(wishes.justAdded, isNull);

    server.asked.single.$2.complete(answered({}));
    await letGo(tester);
    expect(wishes.addedIntoWish, [7]);
    expect(wishes.justAdded, 7);
  });

  testWidgets('stays empty after a no', (tester) async {
    await open(tester);
    wishes.addWishList(7);
    server.asked.single.$2.complete(ApiResponseModel.withError('refused'));
    await letGo(tester);

    expect(wishes.addedIntoWish, isEmpty);
    expect(wishes.justAdded, isNull);
  });

  testWidgets('an answer that comes after the account was left is not shown',
      (tester) async {
    await open(tester);
    wishes.addWishList(7);
    wishes.emptyWishList();
    server.asked.single.$2.complete(answered({}));
    await letGo(tester);

    expect(wishes.addedIntoWish, isEmpty);
  });
}
