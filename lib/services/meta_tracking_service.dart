import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:facebook_app_events/facebook_app_events.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:syriapharmacy/features/privacy/privacy_consent.dart';
import 'package:syriapharmacy/services/tracking_permission_helper.dart';
import 'package:syriapharmacy/features/splash/domain/models/config_model.dart';
import 'package:syriapharmacy/utill/app_constants.dart';

import '../data/datasource/remote/dio/dio_client.dart';

/// خدمة تتبع الأحداث لـ Meta (Facebook) App Events
class MetaTrackingService {
  static final MetaTrackingService _instance = MetaTrackingService._internal();
  factory MetaTrackingService() => _instance;
  MetaTrackingService._internal();

  final FacebookAppEvents _facebookAppEvents = FacebookAppEvents();

  DioClient? _dioClient;
  ConfigModel? _configModel;
  PrivacyConsent? _consent;
  bool _hasOpened = false;

  /// The switches of this phone's platform, as the shop answers them.
  MetaAppTrackingPlatform? get _platform =>
      defaultTargetPlatform == TargetPlatform.iOS
          ? _configModel?.metaAppTracking?.ios
          : _configModel?.metaAppTracking?.android;

  /// Whether anything may be sent to Meta: the shop has it on for this platform, and the customer said yes, or lives where it goes on until a
  /// no. What is not said is a no.
  bool get isTrackingEnabled =>
      _platform?.enabled == true && (_consent?.mayMeasure ?? false);

  /// هل الحدث مفعّل؟
  bool _isEventEnabled(String eventName) {
    if (!isTrackingEnabled) return false;
    final MetaAppTrackingEvents? events = _platform?.events;

    return switch (eventName) {
          'app_open' => events?.appOpen,
          'complete_registration' => events?.completeRegistration,
          'search' => events?.search,
          'view_content' => events?.viewContent,
          'add_to_cart' => events?.addToCart,
          'initiate_checkout' => events?.initiateCheckout,
          'purchase' => events?.purchase,
          _ => false,
        } ??
        false;
  }

  /// Nothing is sent yet: neither what the shop has on nor what the customer answered is known at the start.
  void initialize({
    required DioClient dioClient,
    required SharedPreferences settings,
  }) {
    _dioClient = dioClient;
    _consent = PrivacyConsent(settings);
  }

  /// تحديث الإعدادات من الـ Backend
  Future<void> updateConfig(ConfigModel? config) {
    _configModel = config;
    // The resolved Meta identifiers are not logged: the client token is a credential, and the rest only ever accompanied it.
    debugPrint('MetaTrackingService config updated, on: $isTrackingEnabled');

    return follow();
  }

  /// Sets the SDK as the shop and the customer have it now. What it does by itself, and the identifier for advertising, are on only after a
  /// yes and off again after a no; the window of the iPhone comes after that yes and not in its place.
  Future<void> follow() async {
    final bool hasAgreed =
        isTrackingEnabled && (_consent?.answer ?? false);
    try {
      await _facebookAppEvents.setAutoLogAppEventsEnabled(hasAgreed);
      if (hasAgreed) {
        await TrackingPermissionHelper.requestTrackingPermission();
      } else {
        await _facebookAppEvents.setAdvertiserTracking(
            enabled: false, collectId: false);
      }
      if (!_hasOpened && _isEventEnabled('app_open')) {
        _hasOpened = true;
        await _facebookAppEvents.logEvent(name: 'fb_mobile_activate_app');
      }
    } catch (e) {
      debugPrint('Meta settings error: $e');
    }
  }

  /// إرسال حدث إلى الـ Backend API
  Future<void> _sendToBackend({
    required String eventName,
    Map<String, dynamic>? parameters,
  }) async {
    if (_dioClient == null) return;

    try {
      // ✅ استخدم post() بدل postData()
      await _dioClient!.post(
        AppConstants.analyticsEventsUri,
        data: {
          'event_name': eventName,
          'platform': Platform.operatingSystem,
          'timestamp': DateTime.now().toIso8601String(),
          'parameters': parameters ?? {},
        },
      );
    } catch (e) {
      debugPrint('⚠️ Backend analytics error: $e');
    }
  }

  // ═══════════════════════════════════════════════════════════════
  // دالة عامة لتسجيل أي حدث (للملفات الأخرى مثل ReOrderController)
  // ═══════════════════════════════════════════════════════════════

  /// تسجيل أي حدث مخصص (Generic Event)
  Future<void> logEvent({
    required String eventName,
    Map<String, dynamic>? parameters,
  }) async {
    if (!isTrackingEnabled) return;

    try {
      await _facebookAppEvents.logEvent(
        name: eventName,
        parameters: parameters,
      );
      await _facebookAppEvents.flush();

      await _sendToBackend(
        eventName: eventName,
        parameters: parameters,
      );

      debugPrint('📊 Meta Event: $eventName');
    } catch (e) {
      debugPrint('⚠️ Meta logEvent error: $e');
    }
  }

  // ═══════════════════════════════════════════════════════════════
  // الأحداث القياسية
  // ═══════════════════════════════════════════════════════════════

  /// تسجيل دخول المستخدم
  Future<void> logLogin({required String loginMethod}) async {
    if (!isTrackingEnabled) return;

    try {
      await _facebookAppEvents.logEvent(
        name: 'fb_mobile_login',
        parameters: {
          'fb_login_method': loginMethod,
        },
      );
      await _facebookAppEvents.flush();

      await _sendToBackend(
        eventName: 'login',
        parameters: {'login_method': loginMethod},
      );

      debugPrint('📊 Meta Event: Login ($loginMethod)');
    } catch (e) {
      debugPrint('⚠️ Meta login error: $e');
    }
  }

  /// إكمال التسجيل
  Future<void> logCompleteRegistration({required String registrationMethod}) async {
    if (!_isEventEnabled('complete_registration')) return;

    try {
      await _facebookAppEvents.logEvent(
        name: 'fb_mobile_complete_registration',
        parameters: {
          'fb_registration_method': registrationMethod,
        },
      );
      await _facebookAppEvents.flush();

      await _sendToBackend(
        eventName: 'complete_registration',
        parameters: {'registration_method': registrationMethod},
      );

      debugPrint('📊 Meta Event: Complete Registration ($registrationMethod)');
    } catch (e) {
      debugPrint('⚠️ Meta registration error: $e');
    }
  }

  /// البحث
  Future<void> logSearch({required String searchString}) async {
    if (!_isEventEnabled('search')) return;

    try {
      await _facebookAppEvents.logEvent(
        name: 'fb_mobile_search',
        parameters: {
          'fb_search_string': searchString,
        },
      );
      await _facebookAppEvents.flush();

      await _sendToBackend(
        eventName: 'search',
        parameters: {'search_string': searchString},
      );

      debugPrint('📊 Meta Event: Search ($searchString)');
    } catch (e) {
      debugPrint('⚠️ Meta search error: $e');
    }
  }

  /// عرض محتوى (منتج)
  Future<void> logViewContent({
    required String contentId,
    required String contentType,
    required String contentName,
    required double price,
    required String currency,
  }) async {
    if (!_isEventEnabled('view_content')) return;

    try {
      await _facebookAppEvents.logEvent(
        name: 'fb_mobile_content_view',
        parameters: {
          'fb_content_id': contentId,
          'fb_content_type': contentType,
          'fb_content_name': contentName,
          'fb_currency': currency,
          'value': price,
        },
      );
      await _facebookAppEvents.flush();

      await _sendToBackend(
        eventName: 'view_content',
        parameters: {
          'content_id': contentId,
          'content_type': contentType,
          'content_name': contentName,
          'price': price,
          'currency': currency,
        },
      );

      debugPrint('📊 Meta Event: View Content ($contentName)');
    } catch (e) {
      debugPrint('⚠️ Meta view content error: $e');
    }
  }

  /// إضافة إلى السلة
  Future<void> logAddToCart({
    required String productId,
    required String productName,
    required double price,
    required String currency,
    int quantity = 1,
  }) async {
    if (!_isEventEnabled('add_to_cart')) return;

    try {
      // استخدام الطريقة المطلوبة من الـ Backend
      await _facebookAppEvents.logAddToCart(
        id: productId,
        type: 'product',
        currency: currency,
        price: price,
      );

      // Force flush لإرسال البيانات فوراً
      await _facebookAppEvents.flush();

      await _sendToBackend(
        eventName: 'add_to_cart',
        parameters: {
          'product_id': productId,
          'product_name': productName,
          'price': price,
          'currency': currency,
          'quantity': quantity,
        },
      );

      debugPrint('📊 Meta Event: Add to Cart ($productName)');
    } catch (e) {
      debugPrint('⚠️ Meta add to cart error: $e');
    }
  }

  /// بدء الدفع (Checkout)
  Future<void> logInitiateCheckout({
    required double value,
    required String currency,
    required int numItems,
  }) async {
    if (!_isEventEnabled('initiate_checkout')) return;

    try {
      await _facebookAppEvents.logEvent(
        name: 'fb_mobile_initiated_checkout',
        parameters: {
          'fb_num_items': numItems,
          'fb_currency': currency,
          'value': value,
        },
      );
      await _facebookAppEvents.flush();

      await _sendToBackend(
        eventName: 'initiate_checkout',
        parameters: {
          'value': value,
          'currency': currency,
          'num_items': numItems,
        },
      );

      debugPrint('📊 Meta Event: Initiate Checkout ($value $currency)');
    } catch (e) {
      debugPrint('⚠️ Meta initiate checkout error: $e');
    }
  }

  /// شراء
  Future<void> logPurchase({
    required String orderId,
    required double amount,
    required String currency,
    required List<Map<String, dynamic>> items,
  }) async {
    if (!_isEventEnabled('purchase')) return;

    try {
      await _facebookAppEvents.logPurchase(
        amount: amount,
        currency: currency,
        parameters: {
          'order_id': orderId,
          'num_items': items.length,
        },
      );
      await _facebookAppEvents.flush();

      await _sendToBackend(
        eventName: 'purchase',
        parameters: {
          'order_id': orderId,
          'amount': amount,
          'currency': currency,
          'items': items,
        },
      );

      if (kDebugMode) debugPrint('📊 Meta Event: Purchase recorded');
    } catch (e) {
      debugPrint('⚠️ Meta purchase error: $e');
    }
  }
}