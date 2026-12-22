import 'package:dio/dio.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:syriapharmacy/data/local/cache_response.dart';
import 'package:syriapharmacy/data/model/api_response.dart';
import 'package:syriapharmacy/features/order/controllers/order_controller.dart';
import 'package:syriapharmacy/features/order/domain/services/order_service_interface.dart';
import 'package:syriapharmacy/features/storefront/storefront_config.dart';

/// A2-08, the app's half: a customer can narrow their own order history to one market.
///
/// The website's history page has had this filter since the market columns landed, and the app had only the market
/// LABEL on each row -- so a customer with orders in two markets could see which market each order was sold in and
/// could not ask for one market's orders. The server has taken the filter the whole time: `?storefront=` on the order
/// list, narrowed by `OrderMarketReading::narrowToPickedMarket`, which with nothing sent answers every market's orders
/// exactly as it always has.
///
/// What is driven here is the CONTROLLER and what it asks the server for, because that is where the rule lives: which
/// markets are worth offering, what is sent when one is picked, and what is sent when the customer goes back to all of
/// them. The widget is a `DropdownButton` over `marketsToOffer` and holds no rule of its own.
///
/// Three rules, and the second is the one a filter gets wrong:
///
///  1. **Nothing is sent unless the customer picked a market.** A history narrowed by default to the storefront the app
///     happens to be serving would hide a customer's own past the moment they switched markets.
///  2. **The set of markets only ever grows.** Once a market is picked the page in hand names one market by
///     construction, so a chooser built from the page in hand would offer one market and leave the customer no way
///     back to the others. Every market any answer has named is kept, and a market can only enter because the server
///     named it.
///  3. **A filter is offered only to a customer who has bought in more than one market**, which is the rule
///     `marketsOfCustomer()` applies on the website. One market is nothing to choose between.
///
/// The suite runs twice, as this repository's storefront suites do: with the flag off -- every installation today --
/// the orders name no market at all and NOTHING is offered, which is what keeps the screen as it is; with
/// `--dart-define=GCC_STOREFRONTS_ENABLED=true` the markets are read and the filter appears.
class _RecordingOrderService implements OrderServiceInterface {
  _RecordingOrderService(this._marketsOfEachPage);

  /// The market each successive answer's two orders carry, so a page can hold two markets or one.
  final List<List<String?>> _marketsOfEachPage;

  /// What was asked for, in order: the market sent with each request, `(none)` when none was.
  final List<String> marketsAsked = <String>[];

  int _page = 0;

  @override
  Future<dynamic> getOrderList(int offset, String status,
      {String? type, String? market}) async {
    marketsAsked.add(market ?? '(none)');
    final List<String?> markets =
        _marketsOfEachPage[_page.clamp(0, _marketsOfEachPage.length - 1)];
    _page++;

    return ApiResponseModel.withSuccess(Response<dynamic>(
      requestOptions: RequestOptions(path: '/customer/order/list'),
      statusCode: 200,
      data: <String, dynamic>{
        'total_size': markets.length,
        'limit': '10',
        'offset': '$offset',
        'orders': <Map<String, dynamic>>[
          for (final String? each in markets) _anOrderSoldIn(each),
        ],
      },
    ));
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName}');
}

/// One order of the history, as the server answers it: its own columns, and the market among them.
Map<String, dynamic> _anOrderSoldIn(String? market) => <String, dynamic>{
      'id': market == null ? 1 : market.hashCode.abs(),
      'customer_id': 1,
      'is_guest': 0,
      'order_amount': 100,
      'discount_amount': 0,
      'shipping_cost': 0,
      'extra_discount': 0,
      'admin_commission': 0,
      'order_status': 'pending',
      'payment_status': 'unpaid',
      'storefront_country': market,
      'currency_code': market == null ? null : 'SAR',
      'currency_rate': 1,
    };

/// The controller with a database of its own in memory: the history keeps the delivered list in the app's one, which
/// needs a device to find a directory for, and this suite is about what the controller ASKS for.
OrderController _controllerOf(_RecordingOrderService service) =>
    OrderController(
        orderServiceInterface: service,
        localDatabase: AppDatabase.forTesting(NativeDatabase.memory()));

void main() {
  group('the markets a history offers', () {
    test(
        'are none while storefronts are off, however many markets the orders name',
        () async {
      final _RecordingOrderService service =
          _RecordingOrderService(<List<String?>>[
        <String?>['SA', 'KW']
      ]);
      final OrderController controller = _controllerOf(service);

      await controller.getOrderList(1, 'ongoing');

      expect(controller.marketsToOffer, isEmpty,
          reason:
              'a market was offered on a platform whose orders carry no market');
    }, skip: StorefrontConfig.enabled);

    test(
        'are the markets of the unfiltered history, once there is more than one',
        () async {
      final _RecordingOrderService service =
          _RecordingOrderService(<List<String?>>[
        <String?>['SA', 'KW']
      ]);
      final OrderController controller = _controllerOf(service);

      await controller.getOrderList(1, 'ongoing');

      expect(controller.marketsToOffer, <String>['KW', 'SA']);
    }, skip: !StorefrontConfig.enabled);

    test('are none for a customer who has bought in one market only', () async {
      final _RecordingOrderService service =
          _RecordingOrderService(<List<String?>>[
        <String?>['SA', 'SA']
      ]);
      final OrderController controller = _controllerOf(service);

      await controller.getOrderList(1, 'ongoing');

      expect(controller.marketsToOffer, isEmpty,
          reason: 'one market is nothing to choose between');
    }, skip: !StorefrontConfig.enabled);

    /// The case that kills the naive implementation: a chooser recomputed from the page in hand. The second answer is
    /// the narrowed one and names Kuwait alone, so a chooser that read it would offer Kuwait and nothing else.
    test('keep a market the customer has narrowed away from', () async {
      final _RecordingOrderService service =
          _RecordingOrderService(<List<String?>>[
        <String?>['SA', 'KW'],
        <String?>['KW'],
      ]);
      final OrderController controller = _controllerOf(service);

      await controller.getOrderList(1, 'ongoing');
      await controller.pickMarket('KW');

      expect(controller.marketsToOffer, <String>['KW', 'SA'],
          reason:
              'the filtered page named one market and the chooser lost the way back to the other');
    }, skip: !StorefrontConfig.enabled);
  });

  group('what the history asks the server for', () {
    test('names no market until the customer picks one', () async {
      final _RecordingOrderService service =
          _RecordingOrderService(<List<String?>>[
        <String?>['SA', 'KW']
      ]);
      final OrderController controller = _controllerOf(service);

      await controller.getOrderList(1, 'ongoing');

      expect(service.marketsAsked, <String>['(none)']);
      expect(controller.pickedMarket, isNull);
    });

    test('names the market the customer picked, from its first page', () async {
      final _RecordingOrderService service =
          _RecordingOrderService(<List<String?>>[
        <String?>['SA', 'KW'],
        <String?>['KW'],
      ]);
      final OrderController controller = _controllerOf(service);

      await controller.getOrderList(1, 'ongoing');
      await controller.pickMarket('KW');

      expect(service.marketsAsked, <String>['(none)', 'KW']);
      expect(controller.pickedMarket, 'KW');
    });

    test('names no market again when the customer goes back to all of them',
        () async {
      final _RecordingOrderService service =
          _RecordingOrderService(<List<String?>>[
        <String?>['SA', 'KW'],
        <String?>['KW'],
        <String?>['SA', 'KW'],
      ]);
      final OrderController controller = _controllerOf(service);

      await controller.getOrderList(1, 'ongoing');
      await controller.pickMarket('KW');
      await controller.pickMarket(null);

      expect(service.marketsAsked, <String>['(none)', 'KW', '(none)']);
      expect(controller.pickedMarket, isNull);
    });

    test('asks for nothing when the market picked is the one already picked',
        () async {
      final _RecordingOrderService service =
          _RecordingOrderService(<List<String?>>[
        <String?>['SA', 'KW'],
        <String?>['KW'],
      ]);
      final OrderController controller = _controllerOf(service);

      await controller.getOrderList(1, 'ongoing');
      await controller.pickMarket('KW');
      await controller.pickMarket('KW');

      expect(service.marketsAsked, <String>['(none)', 'KW'],
          reason: 'choosing the market already chosen read the history again');
    });

    test('carries the picked market into the next page of the same history',
        () async {
      final _RecordingOrderService service =
          _RecordingOrderService(<List<String?>>[
        <String?>['SA', 'KW'],
        <String?>['KW'],
        <String?>['KW'],
      ]);
      final OrderController controller = _controllerOf(service);

      await controller.getOrderList(1, 'ongoing');
      await controller.pickMarket('KW');
      await controller.getOrderList(2, 'ongoing');

      expect(service.marketsAsked, <String>['(none)', 'KW', 'KW'],
          reason:
              'the second page of a narrowed history was asked for unnarrowed');
    });
  });
}
