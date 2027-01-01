/// The company a customer looked at last among those that are paid later, and its plan. The checkout may light it first: it is no consent,
/// chooses no way to pay and is forgotten with the app.
abstract final class PayLaterPreference {
  /// A gateway, or the way the shop names, such as `pay_later:valu`.
  static String? gateway;

  /// The promise of the plan, by which the basket sees that it is another now.
  static String? plan;
}
