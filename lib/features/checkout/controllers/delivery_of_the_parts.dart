import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:syriapharmacy/features/checkout/domain/models/way_of_delivery.dart';

/// How each part of the basket is brought, where the shop lets the customer say so. It is asked while the page stands open already, so a slow
/// carrier holds nobody up: whoever orders before the answer, or never chooses, leaves it to the shop.
class DeliveryOfTheParts {
  DeliveryOfTheParts(
      {required this.ask, required this.tell, required this.onAnswer});

  /// Gives the body of the shop's answer, or null where there was none.
  final Future<dynamic> Function(String address) ask;

  /// Gives whether the shop took the choice. A way of 0 leaves it to the shop.
  final Future<bool> Function(String address,
      {required String part, required int way, String? time}) tell;
  final VoidCallback onAnswer;

  (String?, String)? _of;
  List<PartToBring> parts = const <PartToBring>[];

  /// Said after a way that the shop took back.
  bool isNotOfferedAnyMore = false;

  final Map<String, (int, String?)> _chosen = <String, (int, String?)>{};

  int wayOf(PartToBring part) =>
      _chosen[part.cartGroupId]?.$1 ?? part.chosenWay ?? 0;

  String? timeOf(PartToBring part) => _chosen.containsKey(part.cartGroupId)
      ? _chosen[part.cartGroupId]!.$2
      : part.chosenTime;

  /// [basket] is what the customer orders, as a mark: with another address or another basket the question is a new one.
  void lookAt(String? address, {required String basket}) {
    final (String?, String) of = (address, basket);
    if (of == _of) return;
    _of = of;
    isNotOfferedAnyMore = false;
    _chosen.clear();
    parts = const <PartToBring>[];
    if ((address ?? '').isNotEmpty) unawaited(_ask(of));
  }

  Future<void> choose(PartToBring part,
      {required int way, String? time}) async {
    final (String?, String)? of = _of;
    if (of == null) return;
    final (int, String?) choice = (way, way == 0 ? null : time);
    _chosen[part.cartGroupId] = choice;
    isNotOfferedAnyMore = false;
    onAnswer();

    final bool isTaken = await tell(of.$1!,
        part: part.cartGroupId, way: choice.$1, time: choice.$2);
    if (isTaken || of != _of || _chosen[part.cartGroupId] != choice) return;

    _chosen.clear();
    isNotOfferedAnyMore = true;
    onAnswer();
    await _ask(of);
  }

  Future<void> _ask((String?, String) of) async {
    final dynamic told = await ask(of.$1!);
    if (of != _of) return;
    parts = PartToBring.listOf(told);
    onAnswer();
  }
}
