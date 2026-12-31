import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/basewidget/show_custom_snakbar_widget.dart';
import 'package:syriapharmacy/data/model/api_response.dart';
import 'package:syriapharmacy/features/cart/controllers/cart_controller.dart';
import 'package:syriapharmacy/features/cart/domain/models/cart_model.dart';
import 'package:syriapharmacy/features/shipping/domain/models/chosen_shipping_method.dart';
import 'package:syriapharmacy/features/shipping/domain/models/shipping_method_model.dart';
import 'package:syriapharmacy/features/shipping/domain/models/shipping_model.dart';
import 'package:syriapharmacy/features/checkout/domain/models/selected_shipping_type.dart';
import 'package:syriapharmacy/features/shipping/domain/services/shipping_service_interface.dart';
import 'package:syriapharmacy/features/storefront/storefront_change_notifier.dart';
import 'package:syriapharmacy/helper/api_checker.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/main.dart';
import 'package:provider/provider.dart';

class ShippingController extends ChangeNotifier with StorefrontChangeAware {
  final ShippingServiceInterface shippingServiceInterface;
  ShippingController({
    required this.shippingServiceInterface,
    StorefrontChangeNotifier? storefrontChangeNotifier,
  }) {
    followStorefrontChanges(storefrontChangeNotifier);
  }

  List<ChosenShippingMethodModel> _chosenShippingList = [];
  List<ChosenShippingMethodModel> get chosenShippingList => _chosenShippingList;
  List<ShippingModel>? _shippingList;
  List<ShippingModel>? get shippingList => _shippingList;
  List<bool> isSelectedList = [];
  double amount = 0.0;
  bool isSelectAll = true;
  bool _isLoading = false;
  CartModel? cart;
  String? _updateQuantityErrorText;
  String? get addOrderStatusErrorText => _updateQuantityErrorText;
  bool get isLoading => _isLoading;

  Future<List<ShippingMethodModel>>? _waysOfTheShop;

  /// By which ways the shop itself brings an order here and what each costs, asked for once. None
  /// where it does not say.
  Future<List<ShippingMethodModel>> waysOfTheShop() =>
      _waysOfTheShop ??= _askForTheWaysOfTheShop();

  Future<List<ShippingMethodModel>> _askForTheWaysOfTheShop() async {
    final answer = await shippingServiceInterface.getShippingMethod(1, 'admin');
    final Object? ways = answer.response?.data;
    if (answer.response?.statusCode != 200 || ways is! List) {
      _waysOfTheShop = null;
      return const [];
    }
    return [for (final way in ways) ShippingMethodModel.fromJson(way)];
  }

  final List<int> _chosenShippingMethodIndex = [];
  List<int> get chosenShippingMethodIndex => _chosenShippingMethodIndex;

  Future<void> getShippingMethod(
      BuildContext context, List<List<CartModel>> cartProdList) async {
    _isLoading = true;
    Provider.of<CartController>(context, listen: false).getCartDataLoaded();
    List<int?> sellerIdList = [];
    List<String?> sellerTypeList = [];
    List<String?> groupList = [];
    final asked = _shippingList = [];
    for (List<CartModel> element in cartProdList) {
      sellerIdList.add(element[0].sellerId);
      sellerTypeList.add(element[0].sellerIs);
      groupList.add(element[0].cartGroupId);
      _shippingList!.add(ShippingModel(-1, element[0].cartGroupId, []));
    }

    await getChosenShippingMethod(context);
    if (_isForgotten(asked)) return;
    for (int i = 0; i < sellerIdList.length; i++) {
      ApiResponseModel apiResponse = await shippingServiceInterface
          .getShippingMethod(sellerIdList[i], sellerTypeList[i]);
      if (_isForgotten(asked)) return;

      if (apiResponse.response != null &&
          apiResponse.response!.statusCode == 200) {
        List<ShippingMethodModel> shippingMethodList = [];
        apiResponse.response!.data.forEach((shipping) =>
            shippingMethodList.add(ShippingMethodModel.fromJson(shipping)));

        _shippingList![i].shippingMethodList = [];
        _shippingList![i].shippingMethodList!.addAll(shippingMethodList);
        int index = -1;
        int? shipId = -1;
        for (ChosenShippingMethodModel cs in _chosenShippingList) {
          if (cs.cartGroupId == groupList[i]) {
            shipId = cs.shippingMethodId;
            break;
          }
        }
        if (shipId != -1) {
          for (int j = 0;
          j < _shippingList![i].shippingMethodList!.length;
          j++) {
            if (_shippingList![i].shippingMethodList![j].id == shipId) {
              index = j;
              break;
            }
          }
        }
        _shippingList![i].shippingIndex = index;
      } else {
        if (context.mounted) {}
        ApiChecker.checkApi(apiResponse);
      }
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Whether what was [asked] for belongs to a basket the customer has left or that was asked for again since: its answer is nobody's.
  bool _isForgotten(List<ShippingModel> asked) =>
      !identical(asked, _shippingList);

  /// By which ways the shop itself brings the whole basket, and which of them is chosen. Where none is and [takesTheFirst], the first of
  /// them is, so that the customer has nothing to say before ordering; refused, it is left to the customer.
  Future<void> getAdminShippingMethodList(BuildContext context,
      {bool takesTheFirst = false}) async {
    _isLoading = true;
    final cart = Provider.of<CartController>(context, listen: false)
      ..getCartDataLoaded();
    final asked = _shippingList = [];
    await getChosenShippingMethod(context);
    if (_isForgotten(asked)) return;
    ApiResponseModel apiResponse =
    await shippingServiceInterface.getShippingMethod(1, 'admin');
    if (_isForgotten(asked)) return;
    if (apiResponse.response != null &&
        apiResponse.response!.statusCode == 200) {
      _shippingList!.add(ShippingModel(-1, '', []));
      List<ShippingMethodModel> shippingMethodList = [];
      apiResponse.response!.data.forEach((shipping) =>
          shippingMethodList.add(ShippingMethodModel.fromJson(shipping)));

      _shippingList![0].shippingMethodList = [];
      _shippingList![0].shippingMethodList!.addAll(shippingMethodList);
      int index = -1;

      if (_chosenShippingList.isNotEmpty) {
        for (int j = 0; j < _shippingList![0].shippingMethodList!.length; j++) {
          if (_shippingList![0].shippingMethodList![j].id ==
              _chosenShippingList[0].shippingMethodId) {
            index = j;
            break;
          }
        }
      }

      _shippingList![0].shippingIndex = index;

      if (takesTheFirst &&
          index == -1 &&
          shippingMethodList.isNotEmpty &&
          cart.cartList.isNotEmpty) {
        final ApiResponseModel answer = await shippingServiceInterface
            .addShippingMethod(shippingMethodList.first.id, 'all_cart_group');
        if (_isForgotten(asked)) return;
        if (answer.response?.statusCode == 200 &&
            _refusalMessage(answer) == null) {
          await Future.wait(
              [cart.readAgain(), getChosenShippingMethod(Get.context!)]);
          if (_isForgotten(asked)) return;
          _shippingList![0].shippingIndex = 0;
        }
      }
    } else {
      ApiChecker.checkApi(apiResponse);
    }
    _isLoading = false;
    notifyListeners();
  }

  Future<void> getChosenShippingMethod(BuildContext context) async {
    ApiResponseModel apiResponse =
    await shippingServiceInterface.getChosenShippingMethod();
    if (apiResponse.response != null &&
        apiResponse.response!.statusCode == 200) {
      _chosenShippingList = [];
      apiResponse.response!.data.forEach((shipping) => _chosenShippingList
          .add(ChosenShippingMethodModel.fromJson(shipping)));
      notifyListeners();
    } else {
      ApiChecker.checkApi(apiResponse);
    }
    notifyListeners();
  }

  void setSelectedShippingMethod(int? index, int sellerIndex) {
    _shippingList![sellerIndex].shippingIndex = index;
    notifyListeners();
  }

  void initShippingMethodIndexList(int length) {
    _shippingList = [];
    for (int i = 0; i < length; i++) {
      _shippingList!.add(ShippingModel(0, '', null));
    }
  }

  /// The refusal the server sent inside a 200, or null if it sent none.
  ///
  /// Laravel's `response()->json([...])` with no second argument is an HTTP 200, and two branches of
  /// the shipping controller return their validation errors that way.
  String? _refusalMessage(ApiResponseModel apiResponse) {
    final dynamic body = apiResponse.response?.data;
    if (body is! Map) return null;

    final dynamic errors = body['errors'];
    if (errors is List && errors.isNotEmpty) {
      final dynamic first = errors.first;
      if (first is Map && first['message'] != null) {
        return first['message'].toString();
      }
      return first.toString();
    }

    return null;
  }

  /// Where in [shippingList] the ways of a shop's part of the basket stand, or -1 while they are not known. The parts are asked for one after
  /// another and one may have left the basket since, so its place there is not its place in the basket.
  int placeOf(String? cartGroupId) =>
      _shippingList?.indexWhere((ways) => ways.groupId == cartGroupId) ?? -1;

  /// Whether a shop's part of the basket waits for the customer to say how it is sent.
  bool isUnsent(String? cartGroupId) {
    final place = placeOf(cartGroupId);
    return place >= 0 && _shippingList![place].shippingIndex == -1;
  }

  Future addShippingMethod(
      BuildContext context, int? id, String? cartGroupId) async {
    _isLoading = true;
    notifyListeners();
    ApiResponseModel apiResponse =
    await shippingServiceInterface.addShippingMethod(id, cartGroupId);
    // A 200 carrying `errors` is a refusal: choose-for-order answers its own validation failure
    // that way. Announcing it as a success is what let a customer reach checkout with no shipping
    // priced for a seller, so the body is checked rather than the status alone.
    final String? refusal = _refusalMessage(apiResponse);

    if (apiResponse.response != null &&
        apiResponse.response!.statusCode == 200 &&
        refusal == null) {
      await Future.wait([
        Provider.of<CartController>(Get.context!, listen: false).readAgain(),
        getChosenShippingMethod(Get.context!),
      ]);
      if (context.mounted) Navigator.pop(context);
      showCustomSnackBarWidget(
          getTranslated('shipping_method_added_successfully', Get.context!),
          Get.context!,
          snackBarType: SnackBarType.success);
    } else {
      if (context.mounted) Navigator.pop(context);
      if (refusal != null) {
        showCustomSnackBarWidget(refusal, Get.context!,
            snackBarType: SnackBarType.error);
      } else {
        ApiChecker.checkApi(apiResponse);
      }
    }
    _isLoading = false;
    notifyListeners();
  }

  /// The customer is on another storefront, whose cart is another cart: the shipping methods offered per cart group, and the ones chosen,
  /// belong to the cart they left. The checkout asks for them again when it is opened.
  @override
  Future<void> onStorefrontChanged(StorefrontChange change) async {
    _chosenShippingList = [];
    _shippingList = null;
    isSelectedList = [];
    amount = 0.0;
    isSelectAll = true;
    cart = null;
    _updateQuantityErrorText = null;
    _isLoading = false;
    _chosenShippingMethodIndex.clear();
    _selectedShippingType = null;
    _selectedShippingTypeList.clear();
    _waysOfTheShop = null;
    notifyListeners();
  }

  String? _selectedShippingType;
  String? get selectedShippingType => _selectedShippingType;

  final List<SelectedShippingType> _selectedShippingTypeList = [];
  List<SelectedShippingType> get selectedShippingTypeList =>
      _selectedShippingTypeList;
}