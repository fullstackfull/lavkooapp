/// How a customer stands with the prices for businesses.
enum WholesaleStage {
  notAsked('none'),
  waiting('waiting'),
  refused('refused'),
  member('member');

  const WholesaleStage(this.code);

  /// What the shop calls it.
  final String code;
}

class WholesaleStanding {
  const WholesaleStanding(
      {required this.stage,
      this.businessName = '',
      this.businessNumber = '',
      this.answer = '',
      this.smallestOrder});

  factory WholesaleStanding.fromAnswer(Map<dynamic, dynamic> answer) =>
      WholesaleStanding(
        stage: WholesaleStage.values.firstWhere(
            (stage) => stage.code == answer['status'],
            orElse: () => WholesaleStage.notAsked),
        businessName: '${answer['business_name'] ?? ''}',
        businessNumber: '${answer['business_number'] ?? ''}',
        answer: '${answer['answer'] ?? ''}',
        smallestOrder: double.tryParse('${answer['smallest_order']}'),
      );

  final WholesaleStage stage;
  final String businessName;
  final String businessNumber;

  /// What the shop wrote to who was refused.
  final String answer;
  final double? smallestOrder;

  bool get mayAsk =>
      stage == WholesaleStage.notAsked || stage == WholesaleStage.refused;
}
