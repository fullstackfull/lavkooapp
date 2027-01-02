import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:syriapharmacy/features/pay_plans/domain/models/pay_plans.dart';
import 'package:syriapharmacy/features/pay_plans/domain/repositories/pay_plans_repository.dart';

/// Asks for the plans of what is on screen now. What was asked for something the customer has left is given up, and a company that does not
/// answer leaves the others standing.
class PlansAsking extends ChangeNotifier {
  PlansAsking({required this.repository, required this.guest});

  final PayPlansRepositoryInterface repository;
  final String? Function() guest;

  static const Duration patience = Duration(seconds: 8);

  /// How long a finger that goes through the kinds or the numbers is waited for.
  static const Duration rest = Duration(milliseconds: 250);
  static const Duration _keptFor = Duration(minutes: 1);

  final Map<PlansAsked, _Answer> _kept = {};
  PlansAsked? _asked;
  _Answer? _answer;
  Timer? _next;
  Timer? _renewal;
  bool _isGone = false;

  String get amount => _answer?.amount ?? '';

  /// The companies that answered, in the order of the shop.
  List<PayLaterCompany> get companies {
    final answer = _answer;
    return answer == null
        ? const []
        : [
            for (final key in answer.order)
              if (answer.companies[key] case final company?) company,
          ];
  }

  bool get isWaiting => _answer?.isOpen ?? false;

  /// Null where there is nothing to ask about.
  void ask(PlansAsked? asked) {
    if (asked == _asked) return;
    final isFirst = _asked == null;
    _asked = asked;
    _renew(asked, after: isFirst ? Duration.zero : rest);
  }

  void _renew(PlansAsked? asked, {Duration after = Duration.zero}) {
    _leave();
    if (asked == null) {
      _answer = null;
      return;
    }
    _kept.removeWhere((_, answer) => answer.isOlderThan(_keptFor));
    if (_kept[asked] case final known?) {
      _answer = known;
      _renewWhenItEnds(known);
      return;
    }
    final answer = _answer = _Answer();
    if (after == Duration.zero) {
      unawaited(_askFor(asked, answer));
    } else {
      _next = Timer(after, () => unawaited(_askFor(asked, answer)));
    }
  }

  /// A plan that was still being asked for is no longer wanted, and is not kept either.
  void _leave() {
    _next?.cancel();
    _renewal?.cancel();
    if (_answer case final answer? when answer.isOpen) {
      answer.until.cancel();
    }
  }

  Future<void> _askFor(PlansAsked asked, _Answer answer) async {
    final first = await _plansOf(asked, answer);
    if (_isLeft(answer)) return;
    if (first != null) answer.takeFirst(first);
    answer.isBegun = true;
    _tell(asked, answer);
    await Future.wait([
      for (final company in [...answer.waiting])
        _askOne(asked, answer, company: company),
    ]);
  }

  Future<void> _askOne(PlansAsked asked, _Answer answer,
      {required String company}) async {
    final one = await _plansOf(asked, answer, company: company);
    if (_isLeft(answer)) return;
    answer.takeOne(company, one);
    _tell(asked, answer);
  }

  bool _isLeft(_Answer answer) => _isGone || !identical(answer, _answer);

  /// Null where no answer came: the space closes and the page goes on.
  Future<PayPlans?> _plansOf(PlansAsked asked, _Answer answer,
      {String? company}) async {
    try {
      return await repository
          .plansFor(asked,
              guest: guest(), company: company, until: answer.until)
          .timeout(patience);
    } catch (_) {
      answer.isWhole = false;
      return null;
    }
  }

  void _tell(PlansAsked asked, _Answer answer) {
    if (!answer.isOpen && answer.isWhole) _kept[asked] = answer;
    _renewWhenItEnds(answer);
    notifyListeners();
  }

  /// A plan is shown no longer than its company stands by it.
  void _renewWhenItEnds(_Answer answer) {
    _renewal?.cancel();
    final left = answer.validUntil?.difference(DateTime.now());
    if (left == null || left <= Duration.zero) return;
    _renewal = Timer(left, () {
      _kept.remove(_asked);
      _renew(_asked);
      notifyListeners();
    });
  }

  @override
  void dispose() {
    _isGone = true;
    _leave();
    super.dispose();
  }
}

class _Answer {
  final CancelToken until = CancelToken();
  final DateTime _since = DateTime.now();
  final Set<String> waiting = {};
  final Map<String, PayLaterCompany> companies = {};
  List<String> order = const [];
  String amount = '';
  DateTime? validUntil;
  bool isBegun = false;

  /// False once anyone of them did not answer: that one is asked again the next time.
  bool isWhole = true;

  bool get isOpen => !isBegun || waiting.isNotEmpty;

  bool isOlderThan(Duration age) =>
      DateTime.now().difference(_since) > age ||
      (validUntil?.isBefore(DateTime.now()) ?? false);

  void takeFirst(PayPlans plans) {
    order = plans.order;
    amount = plans.amount;
    waiting.addAll(plans.waiting);
    _take(plans);
  }

  void takeOne(String company, PayPlans? plans) {
    waiting.remove(company);
    if (plans != null) _take(plans);
  }

  void _take(PayPlans plans) {
    companies.addAll(plans.companies);
    if (plans.validUntil case final end?
        when validUntil == null || end.isBefore(validUntil!)) {
      validUntil = end;
    }
  }
}
