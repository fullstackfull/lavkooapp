import 'dart:async';
import 'dart:convert';
import 'package:drift/drift.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:syriapharmacy/features/identities/domain/identity_shop.dart';
import 'package:syriapharmacy/features/identities/domain/small_shops.dart';
import 'package:syriapharmacy/features/privacy/privacy_consent.dart';
import 'package:syriapharmacy/push_notification/storefront_topic_subscriber.dart';
import 'package:syriapharmacy/data/datasource/remote/dio/dio_client.dart';
import 'package:syriapharmacy/data/local/cache_response.dart';
import 'package:syriapharmacy/di_container.dart' as di;
import 'package:syriapharmacy/data/model/api_response.dart';
import 'package:syriapharmacy/features/splash/domain/models/business_pages_model.dart';
import 'package:syriapharmacy/helper/route_healper.dart';
import 'package:syriapharmacy/features/splash/domain/models/capabilities.dart';
import 'package:syriapharmacy/features/splash/domain/models/config_model.dart';
import 'package:syriapharmacy/features/splash/domain/services/splash_service_interface.dart';
import 'package:syriapharmacy/features/storefront/storefront_change_notifier.dart';
import 'package:syriapharmacy/features/storefront/storefront_scope.dart';
import 'package:syriapharmacy/helper/api_checker.dart';
import 'package:syriapharmacy/main.dart';
import 'package:syriapharmacy/utill/app_constants.dart';
import 'package:syriapharmacy/utill/home_country.dart';

import 'package:shared_preferences/shared_preferences.dart';

import '../../../services/meta_tracking_service.dart';

class SplashController extends ChangeNotifier with StorefrontChangeAware {
  final SplashServiceInterface? splashServiceInterface;

  /// The database the config is kept in: the app's one, unless a test hands in another.
  final AppDatabase? localDatabase;

  SplashController({
    required this.splashServiceInterface,
    this.localDatabase,
    StorefrontChangeNotifier? storefrontChangeNotifier,
  }) {
    followStorefrontChanges(storefrontChangeNotifier);
    loadPricingMode();
  }

  AppDatabase get _database => localDatabase ?? database;

  bool _isNewPricingMode = false;
  bool get isNewPricingMode => _isNewPricingMode;

  void togglePricingMode() async {
    _isNewPricingMode = !_isNewPricingMode;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('isNewPricingMode', _isNewPricingMode);
  }

  void loadPricingMode() async {
    final prefs = await SharedPreferences.getInstance();
    _isNewPricingMode = prefs.getBool('isNewPricingMode') ?? false;
    notifyListeners();
  }

  ConfigModel? _configModel;
  BaseUrls? _baseUrls;
  CurrencyList? _myCurrency;
  CurrencyList? _usdCurrency;
  CurrencyList? _defaultCurrency;
  int? _currencyIndex;
  bool _hasConnection = true;
  bool _isOutOfReach = false;
  bool _fromSetting = false;
  bool _firstTimeConnectionCheck = true;
  bool _onOff = true;
  bool get onOff => _onOff;
  bool isConfigCall = false;

  void _askForCardsInTheirShape() {
    if (di.sl.isRegistered<DioClient>()) {
      di.sl<DioClient>().showCardsOnce(
          _configModel!.capabilities.has(Capabilities.productCards));
    }
  }

  ConfigModel? get configModel => _configModel;
  BaseUrls? get baseUrls => _baseUrls;
  CurrencyList? get myCurrency => _myCurrency;

  /// Whether this shop writes its prices in the currency a customer chooses. In any other the choice would change nothing.
  bool get mayChooseCurrency =>
      _configModel?.currencyModel == 'multi_currency' &&
      (_configModel?.currencyList ?? [])
              .where((currency) => currency.status != false)
              .length >
          1;

  CurrencyList? get usdCurrency =>
      _usdCurrency ?? _myCurrency ?? _defaultCurrency;
  CurrencyList? get defaultCurrency => _defaultCurrency;
  int? get currencyIndex => _currencyIndex;

  /// Whether the shop was reached when its config was asked for last, be it that it could not answer.
  bool get hasConnection => _hasConnection;

  /// Whether there is no shop to open: its config did not come, and none is kept from an earlier visit.
  bool get isOutOfReach => _isOutOfReach;
  bool get fromSetting => _fromSetting;
  bool get firstTimeConnectionCheck => _firstTimeConnectionCheck;
  BuildContext? _buildContext;

  List<BusinessPageModel>? _defaultBusinessPages;
  List<BusinessPageModel>? get defaultBusinessPages => _defaultBusinessPages;

  List<BusinessPageModel>? _businessPages;
  List<BusinessPageModel>? get businessPages => _businessPages;

  void _hearWhosePrices() => DioClient.pricesDependOnWhoAsks =
      _configModel?.offers('wholesale_prices') ?? false;

  Future<bool> initConfig(
    BuildContext context,
    Function(ConfigModel? configModel)? onLocalDataReceived,
    Function(ConfigModel? configModel)? onApiDataReceived,
  ) async {
    // The config is read and kept for the storefront the customer is on now; if they choose another while an answer is on its way, that
    // answer is neither used nor kept.
    final String? storefront = StorefrontScope.current;

    var configLocalData =
        await _database.getCacheResponseById(AppConstants.configUri);
    if (!StorefrontScope.isCurrent(storefront)) return false;

    bool localMaintainanceMode = false;

    isConfigCall = false;

    if (configLocalData != null) {
      _configModel = ConfigModel.fromJson(jsonDecode(configLocalData.response));
      _hearWhosePrices();
      _askForCardsInTheirShape();

      localMaintainanceMode =
          (_configModel?.maintenanceModeData?.maintenanceStatus == 1 &&
              _configModel?.maintenanceModeData?.selectedMaintenanceSystem
                      ?.customerApp ==
                  1);

      String? currencyCode = splashServiceInterface!.getCurrency();

      for (CurrencyList currencyList in _configModel!.currencyList!) {
        if (currencyList.id == _configModel!.systemDefaultCurrency) {
          if (currencyCode == null || currencyCode.isEmpty) {
            currencyCode = currencyList.code;
          }
          _defaultCurrency = currencyList;
        }
        if (currencyList.code == 'USD') {
          _usdCurrency = currencyList;
        }
      }
      getCurrencyData(currencyCode);

      if (onLocalDataReceived != null) {
        onLocalDataReceived(configModel);
      }
    }

    _hasConnection = true;
    _isOutOfReach = false;
    ApiResponseModel apiResponse = await splashServiceInterface!.getConfig();
    if (!StorefrontScope.isCurrent(storefront)) return false;

    // _configModel = ConfigModel.fromJson(apiResponse.response!.data);
    bool isSuccess;
    if (apiResponse.response != null &&
        apiResponse.response!.statusCode == 200) {
      isSuccess = true;
      final bool nothingIsShownYet = _configModel == null;
      _configModel = ConfigModel.fromJson(apiResponse.response!.data);
      _hearWhosePrices();
      isConfigCall = true;
      _askForCardsInTheirShape();

      final bool? inSeveralCountries = _configModel!.sellsInSeveralCountries;
      if (inSeveralCountries != null) {
        splashServiceInterface!.hearWhereTheShopSells(
            inSeveralCountries: inSeveralCountries,
            nothingIsShownYet: nothingIsShownYet);
      }

      _baseUrls = ConfigModel.fromJson(apiResponse.response!.data).baseUrls;

      IdentityShop.hear(apiResponse.response!.data['identities']);

      final settings = await SharedPreferences.getInstance();
      final bool isAnotherRule = await PrivacyConsent(settings)
          .hear(apiResponse.response!.data['privacy_consent']);
      if (isAnotherRule) {
        if (di.sl.isRegistered<DioClient>()) {
          di.sl<DioClient>().updateHeader(null, null);
        }
        unawaited(StorefrontTopicSubscriber.forDevice(settings).apply());
      }

      _configModel?.hasLocaldb = configLocalData != null;

      _configModel?.localMaintenanceMode = localMaintainanceMode;

      if (onApiDataReceived != null) {
        onApiDataReceived(configModel);
      }

      String? currencyCode = splashServiceInterface!.getCurrency();

      try {
        await FirebaseMessaging.instance.getToken();
        await FirebaseMessaging.instance
            .subscribeToTopic(AppConstants.maintenanceModeTopic);
        await FirebaseMessaging.instance
            .subscribeToTopic(AppConstants.themeUpdatesTopic);
      } catch (e) {
        debugPrint("====FirebaseException===>>$e");
      }

      for (CurrencyList currencyList in _configModel!.currencyList!) {
        if (currencyList.id == _configModel!.systemDefaultCurrency) {
          if (currencyCode == null || currencyCode.isEmpty) {
            currencyCode = currencyList.code;
          }
          _defaultCurrency = currencyList;
        }
        if (currencyList.code == 'USD') {
          _usdCurrency = currencyList;
        }
      }
      getCurrencyData(currencyCode);

      if (_configModel?.maintenanceModeData?.maintenanceStatus == 0) {
        if (_configModel
                ?.maintenanceModeData?.selectedMaintenanceSystem?.customerApp ==
            1) {
          if (_configModel?.maintenanceModeData?.maintenanceTypeAndDuration
                  ?.maintenanceDuration ==
              'customize') {
            DateTime now = DateTime.now();
            DateTime specifiedDateTime = DateTime.parse(_configModel!
                .maintenanceModeData!.maintenanceTypeAndDuration!.startDate!);

            Duration difference = specifiedDateTime.difference(now);

            if (difference.inMinutes > 0 &&
                (difference.inMinutes < 60 || difference.inMinutes == 60)) {
              _startTimer(specifiedDateTime);
            }
          }
        }
      }

      if (configLocalData != null) {
        await _database.updateCacheResponse(
            AppConstants.configUri,
            CacheResponseCompanion(
              endPoint: const Value(AppConstants.configUri),
              header: Value(jsonEncode(apiResponse.response!.headers.map)),
              response: Value(jsonEncode(apiResponse.response!.data)),
            ));
      } else {
        await _database.insertCacheResponse(
          CacheResponseCompanion(
            endPoint: const Value(AppConstants.configUri),
            header: Value(jsonEncode(apiResponse.response!.headers.map)),
            response: Value(jsonEncode(apiResponse.response!.data)),
          ),
        );
      }
      unawaited(MetaTrackingService().updateConfig(configModel!));
      _configModel = ConfigModel.fromJson(apiResponse.response!.data);

      isSuccess = true;
    } else {
      isSuccess = false;
      _hasConnection = !apiResponse.unanswered;
      _isOutOfReach = configLocalData == null;
    }
    notifyListeners();

    return isSuccess;
  }

  /// The customer is on another storefront: the shop's config, with its currencies and payment methods, is asked for again, the way the
  /// home does on every refresh. What is held stays on screen until the new answer replaces it, because the app cannot run without a
  /// config; it is never dropped, only replaced, and an answer for the storefront the customer left is not used.
  ///
  /// The LEGAL TEXTS are asked for again too (J-15). The server already serves each storefront its own published pages -- the terms, the
  /// privacy policy, the refund and the shipping policy go through `StorefrontLegalPages::listShownInStorefront` before
  /// `/api/v1/business-pages` answers -- but the app loaded them ONCE, from the dashboard, so a customer who changed market went on
  /// reading the terms of the market they left. A legal text is the one thing in the app that must never be the wrong market's.
  ///
  /// They ARE dropped first, unlike the config: a stale policy on screen is worse than an empty list, and the screens that read them are
  /// opened from a menu rather than being the app's own frame.
  @override
  Future<void> onStorefrontChanged(StorefrontChange change) async {
    SmallShops.forget();
    // The rule of the country that was left is gone, and the next one has not said its own yet.
    unawaited(MetaTrackingService().follow());
    // The legal texts are dropped whether or not a screen is up: a policy of the market the customer left must not survive the change,
    // and unlike the config it is not something the app needs in hand to run.
    final bool reloadLegalTexts =
        _defaultBusinessPages != null || _businessPages != null;
    _defaultBusinessPages = null;
    _businessPages = null;
    notifyListeners();

    final BuildContext? context = Get.context;

    if (context != null) {
      await initConfig(context, null, null);
    }

    if (reloadLegalTexts) {
      await Future.wait(<Future<void>>[
        getBusinessPagesList('default'),
        getBusinessPagesList('pages'),
      ]);
    }
  }

  void setFirstTimeConnectionCheck(bool isChecked) {
    _firstTimeConnectionCheck = isChecked;
  }

  void getCurrencyData(String? currencyCode) {
    if (_configModel?.currencyList != null &&
        _configModel!.currencyList!.isNotEmpty) {
      _myCurrency = null;
      _currencyIndex = null;

      // 0. Where the shop lets its customers choose among several, what they chose.
      if (mayChooseCurrency) {
        final int chosen = _configModel!.currencyList!.indexWhere((currency) =>
            currency.code == currencyCode && currency.status != false);
        if (chosen >= 0) {
          _myCurrency = _configModel!.currencyList![chosen];
          _currencyIndex = chosen;
        }
      }

      // 1. Priority: the currency the panel names as the shop's own. A Syrian shop shows the pound where its server lists it first.
      for (int i = 0; i < _configModel!.currencyList!.length; i++) {
        if (_myCurrency != null) break;
        var currency = _configModel!.currencyList![i];
        if ((currency.code == 'SYP' && HomeCountry.current.currency == 'SYP') ||
            (currency.id != null &&
                currency.id.toString() ==
                    _configModel!.systemDefaultCurrency.toString())) {
          _myCurrency = currency;
          _currencyIndex = i;
          break;
        }
      }

      // 2. Priority: Check saved currency if active
      if (_myCurrency == null &&
          currencyCode != null &&
          currencyCode.isNotEmpty) {
        for (int i = 0; i < _configModel!.currencyList!.length; i++) {
          var currency = _configModel!.currencyList![i];
          if (currency.code == currencyCode && currency.status != false) {
            _myCurrency = currency;
            _currencyIndex = i;
            break;
          }
        }
      }

      // 3. Priority: First active currency
      if (_myCurrency == null) {
        for (int i = 0; i < _configModel!.currencyList!.length; i++) {
          var currency = _configModel!.currencyList![i];
          if (currency.status != false) {
            _myCurrency = currency;
            _currencyIndex = i;
            break;
          }
        }
      }

      // 4. Fallback: First currency in list
      if (_myCurrency == null) {
        _myCurrency = _configModel!.currencyList![0];
        _currencyIndex = 0;
      }

      // Always save resolved currency to SharedPreferences to purge old USD preference. Where a customer may choose, only a choice is
      // kept, so that whoever made none goes on with what the shop names.
      if (_myCurrency != null && !mayChooseCurrency) {
        splashServiceInterface
            ?.setCurrency(_myCurrency!.code ?? HomeCountry.current.currency);
      }
    }
  }

  /// Re-read just the payment options from `/api/v1/config`.
  ///
  /// Which payment methods exist is decided entirely by the admin panel, and the app holds a cached
  /// copy of the config (it renders the cached one first so the UI is instant). That cache is the
  /// reason a gateway switched off in the admin panel could still appear on the payment sheet — and a
  /// customer picking a method the server will then refuse gets an error they cannot act on. So the
  /// checkout re-reads this on open.
  ///
  /// Deliberately NOT `initConfig`: that also reloads the theme, the currency and the maintenance
  /// state, and rebuilding all of that while someone is choosing how to pay is both slow and visibly
  /// disruptive. Only the payment fields are replaced here.
  ///
  /// A failure is silent and leaves the cached list in place. The checkout still works, and the server
  /// refuses anything that is genuinely switched off, so a stale list cannot take a payment through a
  /// disabled gateway — it can only offer one that then says no.
  Future<void> refreshPaymentMethods() async {
    if (_configModel == null) return;

    try {
      final ApiResponseModel apiResponse =
          await splashServiceInterface!.getConfig();

      if (apiResponse.response == null ||
          apiResponse.response!.statusCode != 200) {
        return;
      }

      final ConfigModel fresh =
          ConfigModel.fromJson(apiResponse.response!.data);

      _configModel!.paymentMethods = fresh.paymentMethods;
      // The storefront's own list is per market, so a cached one is exactly what goes stale when the customer changes storefront.
      _configModel!.storefrontPaymentMethods = fresh.storefrontPaymentMethods;
      _configModel!.storefrontPayLaterMethods = fresh.storefrontPayLaterMethods;
      _configModel!.showsPlansOfAProduct = fresh.showsPlansOfAProduct;
      _configModel!.showsPlansOfTheBasket = fresh.showsPlansOfTheBasket;
      _configModel!.asksForTheWaysToPay = fresh.asksForTheWaysToPay;
      _configModel!.digitalPayment = fresh.digitalPayment;
      _configModel!.cashOnDelivery = fresh.cashOnDelivery;
      _configModel!.offlinePayment = fresh.offlinePayment;
      _configModel!.paymentMethodImagePath = fresh.paymentMethodImagePath;

      notifyListeners();
    } catch (_) {
      // Keep the cached list; see above.
    }
  }

  Future<void> getBusinessPagesList(String type) async {
    ApiResponseModel apiResponse =
        await splashServiceInterface!.getBusinessPages(type);
    if (apiResponse.response != null &&
        apiResponse.response!.statusCode == 200) {
      if (type == 'default') {
        _defaultBusinessPages = [];
        apiResponse.response?.data.forEach((data) {
          _defaultBusinessPages?.add(BusinessPageModel.fromJson(data));
        });
      } else {
        _businessPages = [];
        apiResponse.response?.data.forEach((data) {
          _businessPages?.add(BusinessPageModel.fromJson(data));
        });
      }
    } else {
      ApiChecker.checkApi(apiResponse);
    }

    notifyListeners();
  }

  void setCurrency(int index) {
    splashServiceInterface!
        .setCurrency(_configModel!.currencyList![index].code!);
    getCurrencyData(_configModel!.currencyList![index].code);
    notifyListeners();
  }

  void initSharedPrefData() {
    splashServiceInterface!.initSharedData();
  }

  void setFromSetting(bool isSetting) {
    _fromSetting = isSetting;
  }

  bool? showIntro() {
    return splashServiceInterface!.showIntro();
  }

  void disableIntro() {
    splashServiceInterface!.disableIntro();
  }

  void changeAnnouncementOnOff(bool on) {
    _onOff = !_onOff;
    notifyListeners();
  }

  Timer? _untilMaintenance;

  @override
  void dispose() {
    _untilMaintenance?.cancel();
    super.dispose();
  }

  void _startTimer(DateTime startTime) {
    _untilMaintenance?.cancel();
    _untilMaintenance =
        Timer.periodic(const Duration(seconds: 30), (Timer timer) {
      DateTime now = DateTime.now();

      if (now.isAfter(startTime) || now.isAtSameMomentAs(startTime)) {
        timer.cancel();
        RouterHelper.getMaintenanceRoute(action: RouteAction.pushReplacement);
      }
    });
  }

  void setMaintenanceContext(BuildContext context) {
    _buildContext = context;
  }

  void removeMaintenanceContext() {
    _buildContext = null;
  }

  bool isMaintenanceModeScreen() {
    if (_buildContext == null ||
        configModel?.maintenanceModeData?.maintenanceStatus == 1) {
      return false;
    }
    return ModalRoute.of(_buildContext!)?.settings.name == 'MaintenanceScreen';
  }
}
