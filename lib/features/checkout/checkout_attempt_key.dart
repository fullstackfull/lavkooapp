import 'package:flutter/foundation.dart';

/// The key that says which ATTEMPT a placement request belongs to (D1-11).
///
/// The platform's own checkout answers slowly -- the gateway hand-off waits on the provider, and the app gives up at 60 seconds -- so a
/// timeout here is routinely a placed order, and the tap that follows it used to create a second one: two stock decrements, two deliveries,
/// two cash-on-delivery collections, discovered only when both arrived.
///
/// The rule this holds, and the reason each half of it exists:
///
///  - **One key per attempt.** [begin] mints a key the first time and answers the SAME key while that attempt is unresolved, so a retry of
///    one submit carries the key the first request carried and a server that honours it answers with the first attempt's order.
///  - **Cleared only on a known outcome.** [end] is called when the answer is in, success or refusal, so the customer's next, deliberate
///    order is a NEW attempt with a new key.
///  - **An unanswered request keeps its key.** Nothing calls [end] there, deliberately: the order may exist, and a new key is exactly what
///    would create the second one.
///
/// It is a class of its own rather than two fields on the controller so that the rule can be proved without building a checkout screen.
class CheckoutAttemptKey {
  CheckoutAttemptKey({this.now});

  /// The clock, for a test that needs two attempts to be told apart; the real clock when null.
  final DateTime Function()? now;

  String? _key;
  int _counter = 0;

  /// The key of the attempt in flight, or null while none is.
  @visibleForTesting
  String? get current => _key;

  /// The key of this attempt: a new one when no attempt is in flight, and the one in flight otherwise.
  String begin() => _key ??=
      'app-${(now ?? DateTime.now).call().microsecondsSinceEpoch}-${_counter++}';

  /// The attempt is over, whatever its answer was, so the next one is a new attempt.
  void end() => _key = null;
}
