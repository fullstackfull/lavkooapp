import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:syriapharmacy/data/model/error_response.dart';
import 'package:syriapharmacy/features/auth/controllers/auth_controller.dart';
import 'package:syriapharmacy/features/shipping/shipping_refusal.dart';
import 'package:syriapharmacy/features/storefront/storefront_refusal.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/main.dart';
import 'package:provider/provider.dart';

class ApiErrorHandler {
  /// The sentence an answer that is NOT a JSON object carries, or null when it
  /// carries none.
  ///
  /// Several v1 endpoints answer `response()->json('some sentence', 403)`,
  /// which is a bare JSON string and not an object -- a refused chat type is
  /// one. A page is deliberately not a sentence: an HTML error page from a
  /// proxy in front of the API is not something to put in front of a customer,
  /// so it falls back to the status line the app has always shown.
  static String? _textOfANonObjectBody(dynamic body) {
    if (body is! String) {
      return null;
    }

    final String text = body.trim();

    return text.isEmpty || text.startsWith('<') ? null : text;
  }

  /// Did this error mean the request never got an answer, as opposed to being refused?
  ///
  /// The distinction matters wherever a retry is not free. A 403 is the server saying no, and the
  /// customer may try again. A timeout says nothing at all: the order may exist, the payment may
  /// have gone through, and the honest thing to tell the customer is that we do not know yet.
  ///
  /// `unknown` is included because Dio reports a socket failure with no response that way.
  static bool neverAnswered(dynamic error) {
    if (error is! DioException) return false;

    switch (error.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
      case DioExceptionType.connectionError:
      case DioExceptionType.cancel:
        return true;
      case DioExceptionType.unknown:
        return error.response == null;
      case DioExceptionType.badResponse:
      case DioExceptionType.badCertificate:
        return false;
    }
  }

  /// Whether an order may exist although this is what came back for it. Wider than [neverAnswered]: an answer of whatever stands before the
  /// shop, or one that broke off, says as little about the order as silence does. Only a clear answer of the shop's own application settles it.
  static bool leavesTheOrderOpen(dynamic error) =>
      error is! DioException || !isTheShopsClearAnswer(error.response);

  /// A failure of the server, a request it gave up on, a page and an empty body are none.
  static bool isTheShopsClearAnswer(Response<dynamic>? answer) {
    final int status = answer?.statusCode ?? 0;
    if (status == 0 || status == 408 || status >= 500) return false;

    return switch (answer!.data) {
      Map() || List() => true,
      final String said => said.trim().isNotEmpty &&
          '${answer.headers.value(Headers.contentTypeHeader)}'.contains('json'),
      _ => false,
    };
  }

  /// The sentence a customer reads, in the customer's language, where the app stands on a screen; [technical] stands in without one.
  static String _said(String key, String technical) {
    final context = Get.context;
    final sentence = context == null ? null : getTranslated(key, context);

    return sentence == null || sentence == key ? technical : sentence;
  }

  static String _notLoaded(int? status) => _said(
      'internal_server_error', 'Failed to load data - status code: $status');

  /// The reason a refusal states, whatever shape it was sent in, and the plain sentence for its status where it states none.
  static String _refusalOf(Response<dynamic> answer) {
    final body = answer.data;
    if (body is! Map) {
      return _textOfANonObjectBody(body) ?? _notLoaded(answer.statusCode);
    }

    final said = ErrorResponse.fromJson(Map<String, dynamic>.from(body))
            .errors
            ?.firstOrNull
            ?.message ??
        body['message'];

    return said is String && said.trim().isNotEmpty
        ? said
        : _notLoaded(answer.statusCode);
  }

  static dynamic getMessage(dynamic error) {
    dynamic errorDescription = "";
    if (error is Exception) {
      try {
        if (error is DioException) {
          // A storefront that may not sell yet refuses with a 422 and its own message, which is already in the customer's language.
          // Without this the 422 reads "Failed to load data - status code: 422".
          final String? storefrontRefusal =
              StorefrontRefusal.messageOf(error.response?.data);
          if (storefrontRefusal != null) {
            return storefrontRefusal;
          }

          // A basket refused for where it is going answers 403 with every reason it was refused for, each already in the customer's
          // language. Without this the customer reads "Failed to load data - status code: 403" and is told nothing they can act on.
          final String? shippingRefusal =
              ShippingRefusal.messageOf(error.response?.data);
          if (shippingRefusal != null) {
            return shippingRefusal;
          }

          switch (error.type) {
            case DioExceptionType.cancel:
              errorDescription = _said('internal_server_error',
                  "Request to API server was cancelled");
              break;
            case DioExceptionType.connectionTimeout:
              errorDescription = _said('no_internet_connection',
                  "Connection timeout with API server");
              break;
            case DioExceptionType.sendTimeout:
              errorDescription =
                  _said('no_internet_connection', "Send timeout");
              break;
            case DioExceptionType.receiveTimeout:
              errorDescription = _said('no_internet_connection',
                  "Receive timeout in connection with API server");
              break;
            case DioExceptionType.badResponse:
              switch (error.response!.statusCode) {
                case 403:
                  // A refusal is not always a JSON object. Several v1
                  // endpoints answer `response()->json(translate('...'), 403)`
                  // -- a bare JSON string -- and indexing a String with
                  // 'errors' raises a TypeError, which the catch below does not
                  // hold and which is raised from inside the calling
                  // repository's own catch block, so it escaped the repository
                  // and the customer was shown nothing at all. An object is
                  // read exactly as it always was.
                  if (error.response!.data is! Map) {
                    errorDescription =
                        _textOfANonObjectBody(error.response!.data) ??
                            _notLoaded(error.response!.statusCode);
                  } else if (error.response!.data['errors'] != null) {
                    ErrorResponse errorResponse =
                        ErrorResponse.fromJson(error.response?.data);
                    errorDescription =
                        errorResponse.errors?.firstOrNull?.message;
                  } else {
                    errorDescription = error.response!.data['message'];
                  }

                  if (kDebugMode) {
                    print(
                        "=================403=============>>$errorDescription");
                  }

                  break;
                case 401:
                  // As 403 above, and nobody is signed out who was not signed in: a visitor's basket and storefront live beside the token.
                  errorDescription = _refusalOf(error.response!);
                  final account =
                      Provider.of<AuthController>(Get.context!, listen: false);
                  if (account.isLoggedIn()) account.clearSharedData();
                  break;
                case 404:
                  break;
                case 400:
                  // As 403 above: a body that is not an object used to throw
                  // out of the repository.
                  if (error.response!.data is! Map) {
                    errorDescription =
                        _textOfANonObjectBody(error.response!.data) ??
                            _notLoaded(error.response!.statusCode);
                  } else if (error.response!.data['errors'] != null) {
                    ErrorResponse errorResponse =
                        ErrorResponse.fromJson(error.response?.data);
                    errorDescription =
                        errorResponse.errors?.firstOrNull?.message;
                  } else {
                    errorDescription = error.response?.data['message'] ?? '';
                  }
                  break;
                case 500:
                  if (kDebugMode) {
                    print(
                        "-----------500------------->>${error.response!.data}");
                  }
                  errorDescription =
                      _said('internal_server_error', 'Internal server error');
                case 503:
                  // A server that is being worked on answers with a page as often as with an object.
                  errorDescription = _refusalOf(error.response!);
                  break;
                case 429:
                  errorDescription = _said(
                      'too_many_requests', '${error.response!.statusMessage}');
                  break;
                default:
                  // The statuses with no case of their own -- a 422 from
                  // anywhere but the two refusals read at the top, a 502 page
                  // from a proxy in front of the API. An object reads exactly
                  // as it always did, including the "Failed to load data"
                  // sentence for one with no `errors`; a body that is not an
                  // object used to throw out of the repository instead.
                  if (error.response!.data is! Map) {
                    errorDescription =
                        _textOfANonObjectBody(error.response!.data) ??
                            _notLoaded(error.response!.statusCode);
                    break;
                  }

                  ErrorResponse errorResponse =
                      ErrorResponse.fromJson(error.response!.data);
                  if ('$errorResponse'.isNotEmpty) {
                    errorDescription = errorResponse;
                  } else {
                    errorDescription = _notLoaded(error.response!.statusCode);
                  }
              }
              break;
            case DioExceptionType.badCertificate:
              // TODO: Handle this case.
              break;
            case DioExceptionType.connectionError:
            case DioExceptionType.unknown:
              errorDescription =
                  _said('no_internet_connection', 'No connection');
              break;
          }
        } else {
          errorDescription =
              _said('internal_server_error', 'Unexpected error occured');
        }
      } catch (e) {
        // Whatever could not be read here, the caller gets its answer: without one its button would turn for ever.
        if (kDebugMode) {
          print("The refusal could not be read: $e");
        }
        errorDescription =
            _said('internal_server_error', 'Unexpected error occured');
      }
    } else {
      errorDescription = "is not a subtype of exception";
    }
    return errorDescription;
  }
}
