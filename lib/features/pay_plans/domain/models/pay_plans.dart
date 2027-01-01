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

/// A company that lends, or the bank of a card, with its plans for this price.
class PayLaterCompany {
  PayLaterCompany._(Map<String, dynamic> json, this.plans)
      : key = '${json['key']}',
        name = '${json['name']}',
        isABank = json['kind'] == 'bank',
        byDay = json['logo']?['light'] as String?,
        byNight = json['logo']?['dark'] as String?,
        terms = _safe(json['terms_url']);

  /// Null where there is nothing to show: a company that only has a part for websites has none in an app.
  static PayLaterCompany? of(Map<String, dynamic> json) {
    final plans = [
      for (final one in json['plans'] as List? ?? const [])
        if (one is Map<String, dynamic>) PayLaterPlan.fromJson(one)
    ];
    return plans.isEmpty && json['is_seen_when_paying'] != true
        ? null
        : PayLaterCompany._(json, plans);
  }

  final String key;
  final String name;

  /// Instalments of a bank card stand apart from the companies that lend.
  final bool isABank;

  /// The logo the company gives its merchants, for a light and for a dark ground. Without one its name stands.
  final String? byDay;
  final String? byNight;
  final Uri? terms;

  /// Empty where the company shows its plans only while one pays.
  final List<PayLaterPlan> plans;

  /// The plan with this [promise]; where it is no longer there, the one of as many payments; else the first.
  PayLaterPlan? planLike(String? promise) =>
      plans.where((plan) => plan.promise == promise).firstOrNull ??
      plans
          .where((plan) =>
              promise != null && promise.startsWith('${plan.payments}-'))
          .firstOrNull ??
      plans.firstOrNull;
}

/// One plan: today, the later payments, and what it costs in all.
class PayLaterPlan {
  PayLaterPlan.fromJson(Map<String, dynamic> json)
      : promise = '${json['promise'] ?? ''}',
        line = '${json['line']}',
        payments = int.tryParse('${json['payments']}') ?? 0,
        number = '${json['payments_words']}',
        first = PlanRow.fromJson(json['first']),
        later = [
          for (final one in json['later'] as List) PlanRow.fromJson(one)
        ],
        laterNumber = json['later_words'] as String?,
        areLaterAlike = json['later_are_alike'] == true,
        rhythm = json['every']?['words'] as String?,
        total = '${json['total']['text']}',
        fees = '${json['fees_words']}',
        feesLine = '${json['fees_line']}',
        lasts = json['lasts_words'] as String?,
        until = json['valid_until_words'] as String?,
        decides = json['decides_words'] as String?,
        terms = _safe(json['terms_url']);

  /// The same for two plans that ask the same money, so that one that was looked at is known again and a changed one is seen.
  final String promise;

  /// The plan in one sentence.
  final String line;
  final int payments;
  final String number;
  final PlanRow first;
  final List<PlanRow> later;
  final String? laterNumber;
  final bool areLaterAlike;
  final String? rhythm;
  final String total;
  final String fees;
  final String feesLine;
  final String? lasts;
  final String? until;

  /// Said only where the company decides at another time than while one pays.
  final String? decides;
  final Uri? terms;
}

Uri? _safe(dynamic address) {
  final uri = Uri.tryParse('${address ?? ''}');
  return uri?.scheme == 'https' ? uri : null;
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
