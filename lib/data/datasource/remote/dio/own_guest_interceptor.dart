import 'dart:io';

import 'package:dio/dio.dart';
import 'package:syriapharmacy/data/datasource/remote/dio/dio_client.dart';
import 'package:syriapharmacy/utill/app_constants.dart';

/// Whoever has not signed in is still somebody: the guest the shop gave this installation. A request that names a guest names that one.
///
/// Some forty requests, and the addresses a theme sends the app, name guest 1 where a catalogue route only asks whether there is a guest.
/// They go on being written that way, because the app files an answer under the address it asked with: with its own guest in the address
/// it would keep one catalogue for every guest it has ever been, and never find again what an earlier release filed. The guest is named
/// here instead, as the request leaves.
///
/// A shop that serves only the guests who prove who they are turns away what was asked before this installation was a guest, and a guest
/// an earlier release was given without a secret. A shop that serves only the guests it has turns away one that is missing from the copy
/// it was restored from. Such a request is asked once more, as the guest the shop makes of the installation then. It was turned away at
/// the door, before anything was done with it, so asking it again repeats nothing.
class OwnGuestInterceptor extends Interceptor {
  final DioClient client;

  OwnGuestInterceptor({required this.client});

  static const String _parameter = 'guest_id';

  /// The guest that is named where nobody asked which one this installation is.
  static const String _anybody = '1';

  /// What the shop says at the door to whoever it does not take for the guest they name. A payment or a sign-in that failed has the same
  /// status and says what failed: that is an answer, and no reason to become another guest.
  static const String _notThatGuest = 'Unauthorized';

  static final RegExp _inTheAddress = RegExp('(?<=[?&]$_parameter=)[^&#]*');

  /// The secret of the guest that was made here last. A shop that turns that one away too would turn away the next, so its refusal is an
  /// answer: this is what keeps a request from being asked for ever.
  String? _secretOfTheGuestMadeHere;

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    final String? ownGuest = client.guestId;

    if (ownGuest != null &&
        !client.isSignedIn &&
        _guestNamedBy(options) == _anybody) {
      _name(options, ownGuest);
    }

    handler.next(options);
  }

  @override
  Future<void> onError(
      DioException err, ErrorInterceptorHandler handler) async {
    if (!_isTurnedAwayAtTheDoor(err)) {
      return handler.next(err);
    }

    try {
      handler.resolve(await _askAgain(err));
    } catch (failure) {
      // Dio waits for the handler and not for this method, so a failure that did not reach the handler would leave the caller waiting.
      handler.next(failure is DioException ? failure : err);
    }
  }

  bool _isTurnedAwayAtTheDoor(DioException err) {
    final Object? answer = err.response?.data;

    return err.response?.statusCode == HttpStatus.unauthorized &&
        answer is Map &&
        answer['message'] == _notThatGuest &&
        !client.isSignedIn &&
        _guestNamedBy(err.requestOptions) != null;
  }

  Future<Response<dynamic>> _askAgain(DioException refusal) async {
    final RequestOptions refused = refusal.requestOptions;

    if (_ownSecret == null || _isRefusedAsOurselves(refused)) {
      await _becomeAnotherGuest(refusal);
    }

    _name(refused, client.guestId!);
    refused.headers.addAll(client.guestHeaders);

    return client.dio!.fetch<dynamic>(refused);
  }

  String? get _ownSecret => client.guestHeaders[AppConstants.guestSecretHeader];

  /// Whether the shop turned away the guest this installation is now, and not one it was when the request was written.
  bool _isRefusedAsOurselves(RequestOptions refused) =>
      _guestNamedBy(refused) == client.guestId &&
      refused.headers[AppConstants.guestSecretHeader] == _ownSecret;

  /// The refusal stands when the shop makes no guest who can prove itself.
  Future<void> _becomeAnotherGuest(DioException refusal) async {
    final String? refusedSecret = _ownSecret;
    if (refusedSecret != null && refusedSecret == _secretOfTheGuestMadeHere) {
      throw refusal;
    }

    await client.becomeAGuest?.call();
    if (_ownSecret == null || _ownSecret == refusedSecret) {
      throw refusal;
    }

    _secretOfTheGuestMadeHere = _ownSecret;
  }

  static String? _guestNamedBy(RequestOptions options) {
    final Object? body = options.data;

    return _inTheAddress.stringMatch(options.path) ??
        options.queryParameters[_parameter]?.toString() ??
        (body is Map ? body[_parameter]?.toString() : null);
  }

  /// The maps are copied, for they are the caller's own.
  static void _name(RequestOptions options, String guestId) {
    final Object? body = options.data;

    options.path = options.path.replaceAll(_inTheAddress, guestId);
    if (options.queryParameters.containsKey(_parameter)) {
      options.queryParameters = <String, dynamic>{
        ...options.queryParameters,
        _parameter: guestId,
      };
    }
    if (body is Map && body.containsKey(_parameter)) {
      options.data = <String, dynamic>{...body, _parameter: guestId};
    }
  }
}
