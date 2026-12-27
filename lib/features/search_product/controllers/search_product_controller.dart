import 'package:flutter/material.dart';
import 'package:syriapharmacy/data/model/api_response.dart';
import 'package:syriapharmacy/features/compare/controllers/compare_controller.dart';
import 'package:syriapharmacy/features/product/domain/models/product_model.dart';
import 'package:syriapharmacy/features/search_product/domain/models/author_model.dart';
import 'package:syriapharmacy/features/search_product/domain/models/suggestion_product_model.dart';
import 'package:syriapharmacy/features/search_product/domain/services/search_product_service_interface.dart';
import 'package:syriapharmacy/features/storefront/storefront_change_notifier.dart';
import 'package:syriapharmacy/helper/api_checker.dart';
import 'package:syriapharmacy/main.dart';
import 'package:syriapharmacy/utill/app_constants.dart';
import 'package:provider/provider.dart';

import '../../../services/meta_tracking_service.dart';

class SearchProductController with ChangeNotifier, StorefrontChangeAware {
  final SearchProductServiceInterface? searchProductServiceInterface;
  SearchProductController({
    required this.searchProductServiceInterface,
    StorefrontChangeNotifier? storefrontChangeNotifier,
  }) {
    followStorefrontChanges(storefrontChangeNotifier);
  }

  int _filterIndex = 0;
  List<String> _historyList = [];
  List<AuthorModel>? _authorsList;
  List<AuthorModel>? _publishingHouseList;
  List<AuthorModel>? _sellerAuthorsList;
  List<AuthorModel>? _sellerPublishingHouseList;

  int get filterIndex => _filterIndex;
  List<String> get historyList => _historyList;
  List<AuthorModel>? get authorsList => _authorsList;
  List<AuthorModel>? get publishingHouseList => _publishingHouseList;
  List<AuthorModel>? get sellerAuthorsList => _sellerAuthorsList;
  List<AuthorModel>? get sellerPublishingHouseList =>
      _sellerPublishingHouseList;

  final List<int> _selectedAuthorIds = [];
  List<int> get selectedAuthorIds => _selectedAuthorIds;

  final List<int> _publishingHouseIds = [];
  List<int> get publishingHouseIds => _publishingHouseIds;

  List<int> _selectedSellerAuthorIds = [];
  List<int> get selectedSellerAuthorIds => _selectedSellerAuthorIds;

  List<int> _sellerPublishingHouseIds = [];
  List<int> get sellerPublishingHouseIds => _sellerPublishingHouseIds;

  double minPriceForFilter = AppConstants.minFilter;
  double maxPriceForFilter = AppConstants.maxFilter;

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  int _productTypeIndex = 0;
  int get productTypeIndex => _productTypeIndex;

  String? _minPrice;
  String? get minPrice => _minPrice;

  String? _maxPrice;
  String? get maxPrice => _maxPrice;

  void setMinMaxPriceForFilter(RangeValues currentRangeValues) {
    minPriceForFilter = currentRangeValues.start;
    maxPriceForFilter = currentRangeValues.end;
    notifyListeners();
  }

  bool _isFilterApplied = false;
  bool _isSortingApplied = false;

  bool get isFilterApplied => _isFilterApplied;
  bool get isSortingApplied => _isSortingApplied;

  void setFilterApply(
      {bool? isFiltered, bool? isSorted, bool isUpdate = true}) {
    if (isFiltered != null) {
      _isFilterApplied = isFiltered;
    }

    if (isSorted != null) {
      _isSortingApplied = isSorted;
    }

    if (isFiltered != null && isSorted != null && isFiltered && isSorted) {
      _minPrice = null;
      _maxPrice = null;
    }

    if (isUpdate) {
      notifyListeners();
    }
  }

  String sortText = 'low-high';
  void setFilterIndex(int index) {
    _filterIndex = index;
    if (index == 0) {
      sortText = 'default';
    } else if (index == 1) {
      sortText = 'latest';
    } else if (index == 2) {
      sortText = 'a-z';
    } else if (index == 3) {
      sortText = 'z-a';
    } else if (index == 4) {
      sortText = 'low-high';
    } else if (index == 5) {
      sortText = 'high-low';
    }
    notifyListeners();
  }

  double minFilterValue = 0;
  double maxFilterValue = 0;
  void setFilterValue(double min, double max) {
    minFilterValue = min;
    maxFilterValue = max;
  }

  bool _isClear = true;
  bool get isClear => _isClear;

  /// Bumped whenever a new first page is requested. A page that returns for an
  /// older query is dropped instead of being appended to the new query's list —
  /// which used to splice one sort's results onto another's and skip a page.
  int _searchGeneration = 0;

  void cleanSearchProduct({bool notify = false}) {
    _isLoading = false;
    // searchedProduct = ProductModel(products: []);
    searchedProduct = null;
    minFilterValue = 0;
    maxFilterValue = 0;
    _isClear = true;
    if (notify) {
      notifyListeners();
    }
  }

  ProductModel? searchedProduct;
  Future searchProduct(
      {required String query,
      // The search SCREEN owns the text field; a category page running the same
      // filter endpoint must not rewrite what the shopper typed over there.
      bool updateSearchField = true,
      String? categoryIds,
      String? brandIds,
      String? authorIds,
      String? publishingIds,
      String? sort,
      String? priceMin,
      String? priceMax,
      required int offset}) async {
    if (query.isNotEmpty && updateSearchField) {
      searchController.text = query;
    }

    if (offset == 1) {
      _isLoading = true;
      _searchGeneration++;
      notifyListeners();
    }
    final int generation = _searchGeneration;

    ApiResponseModel apiResponse =
        await searchProductServiceInterface!.getSearchProductList(
            query,
            categoryIds,
            brandIds,
            authorIds,
            publishingIds,
            sort,
            priceMin,
            priceMax,
            offset,
            _productTypeIndex == 0
                ? 'all'
                : _productTypeIndex == 1
                    ? 'physical'
                    : 'digital');
    if (apiResponse.response != null &&
        apiResponse.response!.statusCode == 200) {
      if (offset == 1) {
        searchedProduct = null;
        if (ProductModel.fromJson(apiResponse.response!.data).products !=
            null) {
          searchedProduct = ProductModel.fromJson(apiResponse.response!.data);

          // ✅ Meta Tracking: Search event
          if (query.isNotEmpty) {
            MetaTrackingService().logSearch(searchString: query);
          }

          if (searchedProduct?.minPrice != null) {
            minFilterValue = searchedProduct!.minPrice!;
            _minPrice = searchedProduct!.minPrice!.toString();
          }
          if (searchedProduct?.maxPrice != null) {
            maxFilterValue = searchedProduct!.maxPrice!;
            _maxPrice = searchedProduct!.maxPrice!.toString();
          }

          if (priceMax != null && priceMax.isNotEmpty) {
            _maxPrice = priceMax;
            maxFilterValue = double.tryParse(priceMax) ?? 0;
          }

          if (priceMin != null && priceMin.isNotEmpty) {
            _minPrice = priceMin;
            minFilterValue = double.tryParse(priceMin) ?? 0;
          }
        }
        if (offset == 1) {
          _isLoading = false;
          notifyListeners();
        }
      } else {
        // The query moved on while this page was in flight.
        if (generation != _searchGeneration) return;
        if (ProductModel.fromJson(apiResponse.response!.data).products !=
            null) {
          searchedProduct?.products?.addAll(
              ProductModel.fromJson(apiResponse.response!.data).products!);
          searchedProduct?.offset =
              (ProductModel.fromJson(apiResponse.response!.data).offset);
          searchedProduct?.totalSize =
              (ProductModel.fromJson(apiResponse.response!.data).totalSize);
        }
      }
    } else {
      // A request that never arrived must still end the loading state: this flag
      // outlives the screen (the controller is built once at the app root), so
      // leaving it raised strands every search UI in a shimmer for the rest of
      // the session — with no way back, since a shimmer hides its own retry.
      _isLoading = false;
      // A first page that failed has no results; keeping the previous query's
      // would show them as if they answered the new one.
      if (offset == 1) searchedProduct = null;
      ApiChecker.checkApi(apiResponse);
    }
    notifyListeners();
  }

  TextEditingController searchController = TextEditingController();
  FocusNode searchFocusNode = FocusNode();

  SuggestionModel? suggestionModel;
  List<String> nameList = [];
  List<int> idList = [];
  int _namesAsked = 0;

  /// The names the shop answers to [written]. An answer that comes after a later question is not kept.
  Future<List<String>> namesLike(String written) async {
    if (written.isEmpty) return const [];
    final asked = ++_namesAsked;
    final ApiResponseModel answer =
        await searchProductServiceInterface!.getSearchProductName(written);
    if (asked != _namesAsked || answer.response?.statusCode != 200) {
      return const [];
    }

    suggestionModel = SuggestionModel.fromJson(answer.response?.data);
    final found = suggestionModel?.products ?? [];
    nameList = [for (final product in found) product.name ?? ''];
    idList = [for (final product in found) product.id!];
    return nameList.toSet().toList();
  }

  void initHistoryList() {
    _historyList = [];
    _historyList
        .addAll(searchProductServiceInterface!.getSavedSearchProductName());
  }

  int selectedSearchedProductId = 0;
  void setSelectedProductId(String name, int? compareId) {
    final place = nameList.indexOf(name);
    if (place < 0) return;
    selectedSearchedProductId = idList[place];
    if (compareId != null) {
      Provider.of<CompareController>(Get.context!, listen: false)
          .replaceCompareList(compareId, selectedSearchedProductId);
    } else {
      Provider.of<CompareController>(Get.context!, listen: false)
          .addCompareList(selectedSearchedProductId);
    }
    notifyListeners();
  }

  void saveSearchAddress(String searchAddress) async {
    searchProductServiceInterface!.saveSearchProductName(searchAddress);
    if (!_historyList.contains(searchAddress)) {
      _historyList.add(searchAddress);
    }
    notifyListeners();
  }

  void removeSearchAddress(int? index) async {
    _historyList.removeAt(index!);
    searchProductServiceInterface!.clearSavedSearchProductName();
    for (int i = 0; i < _historyList.length; i++) {
      searchProductServiceInterface!.saveSearchProductName(_historyList[i]);
    }
    notifyListeners();
  }

  void clearSearchAddress() async {
    searchProductServiceInterface!.clearSavedSearchProductName();
    _historyList = [];
    notifyListeners();
  }

  void setInitialFilerData() {
    _filterIndex = 0;
  }

  Future<void> getAuthorList(String? slug) async {
    ApiResponseModel apiResponse =
        await searchProductServiceInterface!.getAuthorList(slug);

    if (slug != null &&
        apiResponse.response != null &&
        apiResponse.response!.statusCode == 200) {
      _sellerAuthorsList = [];

      apiResponse.response!.data.forEach((author) {
        _sellerAuthorsList!.add(AuthorModel.fromJson(author));
      });
    } else if (apiResponse.response != null &&
        apiResponse.response!.statusCode == 200) {
      _authorsList = [];

      apiResponse.response!.data.forEach((author) {
        _authorsList!.add(AuthorModel.fromJson(author));
      });
    }
    notifyListeners();
  }

  Future<void> getPublishingHouseList(String? slug) async {
    ApiResponseModel apiResponse =
        await searchProductServiceInterface!.getPublishingHouse(slug);
    if (slug != null &&
        apiResponse.response != null &&
        apiResponse.response!.statusCode == 200) {
      _sellerPublishingHouseList = [];
      apiResponse.response!.data.forEach((house) {
        _sellerPublishingHouseList!.add(AuthorModel.fromJson(house));
      });
    } else if (apiResponse.response != null &&
        apiResponse.response!.statusCode == 200) {
      _publishingHouseList = [];
      apiResponse.response?.data.forEach((house) {
        _publishingHouseList?.add(AuthorModel.fromJson(house));
      });
    }
    notifyListeners();
  }

  void checkedToggleAuthors(int index, bool formShop) {
    if (formShop) {
      _sellerAuthorsList![index].isChecked =
          !_sellerAuthorsList![index].isChecked!;

      if (_sellerAuthorsList![index].isChecked ?? false) {
        if (!_selectedSellerAuthorIds.contains(_sellerAuthorsList![index].id)) {
          _selectedSellerAuthorIds.add(_sellerAuthorsList![index].id!);
        }
      } else {
        _selectedSellerAuthorIds.remove(_sellerAuthorsList![index].id!);
      }
    } else {
      _authorsList![index].isChecked = !_authorsList![index].isChecked!;

      if (_authorsList![index].isChecked ?? false) {
        if (!_selectedAuthorIds.contains(_authorsList![index].id)) {
          _selectedAuthorIds.add(_authorsList![index].id!);
        }
      } else {
        _selectedAuthorIds.remove(_authorsList![index].id!);
      }
    }
    notifyListeners();
  }

  void checkedTogglePublishingHouse(int index, bool fromShop,
      {bool fromHomePage = false}) {
    if (fromHomePage) {
      _sellerPublishingHouseIds = [];
      _publishingHouseList?.map((house) {
        house.isChecked = false;
      }).toList();
    }

    if (fromShop) {
      _sellerPublishingHouseList![index].isChecked =
          !_sellerPublishingHouseList![index].isChecked!;

      if (_sellerPublishingHouseList![index].isChecked ?? false) {
        if (!_sellerPublishingHouseIds
            .contains(_sellerPublishingHouseList![index].id!)) {
          _sellerPublishingHouseIds.add(_sellerPublishingHouseList![index].id!);
        }
      } else {
        _sellerPublishingHouseIds
            .remove(_sellerPublishingHouseList![index].id!);
      }
    } else {
      _publishingHouseList![index].isChecked =
          !_publishingHouseList![index].isChecked!;
      if (_publishingHouseList![index].isChecked ?? false) {
        if (!_publishingHouseIds.contains(_publishingHouseList![index].id)) {
          _publishingHouseIds.add(_publishingHouseList![index].id!);
        }
      } else {
        _publishingHouseIds.remove(_publishingHouseList![index].id!);
      }
    }
    notifyListeners();
  }

  void setProductTypeIndex(int index, bool notify) {
    _productTypeIndex = index;
    if (notify) {
      notifyListeners();
    }
  }

  void clearSellerAuthorHouse() {
    _selectedSellerAuthorIds = [];
    _sellerAuthorsList = [];
    _sellerPublishingHouseList = [];
    _sellerPublishingHouseIds = [];
  }

  /// The customer is on another storefront: the products a search found, the suggestions it made and the authors and publishing houses
  /// to filter by belong to the one they left. The authors and publishing houses the dashboard loaded are loaded again. What the customer
  /// typed in earlier searches is theirs, not the storefront's, and stays.
  @override
  Future<void> onStorefrontChanged(StorefrontChange change) async {
    final bool hadAuthors = _authorsList != null;
    final bool hadPublishingHouses = _publishingHouseList != null;

    searchedProduct = null;
    suggestionModel = null;
    nameList = [];
    idList = [];
    _authorsList = null;
    _publishingHouseList = null;
    _sellerAuthorsList = null;
    _sellerPublishingHouseList = null;
    _selectedAuthorIds.clear();
    _publishingHouseIds.clear();
    _selectedSellerAuthorIds = [];
    _sellerPublishingHouseIds = [];
    notifyListeners();

    await Future.wait(<Future<void>>[
      if (hadAuthors) getAuthorList(null),
      if (hadPublishingHouses) getPublishingHouseList(null),
    ]);
  }

  Future<void> resetChecked(String? slug, bool fromShop) async {
    if (fromShop) {
      getAuthorList(slug);
      getPublishingHouseList(slug);
    } else {
      getAuthorList(null);
      getPublishingHouseList(null);
    }
  }
}
