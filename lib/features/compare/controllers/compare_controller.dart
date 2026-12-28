import 'package:flutter/foundation.dart';
import 'package:syriapharmacy/features/compare/domain/models/attribute_model.dart';
import 'package:syriapharmacy/data/model/api_response.dart';
import 'package:syriapharmacy/features/compare/domain/models/compare_model.dart';
import 'package:syriapharmacy/features/compare/domain/services/compare_service_interface.dart';
import 'package:syriapharmacy/features/storefront/storefront_change_notifier.dart';
import 'package:syriapharmacy/helper/api_checker.dart';
import 'package:syriapharmacy/main.dart';
import 'package:syriapharmacy/common/basewidget/show_custom_snakbar_widget.dart';

class CompareController extends ChangeNotifier with StorefrontChangeAware {
  final CompareServiceInterface compareServiceInterface;
  CompareController({
    required this.compareServiceInterface,
    StorefrontChangeNotifier? storefrontChangeNotifier,
  }) {
    followStorefrontChanges(storefrontChangeNotifier);
  }

  void addCompareList(int productID) async {
    ApiResponseModel apiResponse =
        await compareServiceInterface.addCompareProductList(productID);
    if (apiResponse.response != null &&
        apiResponse.response!.statusCode == 200) {
      getCompareList();
      showCustomSnackBarWidget(
          apiResponse.response!.data['message'], Get.context!,
          snackBarType: SnackBarType.success);
    } else {
      showCustomSnackBarWidget(apiResponse.error.toString(), Get.context!,
          snackBarType: SnackBarType.error);
    }
    notifyListeners();
  }

  List<int> compIds = [];
  CompareModel? compareModel;

  /// Whether the shop said what is compared, or that it cannot.
  bool hasAnswered = false;

  void getCompareList() async {
    ApiResponseModel apiResponse = await compareServiceInterface.getList();
    hasAnswered = true;
    if (apiResponse.response != null &&
        apiResponse.response!.statusCode == 200) {
      compIds = [];
      compareModel = null;
      compareModel = CompareModel.fromJson(apiResponse.response?.data);
      for (int i = 0; i < compareModel!.compareLists!.length; i++) {
        compIds.add(compareModel!.compareLists![i].productId!);
      }
    } else {
      showCustomSnackBarWidget(apiResponse.error.toString(), Get.context!,
          snackBarType: SnackBarType.error);
    }
    notifyListeners();
  }

  void removeAllCompareList() async {
    ApiResponseModel apiResponse =
        await compareServiceInterface.removeAllCompareProductList();
    if (apiResponse.response != null &&
        apiResponse.response!.statusCode == 200) {
      showCustomSnackBarWidget(
          apiResponse.response!.data['message'], Get.context!,
          snackBarType: SnackBarType.success);
      getCompareList();
    } else {
      showCustomSnackBarWidget(apiResponse.error.toString(), Get.context!,
          snackBarType: SnackBarType.error);
    }
    notifyListeners();
  }

  void replaceCompareList(int compareId, int productId) async {
    ApiResponseModel apiResponse = await compareServiceInterface
        .replaceCompareProductList(compareId, productId);
    if (apiResponse.response != null &&
        apiResponse.response!.statusCode == 200) {
      getCompareList();
      showCustomSnackBarWidget(
          apiResponse.response!.data['message'], Get.context!,
          snackBarType: SnackBarType.success);
    } else {
      showCustomSnackBarWidget(apiResponse.error.toString(), Get.context!,
          snackBarType: SnackBarType.error);
    }
    notifyListeners();
  }

  /// The customer is on another storefront: the products they were comparing belong to the one they left. A signed-in customer's list is
  /// asked for again; a guest has none, and asking would sign them out.
  @override
  Future<void> onStorefrontChanged(StorefrontChange change) async {
    final bool hadList = compareModel != null || compIds.isNotEmpty;

    compIds = [];
    compareModel = null;
    hasAnswered = false;
    notifyListeners();

    if (change.signedIn && hadList) {
      getCompareList();
    }
  }

  List<AttributeModel>? attributeList = [];
  void getAttributeList() async {
    ApiResponseModel response =
        await compareServiceInterface.getAttributeList();
    if (response.response != null && response.response!.statusCode == 200) {
      attributeList = [];
      response.response!.data.forEach((attribute) {
        attributeList!.add(AttributeModel.fromJson(attribute));
      });
    } else {
      ApiChecker.checkApi(response);
    }
    notifyListeners();
  }
}
