import 'dart:async';
import 'dart:io';
import 'dart:math';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:syriapharmacy/features/identities/domain/creator_reference.dart';
import 'package:syriapharmacy/features/privacy/privacy_consent.dart';
import 'package:syriapharmacy/data/datasource/remote/exception/api_error_handler.dart';
import 'package:syriapharmacy/helper/how_fresh.dart';
import 'package:syriapharmacy/data/datasource/local/session_secrets.dart';
import 'package:syriapharmacy/data/datasource/remote/dio/api_cache_key.dart';
import 'package:syriapharmacy/data/datasource/remote/dio/logging_interceptor.dart';
import 'package:syriapharmacy/data/datasource/remote/dio/own_guest_interceptor.dart';
import 'package:syriapharmacy/features/storefront/storefront_cache_key.dart';
import 'package:syriapharmacy/features/storefront/storefront_config.dart';
import 'package:syriapharmacy/features/storefront/storefront_scope.dart';
import 'package:syriapharmacy/utill/app_constants.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:path/path.dart' as path;
import 'dart:convert';

class DioClient {
  final String baseUrl;
  final LoggingInterceptor loggingInterceptor;
  final SharedPreferences sharedPreferences;

  /// Has the shop make a guest of this installation. It is handed in, for the sign-in code keeps the answer and is built on this client.
  final Future<dynamic> Function()? becomeAGuest;

  Dio? dio;
  String? token;
  String? countryCode;

  DioClient(
    this.baseUrl,
    Dio? dioC, {
    required this.loggingInterceptor,
    required this.sharedPreferences,
    this.becomeAGuest,
  }) {
    token = _secrets.read(AppConstants.userLoginToken);
    countryCode = sharedPreferences.getString(AppConstants.countryCode) ??
        AppConstants.languages[0].countryCode;

    // A stable per-installation id. Without it a signed-out shopper's analytics identity fell
    // back to a network hash that rotates daily — the same person counted as a new visitor every
    // morning, and experiment bucketing wobbled with them. Minted once, kept for the install's
    // life, carries nothing about the person.
    _clientId = sharedPreferences.getString(AppConstants.analyticsClientId) ?? _mintClientId();
    dio = dioC ?? Dio();
    dio
      ?..options.baseUrl = baseUrl
      ..options.connectTimeout = const Duration(seconds: 60)
      ..options.receiveTimeout = const Duration(seconds: 60)
      ..httpClientAdapter
      ..options.headers = _headers();
    dio!.interceptors.addAll(
        <Interceptor>[OwnGuestInterceptor(client: this), loggingInterceptor]);
    _secrets.cameLate.addListener(() =>
        updateHeader(_secrets.read(AppConstants.userLoginToken), null));
    StorefrontScope.publish(_cacheStorefront);
  }

  void updateHeader(String? token, String? countryCode) {
    this.token = token ?? this.token;
    this.countryCode = countryCode ?? this.countryCode;
    final String? left = _cacheStorefront;
    if (left != null &&
        StorefrontConfig.enabled &&
        left != StorefrontConfig.resolve(sharedPreferences).code) {
      unawaited(PrivacyConsent(sharedPreferences).forgetTheRule());
    }
    dio!.options.headers = _headers();
    StorefrontScope.publish(_cacheStorefront);
  }

  /// Nobody is signed in any more. [updateHeader] keeps the token where it is given none, and every request went on in the name of
  /// whoever had left.
  void clearToken() {
    token = null;
    dio!.options.headers = _headers();
  }

  /// Every request's headers, built in one place.
  ///
  /// Built once rather than written twice because the second copy — the one [updateHeader] wrote
  /// after a login — was missing `Accept`, so the app's headers quietly changed the moment a
  /// customer signed in.
  ///
  /// `X-Platform` and `X-App-Version` are what the shop's Monitoring panels, the Analytics
  /// visitor context and the Developer Portal's deprecation checks all read to tell one release
  /// from another. Without them every request from the app is an anonymous client: the version
  /// table is empty, and "the crashes are all on 2.0.1" is a question nothing can answer.
  Map<String, String> _headers() => {
        'Content-Type': 'application/json; charset=UTF-8',
        'Authorization': 'Bearer $token',
        'Accept': 'application/json',
        'X-Platform': Platform.isIOS ? 'ios' : 'android',
        'X-App-Version': AppConstants.appVersion,
        'X-Client-Id': _clientId,
        AppConstants.langKey: _language,
        ...uploadHeaders,
      };

  /// What a request that does not go through Dio (a multipart upload of a photo, a review, a refund, a ticket or a chat message) has to
  /// carry as well: `X-Storefront` for the storefront the customer is on, and only while storefronts are on, and the secret of the guest
  /// this installation is, and only while it holds one, and what the customer
  /// answered to being measured, once they have. The rest of the headers are the upload's own.
  Map<String, String> get uploadHeaders => <String, String>{
        if (StorefrontConfig.enabled)
          AppConstants.storefrontHeader:
              StorefrontConfig.resolve(sharedPreferences).code,
        ...guestHeaders,
        ...PrivacyConsent(sharedPreferences).headers,
        ...CreatorReference(sharedPreferences).headers,
      };

  /// What proves that this installation is the guest it names. Nothing, for one whose guest came from a server or in a release that knew no
  /// secrets.
  Map<String, String> get guestHeaders {
    final String? secret = _secrets.read(AppConstants.guestSecret);

    return <String, String>{
      if (secret != null) AppConstants.guestProofHeader: secret,
    };
  }

  /// The guest this installation is, by the name its requests go under or, once the app has let go of that, by the cart it left behind: a
  /// shopper whose sign-in still waits for a code has only the second.
  String? get guestId =>
      sharedPreferences.getString(AppConstants.guestId) ??
      sharedPreferences.getString(AppConstants.guestCartId);

  bool get isSignedIn => _secrets.has(AppConstants.userLoginToken);

  SessionSecrets get _secrets => SessionSecrets.of(sharedPreferences);

  late final String _clientId;

  String _mintClientId() {
    final random = Random.secure();
    final id = List.generate(32, (_) => random.nextInt(16).toRadixString(16)).join();
    sharedPreferences.setString(AppConstants.analyticsClientId, id);
    return id;
  }

  /// The `lang` header carries the LANGUAGE code — the backend sets its locale from it, and
  /// everything localized keys on `ar`/`en`: DB catalog translations, translate() strings, and
  /// the theme's per-field `_ar` overrides. This used to send the country code (`sa`), which
  /// matched none of them. Read from prefs on every request so a language switch applies
  /// immediately rather than after a restart.
  String get _language =>
      sharedPreferences.getString(AppConstants.languageCode) ??
      AppConstants.languages[0].languageCode ??
      'en';

  // In-memory cache for ultra-fast response of duplicate requests in the same session
  static final Map<String, ({Response answer, DateTime since})> _memoryCache = {};

  // In-flight deduplication: if two callers ask for the same URL before the first
  // response arrives, the second one waits for the same Future instead of opening
  // a second HTTP connection.
  static final Map<String, Future<Response>> _inFlight = {};

  static bool _cacheDurationFetched = false;

  /// Fetch cache duration from backend once per app session.
  Future<void> _ensureCacheDuration() async {
    if (_cacheDurationFetched) return;
    _cacheDurationFetched = true;
    try {
      final response = await dio!.get('/api/v1/cash');
      if (response.statusCode == 200 && response.data != null) {
        final value = int.tryParse(response.data.toString());
        if (value != null && value > 0) {
          HowFresh.keepsFor = Duration(milliseconds: value);
          if (kDebugMode) print("[CACHE] Duration set to ${value}ms from server");
        }
      }
    } catch (_) {
      // Keep default on failure
    }
  }

  /// `/api/v1/theme/version` is not among them: it is asked to learn whether something changed.
  final List<String> _cacheableEndpoints = [
    '/api/v1/categories',
    '/api/v1/brands',
    '/api/v1/banners',
    '/api/v1/business-pages',
    '/api/v1/seller/list/all',
    '/api/v1/products/featured',
    '/api/v1/products/best-sellings',
    '/api/v1/products/latest',
    '/api/v1/deals/featured',
    '/api/v1/flash-deals',
    '/api/v1/dealsoftheday/deal-of-the-day',
    '/api/v1/products/clearance-sale',
    '/api/v1/products/home-categories',
    '/api/v1/products/discounted-product'
  ];

  bool _shouldCache(String uri) {
    for (var endpoint in _cacheableEndpoints) {
      if (uri.contains(endpoint)) return true;
    }
    return false;
  }

  /// The storefront a cached answer is filed under: the one the `X-Storefront` header names, and null while storefronts are off, when
  /// the cache key stays what it always was. It is read from that header, not from the stored choice: between a customer's choice and
  /// the next [updateHeader] requests still carry the previous storefront, and an answer must be filed under the storefront it was
  /// fetched for.
  String? get _cacheStorefront => StorefrontConfig.enabled
      ? dio!.options.headers[AppConstants.storefrontHeader]?.toString()
      : null;

  /// The copy on the phone and when it was taken, or null where there is none.
  ({Response answer, DateTime since})? _copyOf(String diskCacheKey, String uri) {
    final String? data = sharedPreferences.getString(diskCacheKey);
    final int? time = sharedPreferences.getInt('${diskCacheKey}_time');
    if (data == null || time == null) return null;

    return (
      answer: Response(
        requestOptions: RequestOptions(path: uri),
        data: jsonDecode(data),
        statusCode: 200,
      ),
      since: DateTime.fromMillisecondsSinceEpoch(time),
    );
  }

  Future<Response> get(
    String uri, {
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
    ProgressCallback? onReceiveProgress,
  }) async {
    final bool canCache = _shouldCache(uri);

    // Fetch dynamic cache duration once. It is awaited before the key is made, so that nothing that can change the storefront runs
    // between the key and the request: a storefront chosen while this waits would leave the key naming one storefront and the request
    // asking for another, and the answer would be filed under the wrong one.
    if (canCache) {
      await _ensureCacheDuration();
    }

    final String cacheKey = ApiCacheKey.build(
      uri: uri,
      queryParameters: queryParameters,
      languageCode: _language,
      storefrontCode: _cacheStorefront,
    );

    final String diskCacheKey = 'api_cache_$cacheKey';

    if (canCache) {
      // 1. Memory cache (instant)
      final kept = _memoryCache[cacheKey];
      if (kept != null && HowFresh.isFresh(kept.since)) {
        if (kDebugMode) print("[CACHE HIT - MEMORY] Returning cached response for: $cacheKey");
        return kept.answer;
      }

      // 2. Disk cache (SharedPreferences). What is too old stays where it is, for a phone that has no connection.
      final copy = _copyOf(diskCacheKey, uri);
      if (copy != null && HowFresh.isFresh(copy.since)) {
        if (kDebugMode) print("[CACHE HIT - DISK] Returning cached response for: $cacheKey");
        _memoryCache[cacheKey] = copy;
        return copy.answer;
      }

      // 3. In-flight deduplication: if someone else is already fetching this, wait for them
      if (_inFlight.containsKey(cacheKey)) {
        if (kDebugMode) print("[CACHE DEDUP] Waiting for in-flight request: $cacheKey");
        return _inFlight[cacheKey]!;
      }
    }

    Future<Response> doFetch() async {
      final Response response;
      try {
        response = await dio!.get(
          uri,
          queryParameters: queryParameters,
          options: options,
          cancelToken: cancelToken,
          onReceiveProgress: onReceiveProgress,
        );
      } on DioException catch (error) {
        // The shop could not be asked: the last copy is better than nothing, and whoever draws it can say of when it is.
        final copy = canCache &&
                error.type != DioExceptionType.cancel &&
                ApiErrorHandler.neverAnswered(error)
            ? _copyOf(diskCacheKey, uri)
            : null;
        if (copy == null) rethrow;
        HowFresh.showsTheCopyOf(copy.since);
        return copy.answer;
      }
      HowFresh.shownSince.value = null;

      if (canCache && response.statusCode == 200) {
        final DateTime now = HowFresh.now();
        _memoryCache[cacheKey] = (answer: response, since: now);
        sharedPreferences.setString('api_cache_$cacheKey', jsonEncode(response.data));
        sharedPreferences.setInt('api_cache_${cacheKey}_time', now.millisecondsSinceEpoch);
      }

      return response;
    }

    try {
      if (canCache) {
        final future = doFetch();
        _inFlight[cacheKey] = future;
        try {
          return await future;
        } finally {
          _inFlight.remove(cacheKey);
        }
      }
      return await doFetch();
    } on SocketException catch (e) {
      throw SocketException(e.toString());
    } on FormatException catch (_) {
      throw const FormatException("Unable to process the data");
    } catch (e) {
      rethrow;
    }
  }

  Future<Response> getDownload(
    String uri, {
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
    ProgressCallback? onReceiveProgress,
    String? filePath,
  }) async {
    final directory = await getApplicationDocumentsDirectory();
    final filePath = path.join(directory.path, 'order.pdf');
    try {
      var response = await dio!.download(uri, filePath);
      return response;
    } on SocketException catch (e) {
      throw SocketException(e.toString());
    } on FormatException catch (_) {
      throw const FormatException("Unable to process the data");
    } catch (e) {
      rethrow;
    }
  }

  Future<Response> post(
    String uri, {
    data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
    ProgressCallback? onSendProgress,
    ProgressCallback? onReceiveProgress,
  }) async {
    try {
      var response = await dio!.post(
        uri,
        data: data,
        queryParameters: queryParameters,
        options: options,
        cancelToken: cancelToken,
        onSendProgress: onSendProgress,
        onReceiveProgress: onReceiveProgress,
      );
      return response;
    } on FormatException catch (_) {
      throw const FormatException("Unable to process the data");
    } catch (e) {
      rethrow;
    }
  }

  Future<Response> put(
    String uri, {
    data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
    ProgressCallback? onSendProgress,
    ProgressCallback? onReceiveProgress,
  }) async {
    try {
      var response = await dio!.put(
        uri,
        data: data,
        queryParameters: queryParameters,
        options: options,
        cancelToken: cancelToken,
        onSendProgress: onSendProgress,
        onReceiveProgress: onReceiveProgress,
      );
      return response;
    } on FormatException catch (_) {
      throw const FormatException("Unable to process the data");
    } catch (e) {
      rethrow;
    }
  }

  Future<Response> delete(
    String uri, {
    data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
  }) async {
    try {
      var response = await dio!.delete(
        uri,
        data: data,
        queryParameters: queryParameters,
        options: options,
        cancelToken: cancelToken,
      );
      return response;
    } on FormatException catch (_) {
      throw const FormatException("Unable to process the data");
    } catch (e) {
      rethrow;
    }
  }

  static void clearMemoryCache() {
    _memoryCache.clear();
    if (kDebugMode) print("[CACHE] Memory cache cleared for refresh");
  }

  void clearDiskCache() {
    final keys = sharedPreferences.getKeys();
    for (String key in keys) {
      if (key.startsWith('api_cache_')) {
        sharedPreferences.remove(key);
      }
    }
    if (kDebugMode) print("[CACHE] Disk cache cleared for language switch");
  }

  /// Forgets every answer cached for [storefrontCode], in memory and on disk, in whatever language it was asked for. The answers of
  /// every other storefront, and of a build made before storefronts were on, are left where they are.
  void clearStorefrontCache(String storefrontCode) {
    _memoryCache.removeWhere((String key, _) =>
        StorefrontCacheKey.isScopedTo(key, storefrontCode: storefrontCode));

    for (final String key in sharedPreferences.getKeys().toList()) {
      if (!key.startsWith('api_cache_')) continue;

      final String answerKey = key.endsWith('_time')
          ? key.substring(0, key.length - '_time'.length)
          : key;
      if (StorefrontCacheKey.isScopedTo(answerKey,
          storefrontCode: storefrontCode)) {
        sharedPreferences.remove(key);
      }
    }
  }
}
