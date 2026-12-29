import 'package:flutter/material.dart';
import 'package:syriapharmacy/data/model/api_response.dart';
import 'package:syriapharmacy/features/loyaltyPoint/domain/models/loyalty_point_model.dart';
import 'package:syriapharmacy/features/loyaltyPoint/domain/services/loyalty_point_service_interface.dart';
import 'package:syriapharmacy/features/storefront/storefront_change_notifier.dart';
import 'package:syriapharmacy/features/storefront/storefront_scope.dart';
import 'package:syriapharmacy/helper/api_checker.dart';
import 'package:syriapharmacy/helper/newest_list.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/main.dart';
import 'package:syriapharmacy/common/basewidget/show_custom_snakbar_widget.dart';

class LoyaltyPointController extends ChangeNotifier with StorefrontChangeAware {
  final LoyaltyPointServiceInterface loyaltyPointServiceInterface;
  LoyaltyPointController({
    required this.loyaltyPointServiceInterface,
    StorefrontChangeNotifier? storefrontChangeNotifier,
  }) {
    followStorefrontChanges(storefrontChangeNotifier);
  }

  bool _isConvert = false;
  bool get isConvert => _isConvert;

  LoyaltyPointModel? _loyaltyPointModel;
  LoyaltyPointModel? get loyaltyPointModel => _loyaltyPointModel;

  String? _selectedFilterBy;
  String? get selectedFilterBy => _selectedFilterBy;

  DateTime? _startDate;
  DateTime? get startDate => _startDate;

  DateTime? _endDate;
  DateTime? get endDate => _endDate;

  Set<String>? _selectedEarnByList;
  Set<String>? get selectedEarnByList => _selectedEarnByList;

  /// Whether the customer has asked for their points: a storefront change loads them again only then, so a customer who never opened the points makes no request for them.
  bool _ledgerWasAsked = false;

  final NewestList _ledger = NewestList();

  /// Whether the shop did not give the ledger that was asked for last.
  bool _isLedgerMissing = false;
  bool get isLedgerMissing => _isLedgerMissing;

  /// Reads a page of the ledger. False where it did not come.
  Future<bool> getLoyaltyPointList(
    BuildContext context,
    int offset, {
    bool isUpdate = true,
    String? filterBy,
    DateTime? startDate,
    DateTime? endDate,
    List<String>? transactionTypes,
  }) =>
      _loadLedger(
        offset,
        isUpdate: isUpdate,
        filterBy: filterBy,
        startDate: startDate,
        endDate: endDate,
        transactionTypes: transactionTypes,
      );

  Future<bool> _loadLedger(
    int offset, {
    bool isUpdate = true,
    String? filterBy,
    DateTime? startDate,
    DateTime? endDate,
    List<String>? transactionTypes,
  }) async {
    _ledgerWasAsked = true;
    final int ledger = _ledger.askedFor(page: offset);
    if (offset == 1) {
      _loyaltyPointModel = null;
      _isLedgerMissing = false;

      if (isUpdate) {
        notifyListeners();
      }
    }

    final String? storefront = StorefrontScope.current;
    ApiResponseModel apiResponse = await loyaltyPointServiceInterface.getList(
      offset: offset,
      filterBy: filterBy,
      startDate: startDate,
      endDate: endDate,
      transactionTypes: transactionTypes,
    );

    // The points are read for one storefront: the answer of the storefront the customer has left is never shown as the points of the one
    // they are on.
    if (!StorefrontScope.isCurrent(storefront) || !_ledger.isStill(ledger)) {
      return true;
    }

    final bool hasCome = apiResponse.response?.data != null &&
        apiResponse.response?.statusCode == 200;
    if (hasCome) {
      _showPage(offset, LoyaltyPointModel.fromJson(apiResponse.response?.data));
    } else {
      _isLedgerMissing = offset == 1;
      ApiChecker.checkApi(apiResponse, isQuiet: true);
    }
    notifyListeners();
    return hasCome;
  }

  void _showPage(int offset, LoyaltyPointModel page) {
    if (offset == 1) {
      _loyaltyPointModel = page;
    } else {
      _loyaltyPointModel!
        ..offset = page.offset
        ..totalLoyaltyPoint = page.totalLoyaltyPoint
        ..loyaltyPointList!.addAll(page.loyaltyPointList ?? []);
    }
  }

  /// Whether the shop turned them into money.
  Future<bool> convertPointToCurrency(BuildContext context, int point) async {
    _isConvert = true;
    notifyListeners();
    ApiResponseModel apiResponse =
        await loyaltyPointServiceInterface.convertPointToCurrency(point);
    final isDone = apiResponse.response?.statusCode == 200;
    _isConvert = false;
    if (isDone) {
      showCustomSnackBarWidget(
          getTranslated('point_converted_successfully', Get.context!),
          Get.context!,
          snackBarType: SnackBarType.success);
    }
    notifyListeners();
    return isDone;
  }

  void setSelectedProductType({String? type, bool isUpdate = true}) {
    _selectedFilterBy = type;

    if (isUpdate) {
      notifyListeners();
    }
  }

  void setSelectedDate(
      {required DateTime? startDate, required DateTime? endDate}) async {
    _startDate = startDate;
    _endDate = endDate;
    notifyListeners();
  }

  void onUpdateEarnBy(String value, {bool isUpdate = true}) {
    _selectedEarnByList ??= <String>{};

    // Toggle logic
    if (!_selectedEarnByList!.add(value)) {
      _selectedEarnByList!.remove(value);
    }

    if (isUpdate) {
      notifyListeners();
    }
  }

  /// The points of a customer who left, or of the country they left, and what they were narrowed to.
  void forget() {
    _loyaltyPointModel = null;
    _selectedFilterBy = null;
    _selectedEarnByList = null;
    _startDate = null;
    _endDate = null;
    notifyListeners();
  }

  /// The customer is on another storefront, which has a points ledger of its own: what is held for the one they left is dropped, with the filters
  /// that belonged to it, and a signed-in customer's points are loaded again when they had been asked for. A guest has none to ask for, and asking would sign them out.
  @override
  Future<void> onStorefrontChanged(StorefrontChange change) async {
    final bool reloadLedger = _ledgerWasAsked;
    forget();

    if (change.signedIn && reloadLedger) {
      await _loadLedger(1, isUpdate: false);
    }
  }

  void initFilterData() {
    _selectedFilterBy = _loyaltyPointModel?.filterBy;
    _selectedEarnByList = _loyaltyPointModel?.transactionTypes?.toSet();

    _startDate = _loyaltyPointModel?.startDate;
    _endDate = _loyaltyPointModel?.endDate;
  }
}
