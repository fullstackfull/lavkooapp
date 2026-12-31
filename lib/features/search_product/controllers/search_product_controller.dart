import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:syriapharmacy/common/narrowing/further_questions.dart';
import 'package:syriapharmacy/common/narrowing/narrowing.dart';
import 'package:syriapharmacy/data/model/api_response.dart';
import 'package:syriapharmacy/features/product/domain/models/product_model.dart';
import 'package:syriapharmacy/features/search_product/domain/models/author_model.dart';
import 'package:syriapharmacy/features/search_product/domain/models/suggested_product.dart';
import 'package:syriapharmacy/features/search_product/domain/services/search_product_service_interface.dart';
import 'package:syriapharmacy/features/storefront/storefront_change_notifier.dart';
import 'package:syriapharmacy/helper/api_checker.dart';
import 'package:syriapharmacy/services/meta_tracking_service.dart';

class SearchProductController with ChangeNotifier, StorefrontChangeAware {
  final SearchProductServiceInterface? searchProductServiceInterface;
  SearchProductController({
    required this.searchProductServiceInterface,
    StorefrontChangeNotifier? storefrontChangeNotifier,
  }) {
    followStorefrontChanges(storefrontChangeNotifier);
  }

  List<String> _historyList = [];
  List<AuthorModel>? _authorsList;
  List<AuthorModel>? _publishingHouseList;
  List<AuthorModel>? _sellerAuthorsList;
  List<AuthorModel>? _sellerPublishingHouseList;

  /// What was looked for before, the oldest first.
  List<String> get historyList => _historyList;
  List<AuthorModel>? get authorsList => _authorsList;
  List<AuthorModel>? get publishingHouseList => _publishingHouseList;
  List<AuthorModel>? get sellerAuthorsList => _sellerAuthorsList;
  List<AuthorModel>? get sellerPublishingHouseList =>
      _sellerPublishingHouseList;

  /// The products the shop has for [query] among those [narrowing] leaves, one part of the list at a time. Null where it does not answer.
  Future<ProductModel?> productsFor({
    required String query,
    required Narrowing narrowing,
    required int offset,
  }) async {
    final ApiResponseModel answer = await searchProductServiceInterface!
        .getSearchProductList(
            query,
            narrowing.askedCategories,
            narrowing.askedBrands,
            narrowing.askedAuthors,
            narrowing.askedHouses,
            narrowing.order.asked,
            narrowing.askedLeast,
            narrowing.askedMost,
            offset,
            narrowing.kind.asked,
            further: narrowing.askedFurther);
    if (answer.response?.statusCode != 200) {
      ApiChecker.checkApi(answer);
      return null;
    }
    if (offset == 1 && query.isNotEmpty) {
      MetaTrackingService().logSearch(searchString: query);
    }

    return ProductModel.fromJson(answer.response!.data);
  }

  FurtherQuestions _further = const FurtherQuestions();
  Map<String, String>? _furtherAskedOf;

  /// What the list that was asked about last can be narrowed by further.
  FurtherQuestions get further => _further;

  /// Asks what the products for [query] can be narrowed by. The list is known by what it is of, not by what was chosen in it.
  Future<void> askWhatNarrows(
      {String query = '',
      Narrowing narrowing = const Narrowing(),
      String? offer}) async {
    final list = {
      if (query.isNotEmpty) 'search': base64.encode(utf8.encode(query)),
      if (offer != null) 'offer_type': offer,
      'category': jsonEncode(narrowing.within),
      'brand': jsonEncode([if (narrowing.ofBrand case final brand?) brand]),
    };
    if (mapEquals(list, _furtherAskedOf)) return;
    _furtherAskedOf = list;
    _further = const FurtherQuestions();
    notifyListeners();

    final ApiResponseModel answer =
        await searchProductServiceInterface!.getFurtherQuestions(list);
    if (!identical(list, _furtherAskedOf)) return;
    if (answer.response?.data case final Map<String, dynamic> told
        when answer.response?.statusCode == 200) {
      _further = FurtherQuestions.fromJson(told);
      notifyListeners();
    } else {
      _furtherAskedOf = null;
    }
  }

  int _namesAsked = 0;

  /// The products whose names the shop answers to [written], each name once. An answer that comes after a later question is not kept.
  Future<List<SuggestedProduct>> namesLike(String written) async {
    if (written.isEmpty) return const [];
    final asked = ++_namesAsked;
    final ApiResponseModel answer =
        await searchProductServiceInterface!.getSearchProductName(written);
    if (asked != _namesAsked || answer.response?.statusCode != 200) {
      return const [];
    }
    final names = <String>{};

    return [
      for (final one in answer.response?.data['products'] ?? const [])
        if (names.add(one['name'] ?? '')) SuggestedProduct.fromJson(one)
    ];
  }

  /// The products themselves behind the names the shop answered, by their numbers. Empty where it does not say.
  Future<Map<int, Product>> productsBehind(List<int> ids) async {
    if (ids.isEmpty) return const {};
    final ApiResponseModel answer =
        await searchProductServiceInterface!.getProductsByIds(ids);
    if (answer.response?.statusCode != 200) return const {};

    return {
      for (final told in answer.response?.data['products'] ?? const [])
        told['id'] as int: Product.fromJson(told)
    };
  }

  void initHistoryList() {
    _historyList = [
      ...searchProductServiceInterface!.getSavedSearchProductName()
    ];
  }

  /// Keeps what was looked for. What was looked for before becomes the last again.
  void saveSearchAddress(String searchAddress) => _keep([
        for (final words in _historyList)
          if (words != searchAddress) words,
        searchAddress,
      ]);

  void removeSearchAddress(String searchAddress) => _keep([
        for (final words in _historyList)
          if (words != searchAddress) words
      ]);

  void clearSearchAddress() => _keep([]);

  void _keep(List<String> history) {
    _historyList = history;
    searchProductServiceInterface!.clearSavedSearchProductName();
    for (final words in history) {
      searchProductServiceInterface!.saveSearchProductName(words);
    }
    notifyListeners();
  }

  /// Who wrote the shop's books, or with [slug] those of one seller.
  Future<void> getAuthorList(String? slug) async {
    final names =
        _names(await searchProductServiceInterface!.getAuthorList(slug));
    if (names != null) {
      slug == null ? _authorsList = names : _sellerAuthorsList = names;
    }
    notifyListeners();
  }

  Future<void> getPublishingHouseList(String? slug) async {
    final names =
        _names(await searchProductServiceInterface!.getPublishingHouse(slug));
    if (names != null) {
      slug == null
          ? _publishingHouseList = names
          : _sellerPublishingHouseList = names;
    }
    notifyListeners();
  }

  static List<AuthorModel>? _names(ApiResponseModel answer) =>
      answer.response?.statusCode == 200
          ? [
              for (final one in answer.response!.data as List)
                AuthorModel.fromJson(one)
            ]
          : null;

  void clearSellerAuthorHouse() {
    _sellerAuthorsList = [];
    _sellerPublishingHouseList = [];
  }

  /// The customer is on another storefront: the authors and publishing houses to narrow by belong to the one they left. Those the
  /// dashboard loaded are loaded again. What the customer typed in earlier searches is theirs, not the storefront's, and stays.
  @override
  Future<void> onStorefrontChanged(StorefrontChange change) async {
    final bool hadAuthors = _authorsList != null;
    final bool hadPublishingHouses = _publishingHouseList != null;

    _authorsList = null;
    _publishingHouseList = null;
    _sellerAuthorsList = null;
    _sellerPublishingHouseList = null;
    _further = const FurtherQuestions();
    _furtherAskedOf = null;
    notifyListeners();

    await Future.wait(<Future<void>>[
      if (hadAuthors) getAuthorList(null),
      if (hadPublishingHouses) getPublishingHouseList(null),
    ]);
  }
}
