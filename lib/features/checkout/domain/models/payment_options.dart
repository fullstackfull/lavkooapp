import 'package:syriapharmacy/features/checkout/domain/models/email_asked.dart';
import 'package:syriapharmacy/features/splash/domain/models/config_model.dart';

/// A payment the customer has started and nobody can say the end of yet, in the money and the shop it was started in.
class OpenPayment {
  const OpenPayment._(this._told);

  final Map<dynamic, dynamic> _told;

  String get id => '${_told['payment_id']}';

  /// As the server wrote it, with the decimals of [currency].
  String get sum => '${_told['amount'] ?? ''}';

  String get currency => '${_told['currency'] ?? ''}';

  String? get market => _told['market']?.toString();

  /// Where it can still be paid: the same code, the same number or the same request again. Null where there is nothing to open.
  String? get page =>
      '${_told['page'] ?? ''}'.isEmpty ? null : '${_told['page']}';

  static OpenPayment? fromJson(dynamic told) =>
      told is Map && '${told['payment_id'] ?? ''}'.isNotEmpty
          ? OpenPayment._(told)
          : null;
}

/// What the shop answered to "how may this be paid, here and now": the ways in the order they are shown in, and the payment that is still open.
///
/// [methods] is null where the shop chooses nothing here, and then the lists of the config stand. An empty list is an answer: there is no way to
/// pay, and nothing else fills it.
class PaymentOptions {
  const PaymentOptions({
    required this.methods,
    required this.inOrder,
    this.marked,
    this.seen,
    this.openPayment,
    this.email,
    this.isBeingPaid = false,
  });

  static const Set<String> ownWays = <String>{cash, wallet, transfer};

  static const String cash = 'cash_on_delivery';
  static const String wallet = 'wallet';
  static const String transfer = 'offline_payment';

  /// The gateways alone; the ways that are the shop's own stand in [inOrder].
  final List<PaymentMethods>? methods;

  /// Every way by its key, as the page shows them.
  final List<String> inOrder;

  /// The way the shop marks for a customer who has chosen none.
  final String? marked;

  /// The market, the currency and the sum this was answered for. It goes back with the start, so that nothing is paid that nobody saw.
  final String? seen;

  final OpenPayment? openPayment;

  /// Null where the market asks for no e-mail address.
  final EmailAsked? email;

  /// Whether [openPayment] is for this very basket or order, which is then not paid a second time.
  final bool isBeingPaid;

  factory PaymentOptions.fromJson(Map<dynamic, dynamic> json) {
    final List<String>? named =
        (json['in_order'] as List?)?.map((dynamic key) => '$key').toList();
    final List<PaymentMethods>? told = _methodsIn(json['methods']);

    return PaymentOptions(
      methods: told
          ?.where((PaymentMethods way) => !ownWays.contains(way.keyName))
          .toList(),
      inOrder: named ??
          <String>[
            for (final PaymentMethods way in told ?? const <PaymentMethods>[])
              if (way.keyName case final String key) key,
          ],
      marked: told
          ?.where((PaymentMethods way) => way.isDefault)
          .firstOrNull
          ?.keyName,
      seen: json['seen']?.toString(),
      openPayment: OpenPayment.fromJson(json['open_payment']),
      email: EmailAsked.fromJson(json['customer_email']),
      isBeingPaid: json['is_being_paid'] == true,
    );
  }

  /// What a refused start was answered with: the ways there are now.
  static PaymentOptions? ofARefusal(dynamic body) =>
      body is Map && body['methods_available_now'] is List
          ? PaymentOptions.fromJson(
              <String, dynamic>{'methods': body['methods_available_now']})
          : null;

  bool lets(String ownWay) => methods == null || inOrder.contains(ownWay);

  static List<PaymentMethods>? _methodsIn(dynamic told) => told is List
      ? <PaymentMethods>[
          for (final dynamic way in told)
            if (way is Map)
              PaymentMethods.fromJson(Map<String, dynamic>.from(way)),
        ]
      : null;
}
