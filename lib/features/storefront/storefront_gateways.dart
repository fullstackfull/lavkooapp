/// Which payment gateways the storefront the customer is on may offer (J-09.4).
///
/// `/api/v1/config` answers two lists. `payment_methods` is the GLOBAL one and always has been: it applies only the routing rules that name
/// neither an amount band nor a country, because at the moment the config is read there is no order yet and hiding a gateway on a maybe
/// would hide one the customer is entitled to. `storefront_payment_methods` is the part the market settles -- a country rule, the market's
/// currency against the gateway's own list, and whether the merchant's account with that provider has been confirmed live in that market --
/// answered for the storefront the request named.
///
/// So the app offers the second list wherever the server sent one, and that is the whole rule. Two cases are deliberately not narrowing:
///
///  - **storefronts are off**: there is one storefront, the two lists are the same list, and the app behaves exactly as it always did;
///  - **the server sent no `storefront_payment_methods` key at all**, which is every backend older than it: narrowing on a key that is not
///    there would hide every gateway on a store that never answered the question, so the global list stands. An absent key and an empty one
///    are different answers and are kept apart.
///
/// An EMPTY list is an answer: this market has no gateway a payment could go through. The screens then offer none, which is the point of the
/// criterion -- a customer who is shown a gateway the market cannot take their money through picks it and is refused afterwards.
class StorefrontGateways<T> {
  const StorefrontGateways({
    required this.storefrontsEnabled,
    required this.global,
    required this.ofTheStorefront,
  });

  /// Whether this build has storefronts at all (`StorefrontConfig.enabled`).
  final bool storefrontsEnabled;

  /// What `payment_methods` carried: the global list, which is what the app has always offered.
  final List<T>? global;

  /// What `storefront_payment_methods` carried, or null when the server sent no such key.
  final List<T>? ofTheStorefront;

  /// Whether the market's own answer is the one being offered.
  bool get narrowed => storefrontsEnabled && ofTheStorefront != null;

  /// The gateways the screens may offer.
  List<T>? get offered => narrowed ? ofTheStorefront : global;

  /// Whether this market has no gateway at all, so a screen can say so instead of drawing an empty row.
  bool get offersNoGateway => (offered?.isEmpty ?? true);
}
