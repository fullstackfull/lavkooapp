import 'package:dio/dio.dart';
import 'package:syriapharmacy/utill/app_constants.dart';

/// The addresses that are only read: asked twice, they do nothing twice. An address that is not named here is not among them, whatever its
/// method, for the shop places orders and takes payments by GET too.
abstract final class ReadsOfTheShop {
  static const Duration _toBeReached = Duration(seconds: 12);
  static const Duration _toAnswer = Duration(seconds: 20);

  /// By how the address begins.
  static const List<String> _below = <String>[
    '/api/v1/categories',
    '/api/v1/brands',
    '/api/v1/banners',
    '/api/v1/business-pages',
    '/api/v1/seller',
    '/api/v1/products',
    '/api/v1/deals',
    '/api/v1/flash-deals',
    '/api/v1/dealsoftheday',
    '/api/v1/attributes',
    '/api/v1/theme',
    '/api/v1/storefronts',
    '/api/v1/profiles',
    '/api/v1/address',
    '/api/v1/customer/address/list',
    '/api/v1/customer/order/list',
    '/api/v1/customer/order/details',
    '/api/v1/customer/order/fulfillments',
    '/api/v1/customer/wallet/list',
  ];

  /// By the whole of it, for something else begins with it.
  static const Set<String> _exactly = <String>{
    AppConstants.configUri,
    AppConstants.getCartDataUri,
    AppConstants.customerUri,
    AppConstants.getWishListUri,
    AppConstants.notificationUri,
  };

  /// Asked once: the phone keeps the last answer and goes by it, so the start is not held up by a second try.
  static const Set<String> _once = <String>{'/api/v1/storefronts'};

  static bool include(String uri) {
    final String path = Uri.tryParse(uri)?.path ?? '';

    return _exactly.any((String one) => Uri.parse(one).path == path) ||
        _below.any((String one) => path == one || path.startsWith('$one/'));
  }

  static Options waitingLess(Options? options) =>
      (options ?? Options()).copyWith(
        connectTimeout: options?.connectTimeout ?? _toBeReached,
        receiveTimeout: options?.receiveTimeout ?? _toAnswer,
      );

  /// Whether nothing came back, where a second try may find the way: a connection that broke off, or one that led nowhere.
  static bool mayBeAskedAgain(DioException error) =>
      !_once.contains(error.requestOptions.uri.path) &&
      switch (error.type) {
        DioExceptionType.connectionTimeout ||
        DioExceptionType.receiveTimeout ||
        DioExceptionType.connectionError =>
          true,
        _ => false,
      };
}
