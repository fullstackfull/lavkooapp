import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:syriapharmacy/push_notification/models/notification_body.dart';

/// The start of the app: what the first page is drawn from, and what goes on beside it.
abstract final class AppStart {
  /// A phone that does not say what it was touched for is not waited for.
  static const Duration patience = Duration(seconds: 3);

  /// Waits for the slowest of what the first page needs, not for one after the other. The answer is the push that started the app.
  static Future<NotificationBody?> untilTheFirstPage({
    required Future<void> Function() files,
    required Future<void> Function() services,
    required Future<NotificationBody?> Function() push,
    required Future<void> Function() link,
  }) async {
    final Future<NotificationBody?> pushed =
        _answerOf(push).timeout(patience, onTimeout: () => null);
    await Future.wait(<Future<void>>[
      files(),
      services(),
      pushed,
      _tried(() => link().timeout(patience)),
    ]);

    return pushed;
  }

  /// Everything else. None of it holds up the page or another one, and one that fails is only that one.
  static void besideTheFirstPage(List<FutureOr<void> Function()> services) {
    for (final FutureOr<void> Function() service in services) {
      unawaited(_tried(service));
    }
  }

  static Future<NotificationBody?> _answerOf(
          Future<NotificationBody?> Function() push) async =>
      await push();

  static Future<void> _tried(FutureOr<void> Function() service) async {
    try {
      await service();
    } catch (fault) {
      debugPrint('[start] one of the services did not start: $fault');
    }
  }
}
