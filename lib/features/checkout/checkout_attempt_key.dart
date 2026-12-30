import 'package:flutter/foundation.dart';

/// What one press of "place the order" asks for.
@immutable
class WhatIsOrdered {
  const WhatIsOrdered({required this.lines, required this.terms});

  /// The lines of the basket by their numbers, and of each what its sum is made of.
  final Map<int, Object?> lines;

  /// Where it goes, how it is paid, what is taken off and what was written beside it.
  final List<Object?> terms;

  bool hasLinesOf(WhatIsOrdered other) =>
      lines.keys.any(other.lines.containsKey);

  @override
  bool operator ==(Object other) =>
      other is WhatIsOrdered &&
      mapEquals(lines, other.lines) &&
      listEquals(terms, other.terms);

  @override
  int get hashCode =>
      Object.hash(Object.hashAllUnordered(lines.keys), Object.hashAll(terms));
}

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
///  - **Another order never goes out under the old key.** The shop answers a repeated key with the orders of the first try, whatever is in the
///    basket by then, and the customer would read "placed" about goods that were not ordered. [isAnotherOrder] tells the two apart. Whoever
///    orders something else first asks the shop whether the lines of the first try still lie in the basket: the shop takes them out of it in
///    the same write as it makes the order.
///
/// It is a class of its own rather than two fields on the controller so that the rule can be proved without building a checkout screen.
class CheckoutAttemptKey {
  CheckoutAttemptKey({this.now});

  /// The clock, for a test that needs two attempts to be told apart; the real clock when null.
  final DateTime Function()? now;

  String? _key;
  WhatIsOrdered? _tried;
  int _counter = 0;

  /// The key of the attempt in flight, or null while none is.
  @visibleForTesting
  String? get current => _key;

  /// What went out under the key of the attempt in flight, where that is known.
  WhatIsOrdered? get tried => _key == null ? null : _tried;

  /// Whether an attempt is in flight that asked for something else than [order].
  bool isAnotherOrder(WhatIsOrdered order) => tried != null && tried != order;

  /// The key of this attempt: a new one when no attempt is in flight, and the one in flight otherwise.
  String begin([WhatIsOrdered? order]) {
    _tried = order ?? _tried;

    return _key ??=
        'app-${(now ?? DateTime.now).call().microsecondsSinceEpoch}-${_counter++}';
  }

  /// The attempt is over, whatever its answer was, so the next one is a new attempt.
  void end() {
    _key = null;
    _tried = null;
  }
}
