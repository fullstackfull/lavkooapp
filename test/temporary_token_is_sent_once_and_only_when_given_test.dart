import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:syriapharmacy/data/datasource/remote/dio/dio_client.dart';
import 'package:syriapharmacy/data/datasource/remote/dio/logging_interceptor.dart';
import 'package:syriapharmacy/features/auth/domain/repositories/auth_repository.dart';
import 'package:syriapharmacy/utill/app_constants.dart';

/// Every request that left the client, with the body it carried.
class _RecordingAdapter implements HttpClientAdapter {
  final List<RequestOptions> sent = <RequestOptions>[];

  /// What the server answers; a social login answers one of these shapes.
  Map<String, dynamic> answer = <String, dynamic>{};

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    sent.add(options);

    return ResponseBody.fromString(
      jsonEncode(answer),
      200,
      headers: <String, List<String>>{
        Headers.contentTypeHeader: <String>[Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

/// J-12.2: the app sends `temporary_token` to the existing-account check ONCE, and only when the server gave it one.
///
/// It had no test and no CI run, on a diff of two files. The thing behind it is what the token IS: the server mints a
/// `temporary_token` when a social login lands on an e-mail that already has an account, and it stands for "this person has proved
/// the social side and is deciding whether to join the two accounts". So it is a credential with one job, and two ways of being
/// wrong. Send it when the server did not give one -- an empty string, or a `null` that became `"null"` on its way into a map --
/// and the server is asked to join accounts on a token it never issued. Send it twice, or keep it after the question is answered,
/// and a credential that was meant for one decision is available for a second.
///
/// Driven through the real `AuthRepository` and the real `DioClient`, with an adapter that records the body of every request that
/// left the client, so what is asserted is what the server would receive.
void main() {
  late _RecordingAdapter adapter;
  late AuthRepository repository;

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    adapter = _RecordingAdapter();
    final SharedPreferences preferences = await SharedPreferences.getInstance();
    repository = AuthRepository(
      dioClient: DioClient(
        'https://shop.test',
        Dio()..httpClientAdapter = adapter,
        loggingInterceptor: LoggingInterceptor(),
        sharedPreferences: preferences,
      ),
      sharedPreferences: preferences,
    );
  });

  Map<String, dynamic> bodyOfTheCheck() {
    final List<RequestOptions> checks = adapter.sent
        .where((RequestOptions options) => options.uri.path
            .endsWith(AppConstants.existingAccountCheck.split('?').first))
        .toList();

    expect(checks.length, 1,
        reason:
            'the existing-account check must be asked exactly once per answer');

    return Map<String, dynamic>.from(
        checks.single.data as Map<dynamic, dynamic>);
  }

  group('the existing-account check', () {
    test('carries the token when the server gave one', () async {
      await repository.existingAccountCheck(
        email: 'someone@example.test',
        userResponse: 1,
        medium: 'google',
        temporaryToken: 'a-token-the-server-minted',
      );

      expect(bodyOfTheCheck()['temporary_token'], 'a-token-the-server-minted');
    });

    test(
        'carries the e-mail, the answer and the medium beside it, and nothing else',
        () async {
      await repository.existingAccountCheck(
        email: 'someone@example.test',
        userResponse: 1,
        medium: 'google',
        temporaryToken: 'a-token-the-server-minted',
      );

      expect(bodyOfTheCheck().keys.toList()..sort(),
          <String>['email', 'medium', 'temporary_token', 'user_response']);
    });

    test('does not carry the key at all when the server gave no token',
        () async {
      await repository.existingAccountCheck(
        email: 'someone@example.test',
        userResponse: 1,
        medium: 'google',
      );

      final Map<String, dynamic> body = bodyOfTheCheck();

      expect(body.containsKey('temporary_token'), isFalse,
          reason:
              'a null token must be absent, not sent as an empty string or as the word null');
      expect(body.keys.toList()..sort(),
          <String>['email', 'medium', 'user_response']);
    });

    test(
        'refusing to join the accounts carries the token too, because it is the same decision',
        () async {
      await repository.existingAccountCheck(
        email: 'someone@example.test',
        userResponse: 0,
        medium: 'apple',
        temporaryToken: 'a-token-the-server-minted',
      );

      final Map<String, dynamic> body = bodyOfTheCheck();

      expect(body['user_response'], 0);
      expect(body['temporary_token'], 'a-token-the-server-minted');
    });

    /// Once per answer, which is the other half of the criterion: two calls are two decisions, and the client must not have
    /// repeated the first on its own.
    test('is sent once per call and never retried by the client', () async {
      await repository.existingAccountCheck(
        email: 'someone@example.test',
        userResponse: 1,
        medium: 'google',
        temporaryToken: 'a-token-the-server-minted',
      );

      expect(adapter.sent.length, 1,
          reason: 'one call, one request: the client adds no retry of its own');
    });

    test('goes to the address the app has always used for it', () async {
      await repository.existingAccountCheck(
        email: 'someone@example.test',
        userResponse: 1,
        medium: 'google',
        temporaryToken: 'a-token-the-server-minted',
      );

      expect(adapter.sent.single.uri.path, endsWith('existing-account-check'));
      expect(adapter.sent.single.method, 'POST');
    });
  });

  /// Where the token comes from. The repository is handed it; what hands it over is the social-login answer, and the only shape
  /// that carries one is an answer whose `temporary_token` is a non-empty string.
  group('the token the server minted', () {
    test('a social login that returns one puts it in the answer the app reads',
        () async {
      adapter.answer = <String, dynamic>{
        'temporary_token': 'a-token-the-server-minted',
        'message': 'account exists'
      };

      final dynamic response = await repository
          .socialLogin(<String, dynamic>{'medium': 'google', 'token': 'x'});

      expect(response.response.data['temporary_token'],
          'a-token-the-server-minted');
    });

    test(
        'a social login that signs the customer straight in returns no temporary token at all',
        () async {
      adapter.answer = <String, dynamic>{'token': 'a-real-session-token'};

      final dynamic response = await repository
          .socialLogin(<String, dynamic>{'medium': 'google', 'token': 'x'});

      expect(
          (response.response.data as Map<String, dynamic>)
              .containsKey('temporary_token'),
          isFalse,
          reason:
              'there is nothing to join: the app must not invent a token to send to the check');
    });
  });
}
