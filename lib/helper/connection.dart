import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:syriapharmacy/helper/how_fresh.dart';
import 'package:syriapharmacy/helper/shops_answer.dart';

/// Whether the phone has a way out, and when it found one again. One listener for the whole app.
abstract final class Connection {
  static StreamSubscription<List<ConnectivityResult>>? _heard;
  static bool? _has;

  /// Tells whoever stands without an answer that there is a connection again.
  static final ValueNotifier<int> isBack = ValueNotifier<int>(0);

  /// Only "none" is no connection. A phone behind a VPN may name nothing else, and a way it calls "other" leads out as well.
  static bool among(List<ConnectivityResult> ways) =>
      ways.any((way) => way != ConnectivityResult.none);

  /// [onChange] is told of every change but the first word, which is how it stands at the start.
  static void follow({
    required void Function(bool isConnected) onChange,
    Stream<List<ConnectivityResult>>? changes,
  }) {
    _heard ??= (changes ?? Connectivity().onConnectivityChanged).listen((ways) {
      final bool? had = _has;
      final bool has = _has = among(ways);
      if (had == has) return;
      if (has && had == false) _tellWhoWaits();
      if (had != null) onChange(has);
    });
  }

  /// What was answered stands. Only where an answer is missing, or an old copy stands in for it, is anything asked for again.
  static void _tellWhoWaits() {
    if (ShopsAnswer.trouble.value == null &&
        HowFresh.shownSince.value == null) {
      return;
    }
    HowFresh.askAgain();
    isBack.value++;
  }

  @visibleForTesting
  static Future<void> stop() async {
    await _heard?.cancel();
    _heard = null;
    _has = null;
  }
}
