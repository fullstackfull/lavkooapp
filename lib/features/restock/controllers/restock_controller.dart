import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:syriapharmacy/data/model/api_response.dart';
import 'package:syriapharmacy/features/restock/domain/services/restock_service_interface.dart';
import 'package:syriapharmacy/features/storefront/storefront_change_notifier.dart';
import 'package:syriapharmacy/helper/api_checker.dart';
import 'package:syriapharmacy/helper/route_healper.dart';
import 'package:syriapharmacy/main.dart';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/basewidget/show_custom_snakbar_widget.dart';
import '../domain/models/restock_product_model.dart';

class RestockController with ChangeNotifier, StorefrontChangeAware {
  final RestockServiceInterface restockServiceInterface;
  RestockController({
    required this.restockServiceInterface,
    StorefrontChangeNotifier? storefrontChangeNotifier,
  }) {
    followStorefrontChanges(storefrontChangeNotifier);
  }

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  bool _isBottomSheetOpen = false;
  bool get isBottomSheetOpen => _isBottomSheetOpen;

  final bool _isDeleteLoading = false;
  bool get isDeleteLoading => _isDeleteLoading;

  RestockProductModel? restockProductModel;

  Future<ApiResponseModel> reorder({String? orderId}) async {
    _isLoading = true;
    ApiResponseModel apiResponse =
        await restockServiceInterface.reorder(orderId!);
    if (apiResponse.response != null &&
        apiResponse.response!.statusCode == 200) {
      showCustomSnackBarWidget(
          apiResponse.response?.data['message'], Get.context!,
          snackBarType: SnackBarType.success);
      RouterHelper.getCartScreenRoute(action: RouteAction.push);
    }
    notifyListeners();
    return apiResponse;
  }

  Future<void> getRestockProductList(int offset, {bool getAll = false}) async {
    _isLoading = true;
    ApiResponseModel apiResponse = await restockServiceInterface
        .getRestockProductList(offset.toString(), getAll);

    if (apiResponse.response != null &&
        apiResponse.response!.statusCode == 200) {
      _isLoading = false;
      if (offset == 1) {
        restockProductModel =
            RestockProductModel.fromJson(apiResponse.response?.data);
        if (getAll && restockProductModel!.data!.isNotEmpty) {
          subscribeTopic(restockProductModel?.data ?? []);
        }
      } else {
        restockProductModel!.data!.addAll(
            RestockProductModel.fromJson(apiResponse.response?.data).data!);
        restockProductModel!.offset =
            RestockProductModel.fromJson(apiResponse.response?.data).offset;
        restockProductModel!.totalSize =
            RestockProductModel.fromJson(apiResponse.response?.data).totalSize;
      }
      _isLoading = false;
      notifyListeners();
    }
  }

  void subscribeTopic(List<Data> data) async {
    for (Data item in data) {
      await FirebaseMessaging.instance.subscribeToTopic(item.fcmTopic!);
    }
  }

  Future<void> deleteRestockProduct(
      String? id, String? type, int? index) async {
    _isLoading = true;
    ApiResponseModel apiResponse =
        await restockServiceInterface.deleteRestockProduct(type, id);

    if (apiResponse.response != null &&
        apiResponse.response!.statusCode == 200) {
      if (index != null) {
        restockProductModel!.data!.removeAt(index);
        restockProductModel!.totalSize = (restockProductModel!.totalSize! - 1);
      } else if (type == 'all') {
        restockProductModel!.data = [];
        restockProductModel!.totalSize = 0;
      }
    } else {
      ApiChecker.checkApi(apiResponse);
    }
    _isLoading = false;
    notifyListeners();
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
