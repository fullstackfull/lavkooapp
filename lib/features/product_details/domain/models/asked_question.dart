/// A question about a product with the answer of the shop. Who asked is not told.
class AskedQuestion {
  const AskedQuestion(
      {required this.question,
      required this.answer,
      this.answeredBy = '',
      this.answeredAt});

  factory AskedQuestion.fromJson(Map<String, dynamic> json) => AskedQuestion(
        question: '${json['question'] ?? ''}',
        answer: '${json['answer'] ?? ''}',
        answeredBy: '${json['answered_by'] ?? ''}',
        answeredAt: DateTime.tryParse('${json['answered_at'] ?? ''}'),
      );

  final String question;
  final String answer;
  final String answeredBy;
  final DateTime? answeredAt;
}

/// A page of them, how many there are in all, and what the shop wants to be known of its answers.
class AskedQuestions {
  const AskedQuestions(
      {this.asked = const [], this.total = 0, this.beware = ''});

  factory AskedQuestions.fromJson(Map<String, dynamic> json) => AskedQuestions(
        asked: [
          for (final one in json['questions'] as List? ?? const [])
            if (one is Map<String, dynamic>) AskedQuestion.fromJson(one)
        ],
        total: int.tryParse('${json['total_size']}') ?? 0,
        beware: '${json['beware'] ?? ''}',
      );

  final List<AskedQuestion> asked;
  final int total;
  final String beware;
}
