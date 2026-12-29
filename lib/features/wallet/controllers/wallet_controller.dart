import 'package:flutter/material.dart';
import 'package:syriapharmacy/data/model/api_response.dart';
import 'package:syriapharmacy/features/wallet/domain/models/wallet_transaction_model.dart';
import 'package:syriapharmacy/features/wallet/domain/models/wallet_bonus_model.dart';
import 'package:syriapharmacy/features/storefront/controllers/storefront_controller.dart';
import 'package:syriapharmacy/features/storefront/storefront_change_notifier.dart';
import 'package:syriapharmacy/features/storefront/storefront_scope.dart';
import 'package:syriapharmacy/features/wallet/domain/services/wallet_service_interface.dart';
import 'package:syriapharmacy/helper/api_checker.dart';
import 'package:syriapharmacy/helper/newest_list.dart';
import 'package:syriapharmacy/helper/price_converter.dart';
import 'package:syriapharmacy/helper/route_healper.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/main.dart';
import 'package:syriapharmacy/common/basewidget/show_custom_snakbar_widget.dart';
import 'package:syriapharmacy/theme/experience/words_direction.dart';

class WalletController extends ChangeNotifier with StorefrontChangeAware {
  final WalletServiceInterface walletServiceInterface;
  WalletController({
    required this.walletServiceInterface,
    StorefrontChangeNotifier? storefrontChangeNotifier,
  }) {
    followStorefrontChanges(storefrontChangeNotifier);
  }

  bool _isLoading = false;
  bool _firstLoading = false;
  bool _isConvert = false;
  bool get isConvert => _isConvert;
  bool get isLoading => _isLoading;
  bool get firstLoading => _firstLoading;
  int? _transactionPageSize;
  int? get transactionPageSize => _transactionPageSize;
  WalletTransactionModel? _walletTransactionModel;
  WalletTransactionModel? get walletTransactionModel => _walletTransactionModel;

  DateTime? _startDate;
  DateTime? get startDate => _startDate;

  DateTime? _endDate;
  DateTime? get endDate => _endDate;

  String? _selectedFilterBy;
  String? get selectedFilterBy => _selectedFilterBy;

  Set<String>? _selectedEarnByList;
  Set<String>? get selectedEarnByList => _selectedEarnByList;

  /// What the customer has asked for: a storefront change loads again only that, so a customer who never opened the wallet makes no request for it.
  bool _ledgerWasAsked = false;
  bool _bonusesWereAsked = false;

  final NewestList _ledger = NewestList();

  /// Whether the shop did not give the ledger that was asked for last.
  bool _isLedgerMissing = false;
  bool get isLedgerMissing => _isLedgerMissing;

  /// Reads a page of the ledger. False where it did not come.
  Future<bool> getTransactionList(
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
      _walletTransactionModel = null;
      _isLedgerMissing = false;

      if (isUpdate) {
        notifyListeners();
      }
    }

    final String? storefront = StorefrontScope.current;
    ApiResponseModel apiResponse = await walletServiceInterface.getList(
      offset: offset,
      filterBy: filterBy,
      startDate: startDate,
      endDate: endDate,
      transactionTypes: transactionTypes,
    );

    // The ledger is read for one storefront: the answer of the storefront the customer has left is never shown as the ledger of the one
    // they are on.
    if (!StorefrontScope.isCurrent(storefront) || !_ledger.isStill(ledger)) {
      return true;
    }

    final bool hasCome = apiResponse.response?.data != null &&
        apiResponse.response?.statusCode == 200;
    if (hasCome) {
      _showPage(
          offset, WalletTransactionModel.fromJson(apiResponse.response?.data));
    } else {
      _isLedgerMissing = offset == 1;
      ApiChecker.checkApi(apiResponse, isQuiet: true);
    }
    notifyListeners();
    return hasCome;
  }

  void _showPage(int offset, WalletTransactionModel page) {
    if (offset == 1) {
      _walletTransactionModel = page;
    } else {
      _walletTransactionModel!
        ..offset = page.offset
        ..totalWalletBalance = page.totalWalletBalance
        ..totalSize = page.totalSize
        ..walletTransactionList!.addAll(page.walletTransactionList ?? []);
    }
  }

  void showBottomLoader() {
    _isLoading = true;
    notifyListeners();
  }

  void removeFirstLoading() {
    _firstLoading = true;
    notifyListeners();
  }

  /// Opens the provider's page, and answers null once it did; otherwise with what stands in the way, in the customer's words.
  Future<String?> addFundToWallet(String amount, String paymentMethod) async {
    // Adding funds starts a payment, which a storefront that may not sell yet refuses, so it is refused here before any request.
    if (!StorefrontController.maySellIn(Get.context)) {
      showCustomSnackBarWidget(
          getTranslated('storefront_browse_only_notice', Get.context!),
          Get.context!,
          snackBarType: SnackBarType.warning);
      return getTranslated('storefront_browse_only_notice', Get.context!);
    }

    String? refusal;
    _isConvert = true;
    notifyListeners();
    ApiResponseModel apiResponse =
        await walletServiceInterface.addFundToWallet(amount, paymentMethod);
    final dynamic redirectLink = apiResponse.response?.data is Map
        ? apiResponse.response?.data['redirect_link']
        : null;
    final bool hasLink = redirectLink is String && redirectLink.isNotEmpty;

    _isConvert = false;
    if (apiResponse.response?.statusCode == 200 && hasLink) {
      RouterHelper.getAddFundToWalletRoute(
          action: RouteAction.push, url: redirectLink);
    } else if (apiResponse.response?.statusCode == 200) {
      // A 200 with no usable payment link. Nothing has been charged, so this is reported as a
      // failure to start the top-up, never as one that succeeded or is pending.
      refusal = getTranslated('failedToGenerateLink', Get.context!);
      showCustomSnackBarWidget(refusal, Get.context!,
          snackBarType: SnackBarType.error);
    } else if (apiResponse.response?.statusCode == 202) {
      String limit(String key) => inOnePiece(PriceConverter.convertPrice(
          Get.context!, double.tryParse('${apiResponse.response?.data[key]}')));
      refusal = getTranslated('min_max_add_fund_amount', Get.context!)
          ?.replaceAll('{min}', limit('minimum_amount'))
          .replaceAll('{max}', limit('maximum_amount'));
    } else {
      ApiChecker.checkApi(apiResponse);
      refusal = getTranslated('payment_failed', Get.context!);
    }
    notifyListeners();
    return refusal;
  }

  /// What the shop lays on top of money that is added. The wallet stands without it where the shop does not say.
  WalletBonusModel? walletBonusModel;
  Future<void> getWalletBonusBannerList() async {
    _bonusesWereAsked = true;
    final String? storefront = StorefrontScope.current;
    ApiResponseModel apiResponse =
        await walletServiceInterface.getWalletBonusBannerList();
    if (!StorefrontScope.isCurrent(storefront)) return;

    if (apiResponse.response != null &&
        apiResponse.response!.statusCode == 200) {
      walletBonusModel = WalletBonusModel.fromJson(apiResponse.response?.data);
    } else {
      walletBonusModel ??= WalletBonusModel();
      ApiChecker.checkApi(apiResponse, isQuiet: true);
    }
    notifyListeners();
  }

  Future<void> setSelectedDate(
      {required DateTime? startDate, required DateTime? endDate}) async {
    _startDate = startDate;
    _endDate = endDate;
    notifyListeners();
  }

  void setSelectedProductType({String? type, bool isUpdate = true}) {
    _selectedFilterBy = type;

    if (isUpdate) {
      notifyListeners();
    }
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

  /// The ledger of a customer who left, or of the country they left, and what it was narrowed to.
  void forget() {
    _walletTransactionModel = null;
    walletBonusModel = null;
    _selectedFilterBy = null;
    _selectedEarnByList = null;
    _startDate = null;
    _endDate = null;
    notifyListeners();
  }

  /// The customer is on another storefront, which has a wallet ledger and bonuses of its own: what is held for the one they left is dropped, with the filters that
  /// belonged to it, and a signed-in customer's ledger and bonuses are loaded again when they had been asked for. A guest has none to ask for, and asking would sign them out.
  @override
  Future<void> onStorefrontChanged(StorefrontChange change) async {
    final bool reloadLedger = _ledgerWasAsked;
    final bool reloadBonuses = _bonusesWereAsked;
    forget();

    if (change.signedIn) {
      await Future.wait(<Future<void>>[
        if (reloadLedger) getTransactionList(1, isUpdate: false),
        if (reloadBonuses) getWalletBonusBannerList(),
      ]);
    }
  }

  void initFilterData() {
    _selectedFilterBy = _walletTransactionModel?.filterBy;
    _selectedEarnByList = _walletTransactionModel?.transactionTypes?.toSet();

    _startDate = _walletTransactionModel?.startDate;
    _endDate = _walletTransactionModel?.endDate;
  }
}
