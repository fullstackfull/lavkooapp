import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/enums/data_source_enum.dart';
import 'package:syriapharmacy/data/model/api_response.dart';
import 'package:syriapharmacy/features/brand/domain/models/brand_model.dart';
import 'package:syriapharmacy/features/brand/domain/repositories/brand_repository.dart';
import 'package:syriapharmacy/features/storefront/storefront_change_notifier.dart';
import 'package:syriapharmacy/features/storefront/storefront_scope.dart';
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
      _brandModel?.brands?.where((maker) => maker.id == id).firstOrNull;

  final List<BrandModel> _brandList = [];
  List<BrandModel> get brandList => _brandList;

  List<BrandModel>? _brandListSorted;
  List<BrandModel>? get brandListSorted => _brandListSorted;

  Future<void> getBrandList({required int offset, bool isUpdate = true}) async {
    if (offset == 1) {
      _brandModel = null;
      _brandListSorted = null;

      if (isUpdate) {
        notifyListeners();
      }
    }

    if (offset == 1) {
      await DataSyncHelper.fetchAndSyncData(
        fetchFromLocal: () => brandRepo!
            .getBrandList(offset: offset, source: DataSourceEnum.local),
        fetchFromClient: () => brandRepo!
            .getBrandList(offset: offset, source: DataSourceEnum.client),
        onResponse: (data, source) {
          _brandModel = Brand.fromJson(data);

          onUpdateFiltererBrandList(isSeller: false);
          sortBrandList(0);

          notifyListeners();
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

        onUpdateFiltererBrandList(isSeller: false);

        notifyListeners();
      }
    }
  }

  /// The customer is on another storefront: the brands, with the product counts they carry, belong to the one they left.
  @override
  Future<void> onStorefrontChanged(StorefrontChange change) async {
    _brandModel = null;
    _sellerWiseBrandModel = null;
    _brandList.clear();
    _brandListSorted = null;
    _selectedBrandIds.clear();
    notifyListeners();

    await getBrandList(offset: 1, isUpdate: false);
  }

  Future<void> getSellerWiseBrandList(String slug) async {
    ApiResponseModel apiResponse =
        await brandRepo!.getSellerWiseBrandList(slug);

    if (apiResponse.response?.statusCode == 200) {
      _sellerWiseBrandModel = Brand.fromJson(apiResponse.response?.data);

      onUpdateFiltererBrandList(isSeller: true);
    }

    notifyListeners();
  }

  final List<int> _selectedBrandIds = [];
  List<int> get selectedBrandIds => _selectedBrandIds;

  void onUpdateFiltererBrandList({required bool isSeller}) {
    _brandList.clear();
    _brandList.addAll(isSeller
        ? _sellerWiseBrandModel?.brands ?? []
        : _brandModel?.brands ?? []);

    _brandListSorted?.clear();
    _brandListSorted = [];
    _brandListSorted?.addAll(isSeller
        ? _sellerWiseBrandModel?.brands ?? []
        : _brandModel?.brands ?? []);
  }

  void checkedToggleBrand(int index) {
    _brandList[index].checked = !_brandList[index].checked!;

    if (_brandList[index].checked ?? false) {
      if (!_selectedBrandIds.contains(index)) {
        _selectedBrandIds.add(index);
      }
    } else {
      _selectedBrandIds.remove(index);
    }
    notifyListeners();
  }

  bool isTopBrand = true;
  bool isAZ = false;
  bool isZA = false;

  void sortBrandList(int value) {
    final brands = brandModel?.brands;
    if (brands == null) return;

    _brandListSorted = List<BrandModel>.from(brands);

    if (value == 0) {
      _brandListSorted!.sort((a, b) =>
          (b.brandProductsCount ?? 0).compareTo(a.brandProductsCount ?? 0));
      isTopBrand = true;
      isAZ = false;
      isZA = false;
    } else if (value == 1) {
      _brandListSorted!.sort(
        (a, b) => a.name!.toLowerCase().compareTo(b.name!.toLowerCase()),
      );
      isTopBrand = false;
      isAZ = true;
      isZA = false;
    } else if (value == 2) {
      _brandListSorted!.sort(
        (a, b) => b.name!.toLowerCase().compareTo(a.name!.toLowerCase()),
      );
      isTopBrand = false;
      isAZ = false;
      isZA = true;
    }

    notifyListeners();
  }

  void uncheckSellerBrandList() {
    if (_brandList.isNotEmpty) {
      _brandList.map((brand) {
        brand.checked = false;
      }).toList();
    }
  }
}
