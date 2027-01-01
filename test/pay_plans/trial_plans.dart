import 'dart:async';

import 'package:dio/dio.dart';
import 'package:syriapharmacy/features/pay_plans/domain/models/pay_plans.dart';
import 'package:syriapharmacy/features/pay_plans/domain/repositories/pay_plans_repository.dart';

/// Invented companies with invented plans, in the shape `GET /api/v1/pay-plans/product/{id}` answers.
Map<String, dynamic> company(String key, String name, String line,
        {required List<String> payments,
        required String total,
        String currency = 'KWD',
        String language = 'en',
        String? fees,
        String kind = 'lender',
        String? promise,
        String terms = 'https://provider.example/terms'}) =>
    {
      'key': key,
      'name': name,
      'kind': kind,
      'logo': null,
      'plans': [
        planOf(line,
            payments: payments,
            total: total,
            currency: currency,
            language: language,
            fees: fees,
            promise: promise,
            terms: terms)
      ],
      'widget': null,
      'is_seen_when_paying': false,
      'terms_url': null,
    };

Map<String, dynamic> planOf(String line,
        {required List<String> payments,
        required String total,
        String currency = 'KWD',
        String language = 'en',
        String? fees,
        String? promise,
        bool isDated = true,
        String? every,
        String? until,
        String? lasts,
        String terms = 'https://provider.example/terms'}) =>
    {
      'promise': promise ?? '${payments.length}-$total-${payments.first}',
      'line': line,
      'payments': payments.length,
      'later_words': language == 'ar'
          ? '${payments.length - 1} دفعات'
          : '${payments.length - 1} payments',
      'later_are_alike': {...payments.skip(1)}.length == 1,
      'every': every == null ? null : {'words': every},
      'valid_until_words': until,
      'decides_words': null,
      'payments_words': language == 'ar'
          ? '${payments.length} دفعات'
          : '${payments.length} payments',
      'first': {
        'value': payments.first,
        'text': '${payments.first} $currency',
        'on_words': null
      },
      'later': [
        for (final (index, one) in payments.skip(1).indexed)
          {
            'value': one,
            'text': '$one $currency',
            'on_words': !isDated
                ? null
                : language == 'ar'
                    ? '1 ${['فبراير', 'مارس', 'أبريل'][index]} 2027'
                    : '1 ${['February', 'March', 'April'][index]} 2027'
          },
      ],
      'total': {'value': total, 'text': '$total $currency'},
      'fees_words': fees ??
          (language == 'ar'
              ? 'لم تذكر الشركة شيئًا عن الرسوم.'
              : 'The company says nothing about fees.'),
      'fees_line': fees ??
          (language == 'ar'
              ? 'لم تذكر الشركة شيئًا عن الرسوم.'
              : 'The company says nothing about fees.'),
      'lasts_words': lasts ?? (language == 'ar' ? '3 أشهر' : '3 months'),
      'terms_url': terms,
    };

Map<String, dynamic> four({String language = 'en'}) => language == 'ar'
    ? company('trial_four', 'تجربة أربعة',
        '4 دفعات، كل دفعة \u20686.000 KWD\u2069، كل شهر',
        payments: ['6.000', '6.000', '6.000', '6.000'],
        total: '24.000',
        language: 'ar',
        fees: 'بلا رسوم')
    : company('trial_four', 'Trial four',
        '4 payments of \u20686.000 KWD\u2069, every month',
        payments: ['6.000', '6.000', '6.000', '6.000'],
        total: '24.000',
        fees: 'No fees');

Map<String, dynamic> moon({String language = 'en'}) => language == 'ar'
    ? company('trial_moon', 'تجربة القمر',
        'تدفع اليوم \u20689.000 KWD\u2069، ثم 3 دفعات، كل دفعة \u20685.000 KWD\u2069، كل شهر',
        payments: ['9.000', '5.000', '5.000', '5.000'],
        total: '24.000',
        language: 'ar')
    : company('trial_moon', 'Trial moon',
        'You pay \u20689.000 KWD\u2069 today, then 3 payments of \u20685.000 KWD\u2069, every month',
        payments: ['9.000', '5.000', '5.000', '5.000'], total: '24.000');

/// Three lenders and a bank in pounds: one lender has two plans, one shows its plans only while one pays.
List<Map<String, dynamic>> inPounds(
    {String language = 'en', int pieces = 1, bool isTheLongOneGone = false}) {
  final isArabic = language == 'ar';
  String money(int of) => '${of * pieces}.00';
  String say(String english, String arabic) => isArabic ? arabic : english;
  String apart(int of) => '\u2068${money(of)} EGP\u2069';
  Map<String, dynamic> plan(int first, int later, int count, int fees) => planOf(
      first == later
          ? say(
              '${count + 1} payments of ${apart(later)}, every month, the first today',
              '${count + 1} دفعات، كل دفعة ${apart(later)}، كل شهر، الأولى اليوم')
          : say(
              'You pay ${apart(first)} today, then $count payments of ${apart(later)}, every month',
              'تدفع اليوم ${apart(first)}، ثم $count دفعات، كل دفعة ${apart(later)}، كل شهر'),
      payments: [money(first), for (var i = 0; i < count; i++) money(later)],
      total: money(first + later * count),
      currency: 'EGP',
      language: language,
      isDated: false,
      every: say('every month', 'كل شهر'),
      lasts: say('$count months', '$count أشهر'),
      until: say('4 January 2027', '4 يناير 2027'),
      fees: fees == 0
          ? say('No fees', 'بلا رسوم')
          : say('With fees of ${apart(fees)}',
              'المجموع يشمل رسومًا قدرها ${apart(fees)}'));
  Map<String, dynamic> one(
          String key, String name, List<Map<String, dynamic>> plans,
          {String kind = 'lender'}) =>
      {
        'key': key,
        'kind': kind,
        'name': name,
        'logo': null,
        'plans': plans,
        'widget': null,
        'is_seen_when_paying': plans.isEmpty,
        'terms_url': null,
      };
  return [
    one('pay_later:valu', say('valU', 'ڤاليو'),
        [plan(600, 600, 3, 0), if (!isTheLongOneGone) plan(480, 340, 6, 120)]),
    one('pay_later:forsa', say('Forsa', 'فرصة'), [plan(600, 208, 9, 72)]),
    one('pay_later:souhoola', say('Souhoola', 'سهولة'), const []),
    one(
        'bank_instalments',
        say('Instalments by a bank card', 'تقسيط ببطاقة البنك'),
        [plan(300, 245, 9, 105)],
        kind: 'bank'),
  ];
}

Map<String, dynamic> answerOf(List<Map<String, dynamic>> companies,
        {List<String> waiting = const [],
        String amount = '24.000 KWD',
        String? validUntil}) =>
    {
      'amount': {'text': amount},
      'valid_until': validUntil,
      'order': [for (final one in companies) one['key'], ...waiting],
      'waiting': waiting,
      'providers': companies,
    };

/// A shop that answers what it is told to, when it is told to.
class TrialPlans implements PayPlansRepositoryInterface {
  TrialPlans(this.answer);

  FutureOr<Map<String, dynamic>> Function(PlansAsked asked, String? company)
      answer;
  final asked = <(PlansAsked, String?)>[];
  final given = <CancelToken?>[];

  @override
  Future<PayPlans> plansFor(PlansAsked asked,
      {required String? guest, String? company, CancelToken? until}) async {
    this.asked.add((asked, company));
    given.add(until);
    return PayPlans.fromJson(await answer(asked, company));
  }
}
