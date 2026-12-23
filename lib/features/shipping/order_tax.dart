/// The tax that is in the total of a basket that crosses a border (H-189): whose it is, what it is called and at what rate.
///
/// The shop names the tax it really charges, and every sentence arrives in the customer's language. The app works nothing out and
/// translates nothing: a tax named here and not charged there would be worse than no name at all.
class OrderTax {
  /// The taxes by name and rate, such as `VAT 15%`, or null when nothing is charged.
  final String? rates;

  /// Whether that tax is inside the prices, added to them, or not there.
  final String standing;

  /// The country the goods are sold from, with the company that sells them.
  final String? soldFrom;

  /// What the shop says while nobody has confirmed the tax of this route.
  final String? notice;

  const OrderTax(
      {this.rates, required this.standing, this.soldFrom, this.notice});

  /// The tax in the server's answer, or null when there is nothing to say: a basket that crosses no border, a shop that has not switched
  /// this on, and a server too old to know it. It never throws, whatever the body is.
  static OrderTax? fromBody(Object? body) {
    final Object? tax = body is Map ? body['order_tax'] : null;
    final String? standing = tax is Map ? _text(tax['standing']) : null;

    if (tax is! Map || standing == null) {
      return null;
    }

    return OrderTax(
      rates: _text(tax['rates_in_words']),
      standing: standing,
      soldFrom: _text(tax['sold_from']),
      notice: _text(tax['notice']),
    );
  }

  static String? _text(Object? value) {
    final String text = value == null ? '' : '$value'.trim();

    return text.isEmpty ? null : text;
  }
}
