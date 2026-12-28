import 'package:flutter/material.dart';
import 'package:syriapharmacy/data/model/api_response.dart';
import 'package:syriapharmacy/features/product/domain/models/product_model.dart';
import 'package:syriapharmacy/features/product/domain/services/seller_product_service_interface.dart';
import 'package:syriapharmacy/features/storefront/storefront_change_notifier.dart';
import 'package:syriapharmacy/helper/api_checker.dart';
import 'package:syriapharmacy/features/shop/domain/models/shop_again_from_recent_store_model.dart';
import 'package:syriapharmacy/common/enums/data_source_enum.dart';
import 'package:syriapharmacy/helper/data_sync_helper.dart';

class SellerProductController extends ChangeNotifier
    with StorefrontChangeAware {
  final SellerProductServiceInterface? sellerProductServiceInterface;
  SellerProductController({
    required this.sellerProductServiceInterface,
    StorefrontChangeNotifier? storefrontChangeNotifier,
  }) {
    followStorefrontChanges(storefrontChangeNotifier);
  }

  ProductModel? sellerProduct;
  ProductModel? sellerMoreProduct;

  bool _isFilterApply = false;
  bool get isFilterApply => _isFilterApply;

  Future<ApiResponseModel> getSellerProductList(
    String slug,
    int offset,
    String productId, {
    bool reload = true,
    String search = '',
    String? categoryIds = '[]',
    String? brandIds = '[]',
    String? authorIds = '[]',
    String? publishingIds = '[]',
    String? productType = 'all',
  }) async {
    ApiResponseModel apiResponse = await sellerProductServiceInterface!
        .getSellerProductList(slug, offset.toString(), productId,
            categoryIds: categoryIds,
            brandIds: brandIds,
            search: search,
            authorIds: authorIds,
            publishingIds: publishingIds,
            productType: productType);

    if (apiResponse.response != null &&
        apiResponse.response!.statusCode == 200) {
      if (offset == 1) {
        sellerProduct = ProductModel.fromJson(apiResponse.response!.data);
      } else {
        sellerProduct?.products?.addAll(
            ProductModel.fromJson(apiResponse.response!.data).products!);
        sellerProduct?.offset =
            (ProductModel.fromJson(apiResponse.response!.data).offset!);
        sellerProduct?.totalSize =
            ProductModel.fromJson(apiResponse.response!.data).totalSize;
      }
    } else {
      ApiChecker.checkApi(apiResponse);
    }
    notifyListeners();
    return apiResponse;
  }

  Future<ApiResponseModel> getSellerMoreProductList(
      String sellerId, int offset, String productId) async {
    if (offset == 1) sellerMoreProduct = null;
    final before = sellerMoreProduct;

    ApiResponseModel apiResponse = await sellerProductServiceInterface!
        .getSellerProductList(sellerId, offset.toString(), productId);
    if (apiResponse.response != null &&
        apiResponse.response!.statusCode == 200) {
      final part = ProductModel.fromJson(apiResponse.response!.data);
      if (offset == 1) {
        sellerMoreProduct = part;
      } else if (before != null && identical(before, sellerMoreProduct)) {
        // The product of another shop may have been opened while this part was on its way.
        before
          ..products?.addAll(part.products ?? [])
          ..offset = part.offset
          ..totalSize = part.totalSize;
      }
    } else {
      ApiChecker.checkApi(apiResponse);
    }
    notifyListeners();
    return apiResponse;
  }

  ProductModel? productModel;

  Future<void> getSellerWiseBestSellingProductList(
      String slug, int offset) async {
    ApiResponseModel apiResponse = await sellerProductServiceInterface!
        .getSellerWiseBestSellingProductList(slug, offset.toString());
    if (apiResponse.response != null &&
        apiResponse.response!.statusCode == 200) {
      if (offset == 1) {
        productModel = null;
        productModel = ProductModel.fromJson(apiResponse.response!.data);
      } else {
        productModel!.products!.addAll(
            ProductModel.fromJson(apiResponse.response!.data).products!);
        productModel!.offset =
            ProductModel.fromJson(apiResponse.response!.data).offset;
        productModel!.totalSize =
            ProductModel.fromJson(apiResponse.response!.data).totalSize;
      }
    } else {
      ApiChecker.checkApi(apiResponse);
    }

    notifyListeners();
  }

  ProductModel? sellerWiseFeaturedProduct;

  Future<void> getSellerWiseFeaturedProductList(String slug, int offset) async {
    ApiResponseModel apiResponse = await sellerProductServiceInterface!
        .getSellerWiseFeaturedProductList(slug, offset.toString());
    if (apiResponse.response != null &&
        apiResponse.response!.statusCode == 200) {
      if (offset == 1) {
        sellerWiseFeaturedProduct = null;
        sellerWiseFeaturedProduct =
            ProductModel.fromJson(apiResponse.response!.data);
      } else {
        sellerWiseFeaturedProduct!.products!.addAll(
            ProductModel.fromJson(apiResponse.response!.data).products!);
        sellerWiseFeaturedProduct!.offset =
            ProductModel.fromJson(apiResponse.response!.data).offset;
        sellerWiseFeaturedProduct!.totalSize =
            ProductModel.fromJson(apiResponse.response!.data).totalSize;
      }
    } else {
      ApiChecker.checkApi(apiResponse);
    }
    notifyListeners();
  }

  ProductModel? sellerWiseRecommendedProduct;
  Future<void> getSellerWiseRecommendedProductList(
      String slug, int offset) async {
    ApiResponseModel apiResponse = await sellerProductServiceInterface!
        .getSellerWiseRecomendedProductList(slug, offset.toString());
    if (apiResponse.response != null &&
        apiResponse.response!.statusCode == 200) {
      if (offset == 1) {
        sellerWiseRecommendedProduct = null;
        sellerWiseRecommendedProduct =
            ProductModel.fromJson(apiResponse.response!.data);
      } else {
        sellerWiseRecommendedProduct!.products!.addAll(
            ProductModel.fromJson(apiResponse.response!.data).products!);
        sellerWiseRecommendedProduct!.offset =
            ProductModel.fromJson(apiResponse.response!.data).offset;
        sellerWiseRecommendedProduct!.totalSize =
            ProductModel.fromJson(apiResponse.response!.data).totalSize;
      }
    } else {
      ApiChecker.checkApi(apiResponse);
    }
    notifyListeners();
  }

  List<ShopAgainFromRecentStoreModel> shopAgainFromRecentStoreList = [];

  Future<void> getShopAgainFromRecentStore() async {
    DataSyncHelper.fetchAndSyncData(
      fetchFromLocal: () => sellerProductServiceInterface!
          .getShopAgainFromRecentStore(source: DataSourceEnum.local),
      fetchFromClient: () => sellerProductServiceInterface!
          .getShopAgainFromRecentStore(source: DataSourceEnum.client),
      onResponse: (data, source) {
        shopAgainFromRecentStoreList = [];
        data.forEach((store) => shopAgainFromRecentStoreList
            .add(ShopAgainFromRecentStoreModel.fromJson(store)));
        notifyListeners();
      },
    );
  }

  /// The customer is on another storefront: what a shop's page listed belongs to the one they left. The shop-again rail the home showed is
  /// loaded again; the rest loads when a shop's page is opened again.
  @override
  Future<void> onStorefrontChanged(StorefrontChange change) async {
    final bool hadShopAgain = shopAgainFromRecentStoreList.isNotEmpty;

    sellerProduct = null;
    sellerMoreProduct = null;
    productModel = null;
    sellerWiseFeaturedProduct = null;
    sellerWiseRecommendedProduct = null;
    shopAgainFromRecentStoreList = [];
    _isFilterApply = false;
    notifyListeners();

    if (hadShopAgain) {
      await getShopAgainFromRecentStore();
    }
  }

  void clearSellerProducts() {
    sellerWiseFeaturedProduct = null;
    sellerWiseRecommendedProduct = null;
    _isFilterApply = false;
  }

  void setFilterApply(bool value, {bool isUpdate = true}) {
    _isFilterApply = value;
    if (isUpdate) {
      notifyListeners();
    }
  }
}
