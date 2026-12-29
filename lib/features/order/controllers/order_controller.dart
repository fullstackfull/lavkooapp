import 'dart:convert';

import 'package:dio/dio.dart' show Response;
import 'package:drift/drift.dart';
import 'package:syriapharmacy/data/local/cache_response.dart';
import 'package:syriapharmacy/data/model/api_response.dart';
import 'package:syriapharmacy/features/order/domain/models/order_model.dart';
import 'package:syriapharmacy/features/order/domain/services/order_service_interface.dart';
import 'package:syriapharmacy/features/storefront/storefront_scope.dart';
import 'package:syriapharmacy/helper/api_checker.dart';
import 'package:syriapharmacy/helper/newest_list.dart';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:syriapharmacy/main.dart';
import 'package:syriapharmacy/utill/app_constants.dart';

class OrderController with ChangeNotifier {
  final OrderServiceInterface orderServiceInterface;

  /// The database the delivered orders are kept in: the app's one, unless a test hands in another.
  final AppDatabase? localDatabase;

  OrderController({required this.orderServiceInterface, this.localDatabase});

  AppDatabase get _database => localDatabase ?? database;

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  OrderModel? orderModel;
  OrderModel? deliveredOrderModel;

  /// The market the customer is filtering their history by, or null for every market.
  ///
  /// Null is not "the market I am on": a history narrowed to the storefront the app happens to be serving would hide a
  /// customer's own past the moment they switched, and the website's rule -- which this follows -- is that with nothing
  /// picked the history is every market, exactly as it has always been.
  String? _pickedMarket;
  String? get pickedMarket => _pickedMarket;

  /// Every market this customer has orders in, as the UNFILTERED history answered them.
  ///
  /// Remembered rather than recomputed from the list in hand, because the list in hand is the FILTERED one once a market
  /// is picked, and a chooser that read it would offer one market and lose the way back. Empty while storefronts are
  /// off, because the orders then name no market at all (`OrderMarket.countryToShow`), which is what keeps today's
  /// screen exactly as it is.
  final Set<String> _marketsOfTheirOrders = <String>{};

  /// The markets to offer, in order, or none: a filter is worth offering only to a customer who has bought in more than
  /// one, which is the rule the website's own history page applies.
  List<String> get marketsToOffer {
    if (_marketsOfTheirOrders.length < 2) {
      return <String>[];
    }

    final List<String> markets = _marketsOfTheirOrders.toList()..sort();

    return markets;
  }

  /// Picks a market, or every market with null, and reads the history again from its first page.
  Future<void> pickMarket(String? market, {String? type}) async {
    if (_pickedMarket == market) {
      return;
    }

    _pickedMarket = market;
    notifyListeners();

    await getOrderList(1, selectedType, type: type, refresh: true);
  }

  final NewestList _history = NewestList();

  /// Whether the shop did not give the history that was asked for last.
  bool _isHistoryMissing = false;
  bool get isHistoryMissing => _isHistoryMissing;

  /// Reads a page of the history, or with the type `reorder` what the home page offers to order again. False where it did not come.
  Future<bool> getOrderList(int offset, String status,
      {String? type, bool refresh = false}) {
    return type == 'reorder'
        ? _readWhatCanBeOrderedAgain(status)
        : _readTheHistory(offset, status, refresh: refresh);
  }

  Future<bool> _readTheHistory(int offset, String status,
      {required bool refresh}) async {
    // The orders a customer sees are read and kept for the storefront they are on now; if they choose another while an answer is on its
    // way, that answer is neither shown nor kept.
    final String? storefront = StorefrontScope.current;

    final int history = _history.askedFor(page: offset);
    if (offset == 1) {
      orderModel = null;
      _isHistoryMissing = false;
      if (refresh) {
        notifyListeners();
      }
    }

    final ApiResponseModel apiResponse = await orderServiceInterface
        .getOrderList(offset, status, market: _pickedMarket);
    if (!StorefrontScope.isCurrent(storefront) || !_history.isStill(history)) {
      return true;
    }

    final bool hasCome = apiResponse.response?.statusCode == 200;
    if (hasCome) {
      _showPage(offset, OrderModel.fromJson(apiResponse.response?.data));
    } else {
      _isHistoryMissing = offset == 1;
      ApiChecker.checkApi(apiResponse, isQuiet: true);
    }
    notifyListeners();
    return hasCome;
  }

  void _showPage(int offset, OrderModel page) {
    if (offset == 1) {
      orderModel = page;
    } else {
      orderModel!.orders!.addAll(page.orders!);
      orderModel!.offset = page.offset;
      orderModel!.totalSize = page.totalSize;
    }
    _rememberTheMarketsOf(page);
  }

  /// The delivered orders for the shelf of the home page, first as they were kept on the phone.
  Future<bool> _readWhatCanBeOrderedAgain(String status) async {
    final String? storefront = StorefrontScope.current;

    final kept = await _database.getCacheResponseById(AppConstants.orderUri);
    if (!StorefrontScope.isCurrent(storefront)) return true;
    if (kept != null) {
      deliveredOrderModel = OrderModel.fromJson(jsonDecode(kept.response));
      notifyListeners();
    }

    final ApiResponseModel apiResponse =
        await orderServiceInterface.getOrderList(1, status, type: 'reorder');
    if (!StorefrontScope.isCurrent(storefront)) return true;

    final bool hasCome = apiResponse.response?.statusCode == 200;
    if (hasCome) {
      deliveredOrderModel = OrderModel.fromJson(apiResponse.response?.data);
      _rememberTheMarketsOf(deliveredOrderModel);
      await _keep(apiResponse.response!, isKept: kept != null);
    } else {
      ApiChecker.checkApi(apiResponse);
    }
    notifyListeners();
    return hasCome;
  }

  Future<void> _keep(Response response, {required bool isKept}) async {
    final CacheResponseCompanion row = CacheResponseCompanion(
      endPoint: const Value(AppConstants.orderUri),
      header: Value(jsonEncode(response.headers.map)),
      response: Value(jsonEncode(response.data)),
    );
    isKept
        ? await _database.updateCacheResponse(AppConstants.orderUri, row)
        : await _database.insertCacheResponse(row);
  }

  /// Adds the markets an answer names to the ones this customer is known to have orders in.
  ///
  /// It only ever ADDS, and that is the whole rule. A chooser built from the page in hand would offer one market the
  /// moment a market was picked -- a narrowed page names one market by construction -- and the customer would have no
  /// way back to the others. So every market any answer has named is kept, and a market can only enter the set because
  /// the server named it.
  ///
  /// The market of each order is read through `countryToShow`, which answers nothing while storefronts are off, so the
  /// set stays empty on today's platform and no chooser is offered at all.
  void _rememberTheMarketsOf(OrderModel? model) {
    for (final Orders order in model?.orders ?? <Orders>[]) {
      final String? market = order.market?.countryToShow();

      if (market != null) {
        _marketsOfTheirOrders.add(market);
      }
    }
  }

  int _orderTypeIndex = 0;
  int get orderTypeIndex => _orderTypeIndex;

  String selectedType = 'ongoing';
  void setIndex(int index, {bool notify = true}) {
    _orderTypeIndex = index;
    if (notify) {
      notifyListeners();
    }
    if (_orderTypeIndex == 0) {
      selectedType = 'ongoing';
      getOrderList(1, 'ongoing');
    } else if (_orderTypeIndex == 1) {
      selectedType = 'delivered';
      getOrderList(1, 'delivered');
    } else if (_orderTypeIndex == 2) {
      selectedType = 'canceled';
      getOrderList(1, 'canceled');
    }
    if (notify) {
      notifyListeners();
    }
  }

  Orders? trackingModel;

  /// Set when the last tracking read did not come back with an order.
  ///
  /// The screen has no other way to tell "still loading" from "there is nothing to show": the old
  /// code left `trackingModel` exactly as it found it on any failure, so a 404 produced a spinner
  /// that never stopped, and — worse — a second lookup that failed kept rendering the PREVIOUS
  /// order's timeline underneath the new order's number.
  bool _trackingFailed = false;
  bool get trackingFailed => _trackingFailed;

  Future<void> initTrackingInfo(String orderID) async {
    // Cleared before the read, so nothing from the last order survives into this one.
    trackingModel = null;
    _trackingFailed = false;
    notifyListeners();

    ApiResponseModel apiResponse =
        await orderServiceInterface.getTrackingInfo(orderID);

    if (apiResponse.response != null &&
        apiResponse.response!.statusCode == 200 &&
        apiResponse.response!.data != null) {
      trackingModel = Orders.fromJson(apiResponse.response!.data);
    } else {
      _trackingFailed = true;
    }

    notifyListeners();
  }

  Future<ApiResponseModel> cancelOrder(
      BuildContext context, int? orderId) async {
    _isLoading = true;
    ApiResponseModel apiResponse =
        await orderServiceInterface.cancelOrder(orderId);
    if (apiResponse.response != null &&
        apiResponse.response!.statusCode == 200) {
      _isLoading = false;
    } else {
      _isLoading = false;
      ApiChecker.checkApi(apiResponse);
    }
    notifyListeners();
    return apiResponse;
  }

  void resetOrderList({bool isUpdate = true}) {
    orderModel = null;
    deliveredOrderModel = null;

    if (isUpdate) {
      notifyListeners();
    }
  }
}
