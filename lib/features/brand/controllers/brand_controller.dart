import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/enums/data_source_enum.dart';
import 'package:syriapharmacy/data/model/api_response.dart';
import 'package:syriapharmacy/features/brand/domain/models/brand_model.dart';
import 'package:syriapharmacy/features/brand/domain/repositories/brand_repository.dart';
import 'package:syriapharmacy/features/storefront/storefront_change_notifier.dart';
import 'package:syriapharmacy/features/storefront/storefront_scope.dart';
import 'package:syriapharmacy/helper/as_far_as_read.dart';
import 'package:syriapharmacy/helper/data_sync_helper.dart';

class BrandController extends ChangeNotifier with StorefrontChangeAware {
  final BrandRepository? brandRepo;
  BrandController({
    required this.brandRepo,
    StorefrontChangeNotifier? storefrontChangeNotifier,
  }) {
    followStorefrontChanges(storefrontChangeNotifier);
  }

  Brand? _brandModel;
  Brand? _sellerWiseBrandModel;
  Brand? get brandModel => _brandModel;
  Brand? get sellerWiseBrandModel => _sellerWiseBrandModel;

  /// The maker with this number, where the shop has listed it by now.
  BrandModel? makerOf(int? id) =>
      brandModel?.brands?.where((maker) => maker.id == id).firstOrNull;

  List<BrandModel> get brandList => _brandModel?.brands ?? const [];

  /// The same in the order the customer chose. Null while they are on their way.
  List<BrandModel>? _brandListSorted;
  List<BrandModel>? get brandListSorted => _brandListSorted;

  Future<void> getBrandList({required int offset, bool isUpdate = true}) async {
    if (offset == 1) {
      if (isUpdate) notifyListeners();
      if (_brandModel != null) return _askAgain();

      await DataSyncHelper.fetchAndSyncData(
        fetchFromLocal: () => brandRepo!
            .getBrandList(offset: offset, source: DataSourceEnum.local),
        fetchFromClient: () => brandRepo!
            .getBrandList(offset: offset, source: DataSourceEnum.client),
        onResponse: (data, source) {
          _brandModel = Brand.fromJson(data);

          sortBrandList(_order);
        },
      );
    } else {
      final String? storefront = StorefrontScope.current;
      final ApiResponseModel apiResponse = await brandRepo!
          .getBrandList(offset: offset, source: DataSourceEnum.client);

      // A page of the brands of the storefront the customer has left is not added to the ones of the storefront they are on.
      if (!StorefrontScope.isCurrent(storefront)) return;

      if (apiResponse.response?.statusCode == 200) {
        final Brand parsedBrand = Brand.fromJson(apiResponse.response?.data);

        _brandModel?.offset = parsedBrand.offset;
        _brandModel?.limit = parsedBrand.limit;
        _brandModel?.brands?.addAll(parsedBrand.brands ?? []);

        sortBrandList(_order);
      }
    }
  }

  /// The brands again, as far as they were read and in the order the customer chose. They stand until all of them are there.
  Future<void> _askAgain() async {
    final String? storefront = StorefrontScope.current;
    final Brand shown = _brandModel!;
    final int? last = shown.offset;
    final List<Brand>? parts = await asFarAsRead(last ?? 1, (int offset) async {
      final ApiResponseModel answer = await brandRepo!
          .getBrandList(offset: offset, source: DataSourceEnum.client);
      return StorefrontScope.isCurrent(storefront) &&
              answer.response?.statusCode == 200
          ? Brand.fromJson(answer.response?.data)
          : null;
    });
    if (parts == null ||
        !identical(shown, _brandModel) ||
        shown.offset != last) {
      return;
    }

    _brandModel = parts.last
      ..brands = <BrandModel>[for (final part in parts) ...?part.brands];
    sortBrandList(_order);
  }

  /// All of them, for a page that puts them in order: a part of a list in the order of its names is in no order.
  Future<void> getEveryBrand() async {
    if (_brandModel == null) await getBrandList(offset: 1);
    for (var known = 0;
        brandList.length > known &&
            brandList.length < (_brandModel?.totalSize ?? 0);) {
      known = brandList.length;
      await getBrandList(offset: (_brandModel?.offset ?? 1) + 1);
    }
  }

  /// The customer is on another storefront: the brands, with the product counts they carry, belong to the one they left.
  @override
  Future<void> onStorefrontChanged(StorefrontChange change) async {
    _brandModel = null;
    _sellerWiseBrandModel = null;
    _brandListSorted = null;
    notifyListeners();

    await getBrandList(offset: 1, isUpdate: false);
  }

  Future<void> getSellerWiseBrandList(String slug) async {
    ApiResponseModel apiResponse =
        await brandRepo!.getSellerWiseBrandList(slug);

    if (apiResponse.response?.statusCode == 200) {
      _sellerWiseBrandModel = Brand.fromJson(apiResponse.response?.data);
    }

    notifyListeners();
  }

  BrandOrder _order = BrandOrder.mostProducts;
  BrandOrder get order => _order;

  void sortBrandList(BrandOrder order) {
    _order = order;
    int byName(BrandModel one, BrandModel other) =>
        one.filedUnder.compareTo(other.filedUnder);
    _brandListSorted = _brandModel?.brands == null
        ? null
        : ([...brandList]..sort(switch (order) {
            BrandOrder.mostProducts => (one, other) =>
                (other.brandProductsCount ?? 0)
                    .compareTo(one.brandProductsCount ?? 0),
            BrandOrder.fromA => byName,
            BrandOrder.fromZ => (one, other) => byName(other, one),
          }));
    notifyListeners();
  }
}

/// How the brands stand in order, and the key of what that is called.
enum BrandOrder {
  mostProducts('brands_by_products'),
  fromA('names_from_a'),
  fromZ('names_from_z');

  const BrandOrder(this.words);

  final String words;
}
