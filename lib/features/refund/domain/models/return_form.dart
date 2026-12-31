/// What a request to give something back may say, as the shop offers it for one bought thing. A shop that says none of it takes the whole line and a written reason.
class ReturnForm {
  const ReturnForm(
      {this.isByThePiece = false,
      this.piecesLeft,
      this.worth = const [],
      this.reasons = const [],
      this.exchange = const []});

  final bool isByThePiece;

  /// How many were not asked back yet, or null where the shop does not tell.
  final int? piecesLeft;

  /// What one, two and more of the pieces that are left give back.
  final List<double> worth;
  final List<({String code, String label})> reasons;
  final List<({String? variant, String label})> exchange;

  factory ReturnForm.fromJson(Map<String, dynamic> json) => ReturnForm(
        isByThePiece: json['by_the_piece'] == true,
        piecesLeft: (json['pieces_left'] as num?)?.toInt(),
        worth: [
          for (final sum in json['worth'] as List<dynamic>? ?? const [])
            (sum as num).toDouble()
        ],
        reasons: [
          for (final reason in json['reasons'] as List<dynamic>? ?? const [])
            (code: '${reason['code']}', label: '${reason['label']}')
        ],
        exchange: [
          for (final kind in json['exchange'] as List<dynamic>? ?? const [])
            (variant: kind['variant'] as String?, label: '${kind['label']}')
        ],
      );

  bool get mayBeSplit => isByThePiece && (piecesLeft ?? 0) > 1;
}

/// What the customer chose of a [ReturnForm].
class ReturnChoice {
  const ReturnChoice(
      {this.pieces, this.reason, this.isExchange = false, this.variant});

  final int? pieces;
  final String? reason;
  final bool isExchange;
  final String? variant;

  /// Only what was chosen, so that a shop that offers none of it is asked as it always was.
  Map<String, String> get fields => {
        if (pieces case final pieces?) 'quantity': '$pieces',
        if (reason case final reason?) 'reason_code': reason,
        if (isExchange) 'wanted': 'exchange',
        if (isExchange && variant != null) 'wanted_variant': variant!,
      };
}
