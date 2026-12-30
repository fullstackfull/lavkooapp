import 'package:flutter/widgets.dart';

/// How long an answer about prices, offers, lists and the look of the shop is good for, and since when the shop could not be asked.
class HowFresh {
  HowFresh._();

  /// The server says it (`/api/v1/cash`); until it has, five minutes.
  static Duration _keepsFor = const Duration(minutes: 5);
  static Duration get keepsFor => _keepsFor;

  /// Never under half a minute: what is on screen would be asked for again as soon as it has come.
  static set keepsFor(Duration time) => _keepsFor =
      time < const Duration(seconds: 30) ? const Duration(seconds: 30) : time;

  static DateTime _nothingBefore = DateTime.fromMillisecondsSinceEpoch(0);

  /// The clock everything here goes by. Only a test puts another in its place.
  static DateTime Function() now = DateTime.now;

  /// Whether what came at [moment] is still good. A phone whose clock was set back asks again, once: a wish to have everything anew that
  /// lies ahead of the clock would find nothing fresh until the clock reached it.
  static bool isFresh(DateTime moment) {
    final DateTime at = now();
    if (at.isBefore(_nothingBefore)) _nothingBefore = at;
    final Duration age = at.difference(moment);
    return !moment.isBefore(_nothingBefore) &&
        !age.isNegative &&
        age < keepsFor;
  }

  /// From now on everything is asked for again, whatever its age. The copies stay, for a phone that has no connection.
  static void askAgain() => _nothingBefore = now();

  /// Tells whoever has something of the shop on screen that the app was away long enough for it to have changed.
  static final ValueNotifier<int> isBack = ValueNotifier<int>(0);

  static DateTime? _leftAt;

  /// Notes when the app leaves the front, and tells [isBack] when it comes back after longer than an answer is good for.
  static void follow(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      final DateTime? leftAt = _leftAt;
      _leftAt = null;
      if (leftAt == null || isFresh(leftAt)) return;
      askAgain();
      isBack.value++;
    } else if (state != AppLifecycleState.inactive) {
      _leftAt ??= now();
    }
  }

  /// The time of the oldest copy that is shown in place of an answer, and null as soon as the shop answers again.
  static final ValueNotifier<DateTime?> shownSince =
      ValueNotifier<DateTime?>(null);

  static void showsTheCopyOf(DateTime moment) {
    final DateTime? before = shownSince.value;
    if (before == null || moment.isBefore(before)) shownSince.value = moment;
  }
}
