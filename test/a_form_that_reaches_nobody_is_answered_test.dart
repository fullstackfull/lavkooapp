import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:image_picker/image_picker.dart';
import 'package:syriapharmacy/data/datasource/remote/upload.dart';
import 'package:syriapharmacy/data/model/response_model.dart';
import 'package:syriapharmacy/features/profile/controllers/profile_contrroller.dart';
import 'package:syriapharmacy/features/profile/domain/models/profile_model.dart';
import 'package:syriapharmacy/features/profile/domain/services/profile_service_interface.dart';
import 'package:syriapharmacy/features/support/controllers/support_ticket_controller.dart';
import 'package:syriapharmacy/features/support/domain/services/support_ticket_service_interface.dart';

import 'app_screen_harness.dart';

/// The account, a request of support, its replies, a refund, a review and a message are sent as forms with files. Without a connection the first three threw,
/// and every one of them could wait for ever: the button that had been pressed turned until the app was closed, and what had been written was lost.
void main() {
  group('the one that sends the forms', () {
    for (final (name, trouble) in <(String, Object)>[
      ('no way to the shop', http.ClientException('no route')),
      ('no network', const SocketException('no route')),
    ]) {
      test('answers where there is $name', () async {
        final answer = await _send(() => throw trouble);

        expect(answer.statusCode, Upload.unreachable);
        expect(await answer.stream.bytesToString(), isEmpty);
      });
    }

    testWidgets('gives up a minute after a form without an answer',
        (tester) async {
      http.StreamedResponse? answer;
      unawaited(_send(() => Completer<http.StreamedResponse>().future)
          .then((given) => answer = given));

      await tester.pump(const Duration(seconds: 59));
      expect(answer, isNull);
      await tester.pump(const Duration(seconds: 2));
      expect(answer?.statusCode, Upload.unreachable);
    });

    test('waits longer for a film than for a word', () {
      expect(Upload.patienceWith(_form()).inSeconds, 60);
      expect(Upload.patienceWith(_form(bytes: 12000000)).inMinutes, 11);
    });

    test('changes nothing of what the shop answers', () async {
      final answer = await _send(() async => http.StreamedResponse(
          Stream<List<int>>.value(utf8.encode('{"message":"Taken"}')), 422));

      expect(answer.statusCode, 422);
      expect(Upload.sentenceIn(await answer.stream.bytesToString()), 'Taken');
    });

    test('is the only one that sends them', () {
      final alone = <String>[
        for (final file in Directory('lib').listSync(recursive: true))
          if (file is File &&
              file.path.endsWith('.dart') &&
              !file.path.endsWith('remote/upload.dart') &&
              file.readAsStringSync().contains('.send()'))
            file.path,
      ];

      expect(alone, isEmpty);
    });
  });

  test('the sentence of the shop is read in every shape it is written in', () {
    expect(Upload.sentenceIn('"The number is taken"'), 'The number is taken');
    expect(
        Upload.sentenceIn(
            '{"errors":[{"code":"phone","message":"The number is taken"}]}'),
        'The number is taken');
    for (final silent in <String>['', '<html>502</html>', '{}', '[]']) {
      expect(Upload.sentenceIn(silent), isNull, reason: silent);
    }
  });

  for (final (name, status, body) in <(String, int, String)>[
    ('nobody is reached', Upload.unreachable, ''),
    ('a page is answered', 502, '<html><body>Bad gateway</body></html>'),
  ]) {
    testWidgets('the account can be saved again where $name', (tester) async {
      await _stand(tester);
      final account =
          ProfileController(profileServiceInterface: _Accounts(status, body));

      final ResponseModel told = await account.updateUserInfo(
          ProfileModel(
              fName: 'Sara', lName: 'A', phone: '+9665', email: 'a@b.c'),
          '',
          null,
          '');

      expect(account.isLoading, isFalse);
      expect(told.isSuccess, isFalse);
      expect(told.message, words('en', 'could_not_be_sent'));
    });
  }

  testWidgets(
      'a reply to the support can be sent again where nobody is reached',
      (tester) async {
    await _stand(tester);
    final support =
        SupportTicketController(supportTicketServiceInterface: _Support());

    await support.sendReply(7, 'Where is my parcel?');
    await tester.pump();

    expect(support.isLoading, isFalse);
    expect(find.text(words('en', 'could_not_be_sent')), findsOneWidget);
    await tester.pumpAndSettle(const Duration(seconds: 5));
  });
}

Future<void> _stand(WidgetTester tester) => ScreenHarness.open(tester,
    screen: const Scaffold(),
    screenSize: const Size(390, 844),
    locale: const Locale('en'),
    providers: const []);

http.MultipartRequest _form({int bytes = 0}) {
  final form =
      http.MultipartRequest('POST', Uri.parse('https://shop.example.test/'));
  if (bytes > 0) {
    form.files.add(
        http.MultipartFile('file', const Stream<List<int>>.empty(), bytes));
  }
  return form;
}

Future<http.StreamedResponse> _send(
        Future<http.StreamedResponse> Function() answer) =>
    http.runWithClient(() => Upload.send(_form()),
        () => MockClient.streaming((_, __) => answer()));

class _Accounts implements ProfileServiceInterface {
  _Accounts(this.status, this.body);

  final int status;
  final String body;

  @override
  Future<dynamic> updateProfile(
          ProfileModel userInfoModel, String pass, File? file, String token,
          {Map<String, String> marketingConsent =
              const <String, String>{}}) async =>
      http.StreamedResponse(Stream<List<int>>.value(utf8.encode(body)), status);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Support implements SupportTicketServiceInterface {
  @override
  Future<dynamic> sendReply(
          String ticketID, String message, List<XFile?> file) async =>
      http.StreamedResponse(
          const Stream<List<int>>.empty(), Upload.unreachable);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
