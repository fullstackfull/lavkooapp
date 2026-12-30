import 'dart:async';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:syriapharmacy/data/datasource/remote/dio/dio_client.dart';
import 'package:syriapharmacy/di_container.dart' as di;
import 'package:syriapharmacy/features/privacy/widgets/privacy_asks_once.dart';
import 'package:syriapharmacy/push_notification/storefront_topic_subscriber.dart';
import 'package:syriapharmacy/services/meta_tracking_service.dart';
import 'package:syriapharmacy/utill/app_constants.dart';

/// Whose the answers on this phone are, to being measured and to offers. They belong to the customer who gave them: the next one who signs
/// in on the phone is asked anew, and the same one is not.
///
/// Between a sign-in and the profile nobody knows yet who it is. Until then no older yes counts, and an older no does.
class WhoseAnswers {
  const WhoseAnswers(this._settings);

  final SharedPreferences _settings;

  DateTime? _time(String key) => DateTime.tryParse('${_settings.get(key)}');

  /// Since when nobody is signed in, or somebody of whom it is not known yet who.
  DateTime? get signedOutAt => _time(AppConstants.signedOutAt);

  /// Whether somebody has signed in of whom the phone does not know yet whether the answers are theirs.
  bool get isWaiting => _settings.get(AppConstants.answersWait) == true;

  /// Whether an answer given at [at] is of the customer the phone was last used by. What an earlier one said is kept and counts no more.
  bool counts(DateTime? at) {
    final DateTime? from = _time(AppConstants.answersCountFrom);

    return from == null || (at?.isAfter(from) ?? false);
  }

  /// Whether it was given after the last one signed out: by whoever is here now.
  bool isOfWhoIsHere(DateTime? at) => switch ((signedOutAt, at)) {
        (final DateTime left, final DateTime said) => said.isAfter(left),
        _ => false,
      };

  /// True where it has to be found out who signed in.
  Future<bool> signIn() async {
    if (_settings.get(AppConstants.answersOf) == null) {
      await _settings.remove(AppConstants.signedOutAt);
      return false;
    }
    await _settings.setBool(AppConstants.answersWait, true);

    return true;
  }

  Future<void> signOut() async {
    // Whoever it was left before the shop said it: their answers are not of the one before them.
    if (isWaiting) await _forget();
    await _settings.setString(
        AppConstants.signedOutAt, DateTime.now().toUtc().toIso8601String());
  }

  Future<void> _forget() async {
    await _settings.setString(AppConstants.answersCountFrom,
        (signedOutAt ?? DateTime.now()).toUtc().toIso8601String());
    await _settings.remove(AppConstants.answersOf);
    await _settings.remove(AppConstants.answersWait);
  }

  /// The shop said who is signed in.
  static Future<void> areOf(String customer) async {
    if (!di.sl.isRegistered<SharedPreferences>()) return;
    final SharedPreferences settings = di.sl<SharedPreferences>();
    final WhoseAnswers whose = WhoseAnswers(settings);
    final bool wasWaiting = whose.isWaiting;
    // The answer to a question of somebody who has left meanwhile.
    if (whose.signedOutAt != null && !wasWaiting) return;

    final Object? before = settings.get(AppConstants.answersOf);
    final bool isAnother = before != null && before != customer;
    if (isAnother) {
      await whose._forget();
      PrivacyAsksOnce.asked.clear();
    }
    if (before != customer) {
      await settings.setString(AppConstants.answersOf, customer);
    }
    if (!wasWaiting && !isAnother) return;

    await settings.remove(AppConstants.answersWait);
    await settings.remove(AppConstants.signedOutAt);
    di.sl<DioClient>().updateHeader(null, null);
    unawaited(MetaTrackingService().follow());
    unawaited(di.sl<StorefrontTopicSubscriber>().apply());
  }
}
