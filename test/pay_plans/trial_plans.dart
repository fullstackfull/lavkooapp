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
        String terms = 'https://provider.example/terms'}) =>
    {
      'key': key,
      'name': name,
      'logo': null,
      'plan': {
        'line': line,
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
              'on_words': language == 'ar'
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
        'lasts_words': language == 'ar' ? '3 أشهر' : '3 months',
      },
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
