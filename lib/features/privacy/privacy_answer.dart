import 'dart:async';

import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:syriapharmacy/data/datasource/remote/dio/dio_client.dart';
import 'package:syriapharmacy/di_container.dart' as di;
import 'package:syriapharmacy/features/marketing_consent/marketing_consent.dart';
import 'package:syriapharmacy/features/marketing_consent/marketing_consent_answer.dart';
import 'package:syriapharmacy/features/marketing_consent/marketing_consent_store.dart';
import 'package:syriapharmacy/features/privacy/privacy_consent.dart';
import 'package:syriapharmacy/features/splash/controllers/splash_controller.dart';
import 'package:syriapharmacy/features/storefront/controllers/storefront_controller.dart';
import 'package:syriapharmacy/main.dart';
import 'package:syriapharmacy/push_notification/storefront_topic_subscriber.dart';
import 'package:syriapharmacy/services/meta_tracking_service.dart';

/// Where an answer of the customer is taken, and everything that hangs on it is told.
class PrivacyAnswer {
  const PrivacyAnswer._();

  /// Whether the customer lets the app measure and advertise.
  static Future<void> measuring({required bool yes}) async {
    await PrivacyConsent(di.sl<SharedPreferences>()).say(yes: yes);
    di.sl<DioClient>().updateHeader(null, null);
    unawaited(MetaTrackingService().follow());

    // What the server lets the app send depends on the answer.
    unawaited(Provider.of<SplashController>(Get.context!, listen: false)
        .initConfig(Get.context!, null, null));
  }

  /// Whether the customer wants to hear of offers and news by a notification of the app.
  static Future<void> offersByPush({required bool yes}) =>
      MarketingConsentAnswer.recordAll(
        store: MarketingConsentStore(di.sl<SharedPreferences>()),
        topics: di.sl<StorefrontTopicSubscriber>(),
        market: Provider.of<StorefrontController>(Get.context!, listen: false)
            .current
            .code,
        byChannel: <String, bool>{MarketingConsent.channelPush: yes},
      );
}
