import 'dart:convert';

import 'package:syriapharmacy/utill/app_constants.dart';

/// The customer standing on one of the pages the shop's own server ends a payment with. It says that they are back; whether it is paid is the
/// server's to answer (`WhetherItIsPaid`).
class PaymentReturn {
  const PaymentReturn._(
      {required this.isUnpaid, required this.isNewUser, required this.orders});

  /// The server ended the payment without money.
  final bool isUnpaid;

  /// The payment opened the account the checkout asked for.
  final bool isNewUser;

  /// The orders the server names, as it writes them: none for a top-up and for a payment whose order is still being made.
  final String orders;

  /// What [url] says, or null for every page but those: a gateway and the pages of a bank on the way may write what they like into an
  /// address. The shop is where the app talks to, and where the server started this payment ([startedAt]).
  static PaymentReturn? of(String url, {required String startedAt}) {
    final Uri? page = Uri.tryParse(url);
    if (page == null || !(page.isScheme('https') || page.isScheme('http'))) {
      return null;
    }
    final Set<String?> shop = <String?>{
      Uri.parse(AppConstants.baseUrl).host,
      Uri.tryParse(startedAt)?.host,
    };
    if (page.host.isEmpty || !shop.contains(page.host)) return null;

    final Map<String, String> told = page.queryParameters;
    final String last = page.pathSegments
        .lastWhere((String segment) => segment.isNotEmpty, orElse: () => '');
    final String ending =
        last == 'web-payment' ? 'payment-${told['flag'] ?? ''}' : last;
    if (!_endings.contains(ending)) return null;

    return PaymentReturn._(
      isUnpaid: ending != 'payment-success',
      isNewUser: told['new_user'] == '1',
      orders: _ordersIn(told['order_ids']),
    );
  }

  static const Set<String> _endings = <String>{
    'payment-success',
    'payment-fail',
    'payment-cancel'
  };

  static String _ordersIn(String? written) {
    try {
      return utf8.decode(base64.decode(written ?? ''));
    } on FormatException {
      return '';
    }
  }
}
