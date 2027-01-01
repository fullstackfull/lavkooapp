import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:syriapharmacy/features/checkout/domain/models/plan_to_pay_by.dart';
import 'package:syriapharmacy/features/splash/domain/models/config_model.dart';

/// The plans of the way that is chosen, and the one the customer takes. A plan belongs to one way and one sum: with another of either it is let
/// go and asked for anew. Where nobody says any, there is nothing to choose and the company's own page asks.
class PlansOfTheWay {
  PlansOfTheWay({required this.ask, required this.onAnswer});

  /// Gives the body of the shop's answer, or null where there was none.
  final Future<dynamic> Function(String way) ask;
  final VoidCallback onAnswer;

  static const Duration _longest = Duration(seconds: 12);

  String? _of;
  Future<void>? _asked;
  List<PlanToPayBy> plans = const <PlanToPayBy>[];
  PlanToPayBy? chosen;

  bool get isAsking => _asked != null;

  /// [seen] is the sum the customer has in front of them, as the shop sealed it.
  void lookAt(PaymentMethods? way, {required String? seen}) {
    final String? of =
        way != null && way.hasPlans ? '${way.keyName}|$seen' : null;
    if (of == _of) return;

    forget();
    _of = of;
    if (of != null) _asked = _ask(of, way!.keyName!);
  }

  void forget() {
    _of = null;
    _asked = null;
    chosen = null;
    plans = const <PlanToPayBy>[];
  }

  /// Whether the payment may start as far as a plan goes. Whoever is quicker than the company waits for its plans.
  Future<bool> areSettled() async {
    while (_asked != null) {
      await _asked;
    }
    return plans.isEmpty || chosen != null;
  }

  Future<void> _ask(String of, String way) async {
    dynamic told;
    try {
      told = await ask(way).timeout(_longest);
    } on TimeoutException {
      told = null;
    }
    if (of != _of) return;

    plans = PlanToPayBy.listOf(told);
    _asked = null;
    onAnswer();
  }
}
