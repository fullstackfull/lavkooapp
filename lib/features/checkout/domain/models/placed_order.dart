/// What the customer has ordered in one go, as the page that thanks them for it tells it. It is kept when the order is sent, because the
/// basket is empty afterwards, and gets its numbers from the shop's answer. Whatever is not known is null.
class PlacedOrder {
  const PlacedOrder({
    this.numbers = const [],
    this.photos = const [],
    this.pieces,
    this.amount,
    this.payment,
    this.hasOpenedAccount = false,
  });

  /// One for each shop that sells a part of it.
  final List<int> numbers;
  final List<String> photos;
  final int? pieces;
  final double? amount;

  /// How it is paid, in the customer's words.
  final String? payment;

  /// Whether the guest who ordered has an account now.
  final bool hasOpenedAccount;

  bool get isSeveral => numbers.length > 1;

  PlacedOrder takenAs(List<int> numbers, {bool hasOpenedAccount = false}) =>
      PlacedOrder(
        numbers: numbers,
        photos: photos,
        pieces: pieces,
        amount: amount,
        payment: payment,
        hasOpenedAccount: hasOpenedAccount,
      );

  /// The numbers in [written], which the shop gives one after the other with commas between them.
  static List<int> numbersIn(String? written) => [
        for (final one in (written ?? '').split(','))
          if (int.tryParse(one.trim()) case final number?) number,
      ];
}
