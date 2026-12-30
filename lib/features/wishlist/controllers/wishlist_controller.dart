import 'package:flutter/foundation.dart';
import 'package:syriapharmacy/data/model/api_response.dart';
import 'package:syriapharmacy/features/wishlist/domain/models/wishlist_model.dart';
import 'package:syriapharmacy/features/storefront/storefront_change_notifier.dart';
import 'package:syriapharmacy/features/storefront/storefront_scope.dart';
import 'package:syriapharmacy/features/wishlist/domain/services/wishlist_service_interface.dart';
import 'package:syriapharmacy/helper/api_checker.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/main.dart';
import 'package:syriapharmacy/common/basewidget/show_custom_snakbar_widget.dart';

class WishListController extends ChangeNotifier with StorefrontChangeAware {
  final WishlistServiceInterface? wishlistServiceInterface;
  WishListController({
    required this.wishlistServiceInterface,
    StorefrontChangeNotifier? storefrontChangeNotifier,
  }) {
    followStorefrontChanges(storefrontChangeNotifier);
  }

  final bool _isLoading = false;
  bool get isLoading => _isLoading;
  List<WishlistModel>? _wishList;
  List<WishlistModel>? get wishList => _wishList;
  List<int> addedIntoWish = [];

  /// The products whose heart the server has been asked about and has not answered for yet. Leaving a
  /// storefront or an account starts a new set, so an answer that comes after it is recognised.
  Set<int> _asked = {};

  /// What the shopper looks for among the products they keep; nothing where they see all of them.
  String _lookedFor = '';

  /// The product the shopper has just put on the wishlist, once the server said it is there.
  int? _justAdded;
  int? get justAdded => _justAdded;

  /// What was taken from the list last. Its place offers it again until it is back or the list is asked for anew.
  WishlistModel? _takenAway;
  WishlistModel? get takenAway => _isKept(_takenAway) ? null : _takenAway;

  bool _isKept(WishlistModel? wish) =>
      _wishList?.any((kept) => kept.productId == wish?.productId) ?? true;

  /// Whether the server has not answered yet for the heart of this product.
  bool isAsked(int? productID) => _asked.contains(productID);

  void addWishList(int? productID) async {
    if (!_asked.add(productID!)) return;
    final asked = _asked;
    ApiResponseModel apiResponse =
        await wishlistServiceInterface!.add(productID);
    asked.remove(productID);
    if (apiResponse.response != null &&
        apiResponse.response!.statusCode == 200) {
      if (identical(asked, _asked) && !addedIntoWish.contains(productID)) {
        addedIntoWish.add(productID);
        _justAdded = productID;
      }
      if (_takenAway?.productId == productID) _fetch(_lookedFor);
      showCustomSnackBarWidget(
          getTranslated("successfully_added_to_wishlist", Get.context!),
          Get.context!,
          snackBarType: SnackBarType.success);
    } else {
      showCustomSnackBarWidget(apiResponse.error.toString(), Get.context!,
          snackBarType: SnackBarType.warning);
    }
    notifyListeners();
  }

  void removeWishList(int? productID, {int? index}) async {
    if (!_asked.add(productID!)) return;
    final asked = _asked;
    final wish =
        _wishList?.where((wish) => wish.productId == productID).firstOrNull;
    ApiResponseModel apiResponse =
        await wishlistServiceInterface!.delete(productID);
    asked.remove(productID);
    if (apiResponse.response != null &&
        apiResponse.response!.statusCode == 200) {
      if (identical(asked, _asked)) {
        addedIntoWish.remove(productID);
        if (_justAdded == productID) _justAdded = null;
        _takenAway = wish;
      }
      _fetch(_lookedFor);
      showCustomSnackBarWidget(
          getTranslated("successfully_removed_from_wishlist", Get.context!),
          Get.context!,
          snackBarType: SnackBarType.success);
    } else {
      showCustomSnackBarWidget(apiResponse.error.toString(), Get.context!,
          snackBarType: SnackBarType.warning);
    }
    notifyListeners();
  }

  Future<void> getWishList(String searchText,
      {bool clearSearch = false}) async {
    _takenAway = null;
    if (clearSearch) {
      _wishList = null;
      notifyListeners();
    }
    await _fetch(searchText);
  }

  /// The same again, with the words that are in the field. What was taken away last can still be put back.
  Future<void> refresh() => _fetch(_lookedFor);

  Future<void> _fetch(String searchText) async {
    final String? storefront = StorefrontScope.current;
    _lookedFor = searchText;
    ApiResponseModel apiResponse =
        await wishlistServiceInterface!.getWishList(search: searchText);

    // The wishlist is kept per storefront: the answer of the storefront the customer has left is never shown as the wishlist of the one
    // they are on.
    if (!StorefrontScope.isCurrent(storefront)) return;
    // Something else is looked for by now.
    if (searchText != _lookedFor) return;

    if (apiResponse.response != null &&
        apiResponse.response!.statusCode == 200) {
      _wishList = [
        for (final wish in apiResponse.response?.data)
          WishlistModel.fromJson(wish)
      ];
      // What was looked for is only a part of what is kept: the other hearts stay as they are.
      if (searchText.isEmpty) {
        addedIntoWish = [for (final wish in _wishList!) wish.productId!];
      }
    } else {
      ApiChecker.checkApi(apiResponse);
    }
    notifyListeners();
  }

  /// The customer is on another storefront, which has a wishlist of its own. A guest has none to ask for, and asking would sign them out.
  @override
  Future<void> onStorefrontChanged(StorefrontChange change) async {
    _wishList = change.signedIn ? null : [];
    addedIntoWish = [];
    _asked = {};
    _justAdded = null;
    _takenAway = null;
    notifyListeners();

    if (change.signedIn) {
      await getWishList('');
    }
  }

  void emptyWishList() {
    _wishList = [];
    addedIntoWish = [];
    _asked = {};
    _justAdded = null;
    _takenAway = null;
    notifyListeners();
  }
}
