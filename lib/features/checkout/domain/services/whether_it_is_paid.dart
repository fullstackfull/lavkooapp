import 'dart:math';

import 'package:syriapharmacy/data/datasource/remote/dio/dio_client.dart';
import 'package:syriapharmacy/data/model/api_response.dart';
import 'package:syriapharmacy/di_container.dart';
import 'package:syriapharmacy/features/order/domain/repositories/order_repository.dart';
import 'package:syriapharmacy/features/order_details/domain/repositories/order_details_repository.dart';
import 'package:syriapharmacy/features/wallet/domain/repositories/wallet_repository.dart';

/// Asks the server whether a payment has arrived: is this order there and paid, is the money in the wallet. A no is never read out of silence,
/// so everything that is not a plain yes is "not known yet".
class WhetherItIsPaid {
  WhetherItIsPaid(
      {DioClient? dioClient,
      this.waits = const <Duration>[
        Duration(seconds: 1),
        Duration(seconds: 2),
        Duration(seconds: 4),
        Duration(seconds: 8),
      ]})
      : _dioClient = dioClient ?? sl<DioClient>();

  final DioClient _dioClient;

  /// How long to wait before each further question.
  final List<Duration> waits;

  /// The questions about a page the customer closed themselves. Mostly nothing was paid there, so they are not kept waiting for long.
  static const List<Duration> onceMore = <Duration>[Duration(seconds: 2)];

  /// Whether every one of [orders] is there and paid in full.
  Future<bool> areTheOrders(List<int> orders, {List<Duration>? waits}) =>
      orders.isEmpty
          ? Future<bool>.value(false)
          : _until(
              () async => (await Future.wait(orders.map(_isPaid)))
                  .every((bool isPaid) => isPaid),
              waits);

  Future<bool> _isPaid(int order) async {
    final dynamic told = _bodyOf(
        await OrderDetailsRepository(dioClient: _dioClient)
            .getOrderFromOrderId('$order'));

    return told is Map &&
        '${told['id']}' == '$order' &&
        told['payment_status'] == 'paid' &&
        (double.tryParse('${told['edit_due_amount']}') ?? 0) <= 0;
  }

  /// The number of the last top-up through a gateway, 0 for a wallet that never had one, and null where the server did not say.
  Future<int?> lastTopUp() async {
    final dynamic told = _bodyOf(await WalletRepository(dioClient: _dioClient)
        .getList(transactionTypes: <String>['added_via_payment_method']));
    if (told is! Map || told['wallet_transaction_list'] is! List) return null;

    return <int>[
      for (final dynamic row in told['wallet_transaction_list'] as List)
        if (row is Map) int.tryParse('${row['id']}') ?? 0,
    ].fold<int>(0, max);
  }

  /// Whether money has come into the wallet since [before], the last top-up when the page was opened.
  Future<bool> isTheTopUp({required int? before, List<Duration>? waits}) =>
      before == null
          ? Future<bool>.value(false)
          : _until(() async => (await lastTopUp() ?? 0) > before, waits);

  /// The number of the customer's last order, 0 for who never had one, and null where the server did not say.
  Future<int?> lastOrder() async => switch (await _lastOrders()) {
        null => null,
        final List<Map<dynamic, dynamic>> rows =>
          rows.map(_numberOf).fold<int>(0, max),
      };

  /// The orders that were paid since [before], the customer's last one when the page was opened. A payment makes the order it is for, so
  /// until it has arrived there is none.
  Future<List<int>> newOrders(
      {required int? before, List<Duration>? waits}) async {
    List<int> found = const <int>[];
    if (before == null) return found;
    await _until(() async {
      found = <int>[
        for (final Map<dynamic, dynamic> row
            in await _lastOrders() ?? const <Map<dynamic, dynamic>>[])
          if (_numberOf(row) > before && row['payment_status'] == 'paid')
            _numberOf(row),
      ];
      return found.isNotEmpty;
    }, waits);

    return found;
  }

  Future<List<Map<dynamic, dynamic>>?> _lastOrders() async {
    final dynamic told = _bodyOf(
        await OrderRepository(dioClient: _dioClient).getOrderList(1, 'all'));
    return told is Map && told['orders'] is List
        ? (told['orders'] as List).whereType<Map<dynamic, dynamic>>().toList()
        : null;
  }

  static int _numberOf(Map<dynamic, dynamic> row) =>
      int.tryParse('${row['id']}') ?? 0;

  Future<bool> _until(
      Future<bool> Function() isSo, List<Duration>? waits) async {
    for (final Duration wait in <Duration>[
      Duration.zero,
      ...waits ?? this.waits
    ]) {
      await Future<void>.delayed(wait);
      if (await isSo()) return true;
    }
    return false;
  }

  dynamic _bodyOf(ApiResponseModel answer) =>
      answer.response?.statusCode == 200 ? answer.response?.data : null;
}
