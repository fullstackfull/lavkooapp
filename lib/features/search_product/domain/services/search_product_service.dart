import 'package:syriapharmacy/features/search_product/domain/repositories/search_product_repository_interface.dart';
import 'package:syriapharmacy/features/search_product/domain/services/search_product_service_interface.dart';

class SearchProductService implements SearchProductServiceInterface {
  SearchProductRepositoryInterface searchProductRepositoryInterface;
  SearchProductService({required this.searchProductRepositoryInterface});

  @override
  Future<bool> clearSavedSearchProductName() async {
    return searchProductRepositoryInterface.clearSavedSearchProductName();
  }

  @override
  List<String> getSavedSearchProductName() {
    return searchProductRepositoryInterface.getSavedSearchProductName();
  }

  @override
  Future getSearchProductList(
      String query,
      String? categoryIds,
      String? brandIds,
      String? authorIds,
      String? publishingIds,
      String? sort,
      String? priceMin,
      String? priceMax,
      int offset,
      String? productType,
      {Map<String, String> further = const {}}) async {
    return await searchProductRepositoryInterface.getSearchProductList(
        query,
        categoryIds,
        brandIds,
        authorIds,
        publishingIds,
        sort,
        priceMin,
        priceMax,
        offset,
        productType,
        further: further);
  }

  @override
  Future getFurtherQuestions(Map<String, String> asked) =>
      searchProductRepositoryInterface.getFurtherQuestions(asked);

  @override
  Future getSearchProductName(String name) async {
    return searchProductRepositoryInterface.getSearchProductName(name);
  }

  @override
  Future getProductsByIds(List<int> ids) async {
    return searchProductRepositoryInterface.getProductsByIds(ids);
  }

  @override
  Future saveSearchProductName(String searchAddress) async {
    return await searchProductRepositoryInterface
        .saveSearchProductName(searchAddress);
  }

  @override
  Future getAuthorList(String? slug) {
    return searchProductRepositoryInterface.getAuthorList(slug);
  }

  @override
  Future getPublishingHouse(String? slug) {
    return searchProductRepositoryInterface.getPublishingHouse(slug);
  }
}
