/// What may be paid later under one price, as the shop answers it. Every figure is a text the shop wrote: nothing is worked out here.
class PayPlans {
  PayPlans.fromJson(Map<String, dynamic> json)
      : order = _texts(json['order']),
        waiting = _texts(json['waiting']),
        amount = '${json['amount']?['text'] ?? ''}',
        validUntil = DateTime.tryParse('${json['valid_until']}'),
        companies = {
          for (final one in json['providers'] as List? ?? const [])
            if (one is Map<String, dynamic>)
              if (PayLaterCompany.of(one) case final company?)
                company.key: company,
        };

  /// The companies in the order the shop wants them.
  final List<String> order;

  /// Those whose provider has to be asked: each is asked by itself, so that a slow one holds up nobody.
  final List<String> waiting;

  /// What the plans are of, as the shop worked it out.
  final String amount;
  final DateTime? validUntil;
  final Map<String, PayLaterCompany> companies;

  static List<String> _texts(dynamic from) =>
      [for (final one in from as List? ?? const []) '$one'];
}

/// A company with a plan for this price.
class PayLaterCompany {
  PayLaterCompany._(Map<String, dynamic> json, Map<String, dynamic> plan)
      : key = '${json['key']}',
        name = '${json['name']}',
        byDay = json['logo']?['light'] as String?,
        byNight = json['logo']?['dark'] as String?,
        terms = Uri.tryParse('${json['terms_url'] ?? ''}'),
        line = '${plan['line']}',
        number = '${plan['payments_words']}',
        first = PlanRow.fromJson(plan['first']),
        later = [
          for (final one in plan['later'] as List) PlanRow.fromJson(one)
        ],
        total = '${plan['total']['text']}',
        fees = '${plan['fees_words']}',
        feesLine = '${plan['fees_line']}',
        lasts = plan['lasts_words'] as String?;

  /// Null where there is no plan to show: a company that only has a part for websites has none in an app.
  static PayLaterCompany? of(Map<String, dynamic> json) {
    final plan = json['plan'];
    return plan is Map<String, dynamic> ? PayLaterCompany._(json, plan) : null;
  }

  final String key;
  final String name;

  /// The logo the company gives its merchants, for a light and for a dark ground. Without one its name stands.
  final String? byDay;
  final String? byNight;
  final Uri? terms;

  /// The plan in one sentence.
  final String line;
  final String number;
  final PlanRow first;
  final List<PlanRow> later;
  final String total;
  final String fees;
  final String feesLine;
  final String? lasts;

  Uri? get termsToRead => terms?.scheme == 'https' ? terms : null;
}

/// One payment: what, and when where the company names a day.
class PlanRow {
  PlanRow.fromJson(Map<String, dynamic> json)
      : amount = '${json['text']}',
        share = double.tryParse('${json['value']}') ?? 0,
        day = json['on_words'] as String?;

  final String amount;

  /// How long its bead is beside the others.
  final double share;
  final String? day;
}

/// What is asked about: one kind of a product and how many, or the basket. Two that are alike have one answer.
class PlansAsked {
  const PlansAsked.product(
      {required int this.product,
      this.variant,
      this.file,
      this.quantity = 1,
      this.currency,
      this.seen = ''})
      : coupon = null;

  const PlansAsked.basket({this.coupon, this.currency, required this.seen})
      : product = null,
        variant = null,
        file = null,
        quantity = 1;

  final int? product;
  final String? variant;
  final String? file;
  final int quantity;
  final String? coupon;
  final String? currency;

  /// What the customer sees beside it: the price, the lines of the basket, the market and the language. It is never sent, for the shop works
  /// the price out by itself; another one is another question.
  final String seen;

  bool get isOfTheBasket => product == null;

  Map<String, dynamic> get query => {
        if (product != null) 'quantity': '$quantity',
        if (variant case final variant? when variant.isNotEmpty)
          'variant': variant,
        if (file case final file?) 'variant_key': file,
        if (coupon case final coupon? when coupon.isNotEmpty)
          'coupon_code': coupon,
        if (currency case final currency?) 'current_currency_code': currency,
      };

  @override
  bool operator ==(Object other) =>
      other is PlansAsked &&
      other.product == product &&
      other.seen == seen &&
      '${other.query}' == '$query';

  @override
  int get hashCode => Object.hash(product, seen, '$query');
}
