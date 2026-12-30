import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/enums/data_source_enum.dart';
import 'package:syriapharmacy/data/model/api_response.dart';
import 'package:syriapharmacy/data/model/image_full_url.dart';
import 'package:syriapharmacy/features/category/domain/models/category_model.dart';
import 'package:syriapharmacy/features/category/domain/services/category_service_interface.dart';
import 'package:syriapharmacy/features/storefront/storefront_change_notifier.dart';
import 'package:syriapharmacy/features/storefront/storefront_scope.dart';
import 'package:syriapharmacy/helper/api_checker.dart';
import 'package:syriapharmacy/helper/data_sync_helper.dart';
import 'package:syriapharmacy/features/banner/domain/models/banner_model.dart';

class CategoryController extends ChangeNotifier with StorefrontChangeAware {
  final CategoryServiceInterface? categoryServiceInterface;
  CategoryController({
    required this.categoryServiceInterface,
    StorefrontChangeNotifier? storefrontChangeNotifier,
  }) {
    followStorefrontChanges(storefrontChangeNotifier);
  }

  final List<CategoryModel> _categoryList = [];
  final List<CategoryModel> _sellerWiseCategoryList = [];

  final Map<int, String?> _categoryBannerMap = {};

  /// The whole banner a category page resolved — image, title and its action —
  /// so the hero can be tapped like any other banner in the app.
  final Map<int, BannerModel> _categoryHeroMap = {};
  final Map<int, List<SubCategory>> _categorySubCategoriesMap = {};
  final Set<int> _loadingHeaderCategories = {};

  List<CategoryModel> get categoryList => _categoryList;
  List<CategoryModel> get sellerWiseCategoryList => _sellerWiseCategoryList;

  /// The departments that lead somewhere: a door behind which the shop counts nothing is not shown.
  List<CategoryModel> get departments => [
        for (final category in _categoryList)
          if (category.totalProductCount != 0) category
      ];

  /// The picture of the category with this [id], also of one inside another; null where the shop sent none.
  String? pictureOf(int? id) {
    if (id == null) return null;
    for (final category in _categoryList) {
      if (category.id == id) return _written(category.displayImageUrl);
      for (final inner in category.subCategories ?? const <SubCategory>[]) {
        if (inner.id == id) return _written(inner.displayImageUrl);
      }
    }
    return null;
  }

  static String? _written(String? address) =>
      (address ?? '').isEmpty ? null : address;

  String? getBannerForCategory(int? categoryId) {
    if (categoryId == null) return null;
    return _categoryBannerMap[categoryId];
  }

  /// The category's hero banner, or null when neither it nor an ancestor has one.
  BannerModel? getCategoryHero(int? categoryId) {
    if (categoryId == null) return null;
    return _categoryHeroMap[categoryId];
  }

  /// Whether this category's header has been asked for at all — so a caller can
  /// tell "no banner" apart from "not fetched yet".
  bool hasHeaderFor(int? categoryId) =>
      categoryId != null && _categorySubCategoriesMap.containsKey(categoryId);

  List<SubCategory>? getSubCategoriesForCategory(int? categoryId) {
    if (categoryId == null) return null;
    return _categorySubCategoriesMap[categoryId];
  }

  bool isHeaderLoading(int? categoryId) {
    if (categoryId == null) return false;
    return _loadingHeaderCategories.contains(categoryId);
  }

  Future<void> getCategoryPageHeaderData(int categoryId) async {
    if (_categoryBannerMap.containsKey(categoryId) &&
        _categorySubCategoriesMap.containsKey(categoryId)) {
      return;
    }
    if (_loadingHeaderCategories.contains(categoryId)) return;

    _loadingHeaderCategories.add(categoryId);
    notifyListeners();

    final String? storefront = StorefrontScope.current;
    ApiResponseModel apiResponse =
        await categoryServiceInterface!.getCategoryPageHeader(categoryId);

    // The header of a category of the storefront the customer has left is not kept.
    if (!StorefrontScope.isCurrent(storefront)) return;

    if (apiResponse.response != null &&
        apiResponse.response!.statusCode == 200) {
      try {
        final data = apiResponse.response!.data;

        // البانر: الصورة المخصّصة للموبايل أولاً، وإلا صورة الويب — وإلا فلا
        // بانر إطلاقاً. القسم بلا بانر خاص يرث بانر أقرب أصل من الخادم.
        if (data['banner'] != null) {
          final bannerData = data['banner'];
          final BannerModel hero = BannerModel.fromJson(bannerData);

          String? heroPath;
          for (final candidate in [
            bannerData['mobile_photo_full_url'],
            bannerData['photo_full_url'],
          ]) {
            if (candidate == null) continue;
            final image = ImageFullUrl.fromJson(candidate);
            if (image.status == 200 && (image.path?.isNotEmpty ?? false)) {
              heroPath = image.path;
              break;
            }
          }

          if (heroPath != null) {
            _categoryBannerMap[categoryId] = heroPath;
            _categoryHeroMap[categoryId] = hero;
          }
        }

        if (data['sub_categories'] != null) {
          final List<SubCategory> subCats = [];
          data['sub_categories'].forEach((v) {
            subCats.add(SubCategory.fromJson(v));
          });
          _categorySubCategoriesMap[categoryId] = subCats;
        }

        // ✅ تحديث الـ CategoryModel في القائمة
        final int catIndex =
            _categoryList.indexWhere((c) => c.id == categoryId);
        if (catIndex != -1) {
          final cat = _categoryList[catIndex];
          if (_categoryBannerMap[categoryId] != null) {
            cat.bannerFullUrl = ImageFullUrl(
                key: '', path: _categoryBannerMap[categoryId], status: 200);
          }
          // The header's sub_categories carry NO sub-sub level (the endpoint sends id, name,
          // icon and count only). The category LIST already loaded the full tree — overwriting
          // it here was why sub-subs flashed on screen and then vanished the moment this fetch
          // landed. The header copy stands in only when the list brought nothing.
          if ((cat.subCategories == null || cat.subCategories!.isEmpty) &&
              _categorySubCategoriesMap[categoryId] != null &&
              _categorySubCategoriesMap[categoryId]!.isNotEmpty) {
            cat.subCategories = _categorySubCategoriesMap[categoryId];
          }
        }
      } catch (e) {
        debugPrint('Error parsing category page header: $e');
      }
    } else {
      ApiChecker.checkApi(apiResponse);
    }

    _loadingHeaderCategories.remove(categoryId);
    notifyListeners();
  }

  Future<void> getCategoryList(bool reload) async {
    if (_categoryList.isEmpty || reload) {
      await DataSyncHelper.fetchAndSyncData(
        isHeld: _categoryList.isNotEmpty,
        fetchFromLocal: () =>
            categoryServiceInterface!.getList(source: DataSourceEnum.local),
        fetchFromClient: () =>
            categoryServiceInterface!.getList(source: DataSourceEnum.client),
        onResponse: (data, source) {
          if (data != null) {
            _categoryList.clear();

            data.forEach((category) =>
                _categoryList.add(CategoryModel.fromJson(category)));
            notifyListeners();
          }
        },
      );
    }
  }

  Future<void> getSellerWiseCategoryList(String slug) async {
    ApiResponseModel apiResponse =
        await categoryServiceInterface!.getSellerWiseCategoryList(slug);

    if (apiResponse.response != null &&
        apiResponse.response!.statusCode == 200) {
      _sellerWiseCategoryList.clear();
      apiResponse.response!.data.forEach((category) =>
          _sellerWiseCategoryList.add(CategoryModel.fromJson(category)));
    } else {
      ApiChecker.checkApi(apiResponse);
    }

    notifyListeners();
  }

  /// The customer is on another storefront: the categories and their banners belong to the one they left.
  @override
  Future<void> onStorefrontChanged(StorefrontChange change) async {
    _categoryList.clear();
    _sellerWiseCategoryList.clear();
    _categoryBannerMap.clear();
    _categoryHeroMap.clear();
    _categorySubCategoriesMap.clear();
    _loadingHeaderCategories.clear();
    notifyListeners();

    await getCategoryList(true);
  }
}
