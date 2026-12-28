import 'dart:async';
import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:flutter/material.dart';
import 'package:syriapharmacy/data/local/cache_response.dart';
import 'package:syriapharmacy/data/model/api_response.dart';
import 'package:syriapharmacy/features/deal/domain/models/flash_deal_model.dart';
import 'package:syriapharmacy/features/deal/domain/services/flash_deal_service_interface.dart';
import 'package:syriapharmacy/features/product/domain/models/product_model.dart';
import 'package:syriapharmacy/features/storefront/storefront_change_notifier.dart';
import 'package:syriapharmacy/features/storefront/storefront_scope.dart';
import 'package:syriapharmacy/helper/api_checker.dart';
import 'package:syriapharmacy/main.dart';
import 'package:syriapharmacy/utill/app_constants.dart';
import 'package:intl/intl.dart';

class FlashDealController extends ChangeNotifier with StorefrontChangeAware {
  final FlashDealServiceInterface flashDealServiceInterface;

  /// The database the deal is kept in: the app's one, unless a test hands in another.
  final AppDatabase? localDatabase;

  FlashDealController({
    required this.flashDealServiceInterface,
    this.localDatabase,
    StorefrontChangeNotifier? storefrontChangeNotifier,
  }) {
    followStorefrontChanges(storefrontChangeNotifier);
  }

  AppDatabase get _database => localDatabase ?? database;

  FlashDealModel? _flashDeal;
  final List<Product> _flashDealList = [];
  Duration? _duration;
  Timer? _timer;
  FlashDealModel? get flashDeal => _flashDeal;
  List<Product> get flashDealList => _flashDealList;
  Duration? get duration => _duration;
  DateTime? _endsAt;

  /// The moment the deal is over, for a clock that counts by itself.
  DateTime? get endsAt => _endsAt;
  int? _currentIndex;
  int? get currentIndex => _currentIndex;
  bool _hasAnswered = false;

  /// Whether the shop has said which deal runs now, or that none does.
  bool get hasAnswered => _hasAnswered;

  Future<void> getFlashDealList(bool reload, bool notify) async {
    // The deal is read and kept for the storefront the customer is on now; if they choose another while an answer is on its way, that
    // answer is neither shown nor kept.
    final String? storefront = StorefrontScope.current;

    var localData =
        await _database.getCacheResponseById(AppConstants.flashDealUri);
    if (!StorefrontScope.isCurrent(storefront)) return;

    CacheResponseData? localData2;

    if (localData != null) {
      // With no live deal the endpoint answers a bare `null` — cached or fresh,
      // that is "no deal", not a parseable model.
      final dynamic cached = jsonDecode(localData.response);
      _flashDeal =
          cached is Map<String, dynamic> ? FlashDealModel.fromJson(cached) : null;

      if (_flashDeal?.id != null) {
        // The deal runs through the end of its end_date day — the countdown
        // is the true remainder, and it stops at zero instead of inventing time.
        final DateTime endTime = _endsAt = DateFormat("yyyy-MM-dd")
            .parse(_flashDeal!.endDate!)
            .add(const Duration(days: 1));

        _duration = endTime.difference(DateTime.now());
        if (_duration!.isNegative) _duration = Duration.zero;

        _timer?.cancel();

        _timer = null;

        if (_duration! > Duration.zero) {
          _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
            _duration = _duration! - const Duration(seconds: 1);

            if (_duration! <= Duration.zero) {
              _duration = Duration.zero;
              timer.cancel();
            }

            notifyListeners();
          });
        }

        localData2 = await _database
            .getCacheResponseById(AppConstants.flashDealProductUri);
        if (!StorefrontScope.isCurrent(storefront)) return;

        // if (localData2 != null) {
        //   _flashDealList.clear();
        //   var products = jsonDecode(localData2.response);
        //
        //   products.forEach(
        //       (flashDeal) => _flashDealList.add(Product.fromJson(flashDeal)));
        //   _currentIndex = 0;
        // }
        if (localData2 != null) {
          _flashDealList.clear();
          final dynamic decoded = jsonDecode(localData2.response);

          final List productsList = decoded is Map
              ? (decoded['products'] as List? ?? const [])
              : (decoded as List? ?? const []);

          for (final flashDeal in productsList) {
            _flashDealList.add(Product.fromJson(flashDeal));
          }
          _currentIndex = 0;
        }
      }
      notifyListeners();
    }

    if (_flashDealList.isEmpty || reload) {
      ApiResponseModel apiResponse =
          await flashDealServiceInterface.getFlashDeal();
      if (!StorefrontScope.isCurrent(storefront)) return;

      if (apiResponse.response != null &&
          apiResponse.response!.statusCode == 200) {
        final dynamic fresh = apiResponse.response!.data;
        _flashDeal =
            fresh is Map<String, dynamic> ? FlashDealModel.fromJson(fresh) : null;

        if (localData != null) {
          await _database.updateCacheResponse(
              AppConstants.flashDealUri,
              CacheResponseCompanion(
                endPoint: const Value(AppConstants.flashDealUri),
                header: Value(jsonEncode(apiResponse.response!.headers.map)),
                response: Value(jsonEncode(apiResponse.response!.data)),
              ));
        } else {
          await _database.insertCacheResponse(
            CacheResponseCompanion(
              endPoint: const Value(AppConstants.flashDealUri),
              header: Value(jsonEncode(apiResponse.response!.headers.map)),
              response: Value(jsonEncode(apiResponse.response!.data)),
            ),
          );
        }

        if (_flashDeal?.id != null) {
          // The deal runs through the end of its end_date day — the countdown
          // is the true remainder, and it stops at zero instead of inventing time.
          final DateTime endTime = _endsAt = DateFormat("yyyy-MM-dd")
              .parse(_flashDeal!.endDate!)
              .add(const Duration(days: 1));

          _duration = endTime.difference(DateTime.now());
          if (_duration!.isNegative) _duration = Duration.zero;

          _timer?.cancel();

          _timer = null;

          if (_duration! > Duration.zero) {
            _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
              _duration = _duration! - const Duration(seconds: 1);

              if (_duration! <= Duration.zero) {
                _duration = Duration.zero;
                timer.cancel();
              }

              notifyListeners();
            });
          }

          ApiResponseModel megaDealResponse =
              await flashDealServiceInterface.get(_flashDeal!.id.toString());
          if (!StorefrontScope.isCurrent(storefront)) return;

          if (megaDealResponse.response != null &&
              megaDealResponse.response!.statusCode == 200) {
            _flashDealList.clear();
            // The endpoint answers {total_size, products: [...]}; older builds of the API sent a
            // bare list. A Map's forEach takes (key, value) — feeding it the single-argument
            // closure below was an unhandled type error that killed the whole screen.
            final dealData = megaDealResponse.response!.data;
            final dealRows = dealData is Map
                ? (dealData['products'] as List? ?? const [])
                : (dealData as List? ?? const []);
            for (final flashDeal in dealRows) {
              _flashDealList.add(Product.fromJson(flashDeal));
            }
            _currentIndex = 0;
            _hasAnswered = true;

            if (localData2 != null) {
              await _database.updateCacheResponse(
                  AppConstants.flashDealProductUri,
                  CacheResponseCompanion(
                    endPoint: const Value(AppConstants.flashDealProductUri),
                    header: Value(
                        jsonEncode(megaDealResponse.response!.headers.map)),
                    response:
                        Value(jsonEncode(megaDealResponse.response!.data)),
                  ));
            } else {
              await _database.insertCacheResponse(
                CacheResponseCompanion(
                  endPoint: const Value(AppConstants.flashDealProductUri),
                  header:
                      Value(jsonEncode(megaDealResponse.response!.headers.map)),
                  response: Value(jsonEncode(megaDealResponse.response!.data)),
                ),
              );
            }
            notifyListeners();
          } else {
            ApiChecker.checkApi(megaDealResponse);
          }
        } else {
          _forgetTheDeal();
          _hasAnswered = true;
          notifyListeners();
        }
      } else {
        ApiChecker.checkApi(apiResponse);
      }
    }
  }

  void _forgetTheDeal() {
    _timer?.cancel();
    _timer = null;
    _flashDeal = null;
    _flashDealList.clear();
    _duration = null;
    _endsAt = null;
    _currentIndex = null;
  }

  /// The customer is on another storefront: the deal, its products and the countdown to its end belong to the one they left.
  @override
  Future<void> onStorefrontChanged(StorefrontChange change) async {
    _forgetTheDeal();
    _hasAnswered = false;
    notifyListeners();

    await getFlashDealList(true, true);
  }

  void setCurrentIndex(int index) {
    _currentIndex = index;
    notifyListeners();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}
