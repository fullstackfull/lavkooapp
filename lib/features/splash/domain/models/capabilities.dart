/// What this shop has switched on, as its server says it in the answer of the configuration.
///
/// A server that says nothing of a feature has not got it, or has it off: the app does without it either way. An app never holds such a
/// decision itself, so that the owner changes it without a new release.
class Capabilities {
  const Capabilities._(this._isOn);

  static const Capabilities none = Capabilities._(<String, bool>{});

  /// The shape of the block this app reads. A server raises it only where an older app would misread it, and such an app then does without.
  static const int understood = 1;

  /// The order is made on one page: the address, the way to pay and the order itself.
  static const String orderOnOnePage = 'order_on_one_page';

  /// An article of several sellers is one card, and its page lets the customer choose the seller.
  static const String productCards = 'product_cards';

  final Map<String, bool> _isOn;

  factory Capabilities.fromConfig(dynamic config) {
    final block = config is Map ? config['capabilities'] : null;
    // A server from before the block says the same in a list of its own.
    final said = block is Map
        ? (block['version'] is int && block['version'] <= understood
            ? block['customers']
            : null)
        : (config is Map ? config['features'] : null);
    if (said is! Map) return none;

    return Capabilities._(<String, bool>{
      for (final feature in said.entries)
        if (feature.value is bool) '${feature.key}': feature.value as bool,
    });
  }

  bool has(String feature) => _isOn[feature] ?? false;
}
