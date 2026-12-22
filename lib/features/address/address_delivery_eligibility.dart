/// Whether the storefront the customer is on may be sent a parcel at one saved address (J-14).
///
/// The server answers it per address on `GET /api/v1/customer/address/list` as `storefront_can_deliver`, by the same rule the checkout
/// refuses the order with (`CheckoutAddressGuard`, `CrossBorderPolicy`), so the address book and the order cannot disagree about where a
/// customer may be sent a parcel. The key is added only while the cross-border engine is ON: with it off the question does not arise, every
/// saved address is deliverable, and the answer is byte for byte the one an unmigrated store has always given.
///
/// **An unanswered question is not a refusal.** A shop too old to send the key, and a shop with the engine off, both leave it absent, and an
/// absent answer permits exactly as it always did -- refusing on a key that is not there would make every saved address undeliverable on
/// stores that never answered the question.
///
/// It is also a different question from an address being INCOMPLETE. An incomplete Saudi address can be fixed by filling the form in; an
/// address in a country this storefront is not open to cannot be fixed at all, and the customer has to use a different address. The two must
/// not be shown as one problem, which is why this says nothing about the structured fields.
class AddressDeliveryEligibility {
  const AddressDeliveryEligibility({required this.storefrontCanDeliver});

  /// What the server answered, or null when it answered nothing.
  final bool? storefrontCanDeliver;

  /// Whether the server answered the question at all.
  bool get isAnswered => storefrontCanDeliver != null;

  /// Whether this storefront cannot be sent a parcel at this address. False while the question is unanswered.
  bool get refuses => storefrontCanDeliver == false;

  /// Whether an action that would order to this address may go ahead. [otherwiseEnabled] is what the caller decided on its own: this can
  /// take permission away and can never give it, the same contract {@link CheckoutSaleGate.permits} has.
  bool permits({required bool otherwiseEnabled}) =>
      otherwiseEnabled && !refuses;

  /// The language key for what to tell the customer, or null when there is nothing to tell them.
  ///
  /// It is the key the SERVER refuses the order with, so the sentence a customer reads before they try and the one they read if they try
  /// anyway are the same sentence. A key the app does not know falls back to the server's own text at the moment of the refusal.
  static const String refusalKey = 'shipping_destination_unknown';

  String? get refusalMessageKey => refuses ? refusalKey : null;
}
