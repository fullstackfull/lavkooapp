import 'package:provider/provider.dart';
import 'package:syriapharmacy/features/checkout/controllers/checkout_controller.dart';
import 'package:syriapharmacy/main.dart';

/// The e-mail address that goes with a payment, for every door a payment starts at. Nothing is added where the shop did not ask.
class EmailWithThePayment {
  const EmailWithThePayment._();

  /// The name the shop knows it by; a refusal for want of it carries the same.
  static const String field = 'customer_email';

  static String? get _written =>
      Get.context?.read<CheckoutController?>()?.emailToSend;

  static Map<String, String> get fields => <String, String>{
        if (_written case final String address) field: address,
      };

  static String get inTheAddress => switch (_written) {
        final String address => '&$field=${Uri.encodeQueryComponent(address)}',
        null => '',
      };
}
