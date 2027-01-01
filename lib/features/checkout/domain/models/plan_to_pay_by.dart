/// A plan of a company that lends, for the basket in front of the customer. Every sentence is the shop's: nothing is worked out here.
class PlanToPayBy {
  PlanToPayBy._(Map<dynamic, dynamic> told)
      : chosenBy = '${told['chosen_by']}',
        line = '${told['line']}',
        total = '${told['total']?['text'] ?? ''}',
        feesLine = '${told['fees_line'] ?? ''}',
        decides = told['decides_words']?.toString(),
        until = told['valid_until_words']?.toString(),
        terms = _safe(told['terms_url']);

  /// What the start of the payment is told. It is good for this basket alone.
  final String chosenBy;

  /// The plan in one sentence.
  final String line;
  final String total;
  final String feesLine;

  /// Said only where the company decides at another time than while one pays.
  final String? decides;
  final String? until;
  final Uri? terms;

  static List<PlanToPayBy> listOf(dynamic told) => <PlanToPayBy>[
        for (final dynamic one
            in told is Map ? told['plans'] as List? ?? const [] : const [])
          if (one is Map && '${one['chosen_by'] ?? ''}'.isNotEmpty)
            PlanToPayBy._(one),
      ];

  static Uri? _safe(dynamic address) {
    final Uri? uri = Uri.tryParse('${address ?? ''}');
    return uri?.scheme == 'https' ? uri : null;
  }
}
