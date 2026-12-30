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

  /// What was taken from the comparison last. It can be put back until something else is done with the list.
  List<CompareLists> _takenAway = const [];
  List<CompareLists> get takenAway => _takenAway;

  bool _isPuttingBack = false;
  bool get isPuttingBack => _isPuttingBack;

  Future<void> takeAway(CompareLists one) async {
    final ApiResponseModel answer =
        await compareServiceInterface.addCompareProductList(one.productId!);
    if (_isRefused(answer)) return;
    _takenAway = [one];
    await _read();
  }

  Future<void> removeAllCompareList() async {
    final all = [...?compareModel?.compareLists];
    final ApiResponseModel answer =
        await compareServiceInterface.removeAllCompareProductList();
    if (_isRefused(answer)) return;
    _takenAway = all;
    await _read();
  }

  /// One after the other, so that they stand in the order they had. What the shop does not take back is still offered.
  Future<void> putBack() async {
    if (_isPuttingBack) return;
    _isPuttingBack = true;
    notifyListeners();

    for (final one in _takenAway) {
      // Another storefront was opened meanwhile: they belong to the one that was left.
      if (!_takenAway.contains(one)) break;
      final ApiResponseModel answer =
          await compareServiceInterface.addCompareProductList(one.productId!);
      if (_isRefused(answer)) break;
      _takenAway = [..._takenAway]..remove(one);
    }
    _isPuttingBack = false;
    await _read();
  }

  bool _isRefused(ApiResponseModel answer) {
    if (answer.response?.statusCode == 200) return false;
    showCustomSnackBarWidget(answer.error.toString(), Get.context!,
        snackBarType: SnackBarType.error);
    return true;
  }

  /// Whether the shop said what is compared, or that it cannot.
  bool hasAnswered = false;

  void getCompareList() {
    _takenAway = const [];
    _read();
  }

  Future<void> _read() async {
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

  /// The products a customer who left was comparing, or those of the country they left.
  void forget() {
    compIds = [];
    compareModel = null;
    _takenAway = const [];
    hasAnswered = false;
    notifyListeners();
  }

  /// The customer is on another storefront: the products they were comparing belong to the one they left. A signed-in customer's list is
  /// asked for again; a guest has none, and asking would sign them out.
  @override
  Future<void> onStorefrontChanged(StorefrontChange change) async {
    final bool hadList = compareModel != null || compIds.isNotEmpty;
    forget();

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
