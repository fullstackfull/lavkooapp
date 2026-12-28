import 'dart:async';

import 'package:firebase_core/firebase_core.dart' show FirebaseException;
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/basewidget/show_custom_snakbar_widget.dart';
import 'package:syriapharmacy/data/model/api_response.dart';
import 'package:syriapharmacy/features/restock/domain/models/restock_product_model.dart';
import 'package:syriapharmacy/features/restock/domain/services/restock_service_interface.dart';
import 'package:syriapharmacy/features/storefront/storefront_change_notifier.dart';
import 'package:syriapharmacy/helper/api_checker.dart';
import 'package:syriapharmacy/helper/route_healper.dart';
import 'package:syriapharmacy/main.dart';

class RestockController with ChangeNotifier, StorefrontChangeAware {
  RestockController({
    required this.restockServiceInterface,
    this.leaveTopic,
    StorefrontChangeNotifier? storefrontChangeNotifier,
  }) {
    followStorefrontChanges(storefrontChangeNotifier);
  }

  final RestockServiceInterface restockServiceInterface;

  /// How the phone stops listening for one product: Firebase's own way, unless a test hands in another.
  final Future<void> Function(String topic)? leaveTopic;

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  bool _isUnanswered = false;

  /// Whether the shop was asked for the first products and gave none, for whatever reason.
  bool get isUnanswered => _isUnanswered;

  bool _isBottomSheetOpen = false;
  bool get isBottomSheetOpen => _isBottomSheetOpen;

  RestockProductModel? restockProductModel;

  Future<ApiResponseModel> reorder({String? orderId}) async {
    _isLoading = true;
    ApiResponseModel apiResponse =
        await restockServiceInterface.reorder(orderId!);
    if (_isAnswered(apiResponse)) {
      showCustomSnackBarWidget(
          apiResponse.response?.data['message'], Get.context!,
          snackBarType: SnackBarType.success);
      RouterHelper.getCartScreenRoute(action: RouteAction.push);
    }
    notifyListeners();
    return apiResponse;
  }

  static bool _isAnswered(ApiResponseModel answer) =>
      answer.response?.statusCode == 200;

  Future<void> getRestockProductList(int offset, {bool getAll = false}) async {
    _isLoading = true;
    final ApiResponseModel answer = await restockServiceInterface
        .getRestockProductList(offset.toString(), getAll);
    _isLoading = false;

    if (!_isAnswered(answer)) {
      _isUnanswered = offset == 1;
      notifyListeners();
      return;
    }

    _isUnanswered = false;
    final page = RestockProductModel.fromJson(answer.response!.data);
    final before = restockProductModel?.data ?? const [];
    if (offset > 1) page.data!.insertAll(0, before);
    restockProductModel = page;
    if (offset == 1 && getAll) subscribeTopic(page.data!);
    notifyListeners();
  }

  void subscribeTopic(List<AwaitedProduct> awaited) async {
    for (final one in awaited) {
      if (one.fcmTopic case final topic?) {
        await FirebaseMessaging.instance.subscribeToTopic(topic);
      }
    }
  }

  /// Tells the shop that the customer no longer waits for [awaited]. Whether it said yes; the list keeps it until [takeAway].
  Future<bool> forget(AwaitedProduct awaited) async {
    final ApiResponseModel answer =
        await restockServiceInterface.deleteRestockProduct('', '${awaited.id}');
    if (!_isAnswered(answer)) {
      ApiChecker.checkApi(answer);
      return false;
    }

    await _stopListening([awaited]);
    return true;
  }

  void takeAway(AwaitedProduct awaited) {
    final model = restockProductModel;
    final hadIt = model?.data?.remove(awaited) ?? false;
    if (hadIt) model!.totalSize = (model.totalSize ?? 1) - 1;
    notifyListeners();
  }

  /// Whether the shop said yes.
  Future<bool> forgetAll() async {
    final everything = await _everything();
    final ApiResponseModel answer =
        await restockServiceInterface.deleteRestockProduct('all', null);
    if (!_isAnswered(answer)) {
      ApiChecker.checkApi(answer);
      return false;
    }

    restockProductModel?.data = [];
    restockProductModel?.totalSize = 0;
    notifyListeners();
    await _stopListening(everything);
    return true;
  }

  /// All of them, also those of the pages that were not read yet: the phone listens for those as well.
  Future<List<AwaitedProduct>> _everything() async {
    final ApiResponseModel answer =
        await restockServiceInterface.getRestockProductList('1', true);

    return _isAnswered(answer)
        ? RestockProductModel.fromJson(answer.response!.data).data!
        : restockProductModel?.data ?? const [];
  }

  /// What the phone hears of a product goes to everybody who listens for it, so it must leave as well: the shop's list alone does not
  /// keep the news away.
  Future<void> _stopListening(List<AwaitedProduct> awaited) async {
    for (final one in awaited) {
      if (one.fcmTopic case final topic?) await _leave(topic);
    }
  }

  /// The shop has said yes by now, and a phone whose service for news cannot be reached takes nothing back from that.
  Future<void> _leave(String topic) async {
    try {
      final leave =
          leaveTopic ?? FirebaseMessaging.instance.unsubscribeFromTopic;
      await leave(topic);
    } on FirebaseException catch (error) {
      debugPrint('[push] unsubscribe $topic failed: ${error.code}');
    }
  }

  /// The customer is on another storefront: the products they asked to be told about belong to the one they left. A signed-in customer's
  /// requests are asked for again; a guest has none, and asking would sign them out.
  @override
  Future<void> onStorefrontChanged(StorefrontChange change) async {
    final bool hadRequests = restockProductModel != null;

    restockProductModel = null;
    _isLoading = false;
    notifyListeners();

    if (change.signedIn && hadRequests) {
      await getRestockProductList(1, getAll: true);
    }
  }

  void emptyReStockData() {
    restockProductModel = null;
    notifyListeners();
  }

  void setBottomSheetOpen(bool value) {
    _isBottomSheetOpen = value;
    notifyListeners();
  }
}
