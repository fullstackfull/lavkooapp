import 'package:flutter_test/flutter_test.dart';
import 'package:syriapharmacy/features/checkout/checkout_attempt_key.dart';

/// The per-attempt idempotency key the app sends with a placement request (D1-11).
///
/// The platform's checkout answers slowly, so a timeout is routinely a placed order and the tap that follows it used to
/// create a second one. What makes that safe is that one attempt carries ONE key however many times it is sent, and that
/// the key is cleared only when the outcome is known -- never after a request that was not answered, because the order
/// may exist and a new key is what would create the second one.
void main() {
  test('one attempt is one key, however many times it is sent', () {
    final CheckoutAttemptKey attempt = CheckoutAttemptKey();

    final String first = attempt.begin();

    expect(attempt.begin(), first,
        reason:
            'a retry of one submit minted a second key, which is how one attempt becomes two orders');
    expect(attempt.begin(), first);
    expect(first, isNotEmpty);
  });

  test('a known outcome ends the attempt, so the next order is a new one', () {
    final CheckoutAttemptKey attempt = CheckoutAttemptKey();

    final String first = attempt.begin();
    attempt.end();

    expect(attempt.current, isNull,
        reason: 'the answered attempt was not cleared');

    final String second = attempt.begin();

    expect(second, isNot(first),
        reason:
            "the customer's next, deliberate order carried the key of the order they already have");
  });

  test('a request that was never answered keeps its key', () {
    final CheckoutAttemptKey attempt = CheckoutAttemptKey();

    final String key = attempt.begin();
    // Nothing calls end() on the unanswered path, deliberately: this is that path.

    expect(attempt.current, key);
    expect(attempt.begin(), key,
        reason:
            'an unanswered request whose order may exist was retried under a new key');
  });

  test('two attempts of the same instant are still two keys', () {
    final DateTime frozen = DateTime.utc(2026, 12, 1, 10, 30);
    final CheckoutAttemptKey attempt = CheckoutAttemptKey(now: () => frozen);

    final String first = attempt.begin();
    attempt.end();
    final String second = attempt.begin();

    expect(second, isNot(first),
        reason:
            'a clock that does not move made two attempts one key, so the second order could never be placed');
  });
}
