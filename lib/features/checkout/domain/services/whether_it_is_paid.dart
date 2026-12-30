import 'dart:math';

import 'package:syriapharmacy/data/datasource/remote/dio/dio_client.dart';
import 'package:syriapharmacy/data/model/api_response.dart';
import 'package:syriapharmacy/di_container.dart';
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

  /// Whether every one of [orders] is there and paid in full.
  Future<bool> areTheOrders(List<int> orders) => orders.isEmpty
      ? Future<bool>.value(false)
      : _until(() async => (await Future.wait(orders.map(_isPaid)))
          .every((bool isPaid) => isPaid));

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
  Future<bool> isTheTopUp({required int? before}) => before == null
      ? Future<bool>.value(false)
      : _until(() async => (await lastTopUp() ?? 0) > before);

  Future<bool> _until(Future<bool> Function() isSo) async {
    for (final Duration wait in <Duration>[Duration.zero, ...waits]) {
      await Future<void>.delayed(wait);
      if (await isSo()) return true;
    }
    return false;
  }

  dynamic _bodyOf(ApiResponseModel answer) =>
      answer.response?.statusCode == 200 ? answer.response?.data : null;
}
