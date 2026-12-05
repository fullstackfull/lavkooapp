import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:syriapharmacy/features/auth/domain/models/register_model.dart';
import 'package:syriapharmacy/features/marketing/domain/models/marketing_consent_block.dart';
import 'package:syriapharmacy/features/marketing/widgets/marketing_consent_boxes_widget.dart';
import 'package:syriapharmacy/features/profile/domain/models/profile_model.dart';
import 'package:syriapharmacy/features/splash/domain/models/config_model.dart';

/// A2-13's app half: the registration form and the account page ask the customer for their marketing choice, and file it.
///
/// **Everything here turns on one rule: the SERVER decides.** It decides whether to ask at all, which channels, what the purpose is and
/// -- the part this app must never invent -- what the posted field is called. `MarketingConsentChoice::apiAsk()` carries all four in
/// `GET /api/v1/config`, and the block is absent for every shop with the consent gate or the forms switch off, which is every shop
/// today. So the first case is the one that matters most: with no block, no box is drawn and no field is posted, and the two screens are
/// exactly what they are now.
///
/// **Nothing is ever pre-ticked.** A box this app ticked would record a decision the customer did not make, which is the one thing a
/// consent store must not hold. At registration every box starts empty. On the account page they start from what the customer HOLDS,
/// which the profile answer says, and which is the held state and not the last decision -- a grant then a withdrawal reads false.
///
/// What this does NOT claim: no message is sent anywhere by any of this, and nothing here is a legal review of the wording. A2-13 keeps
/// those clauses.
const String _asksEmailAndSms = '''
{"ask": true, "purpose": "newsletter", "channels": ["email", "sms"],
 "fields": {"email": "marketing_consent_email", "sms": "marketing_consent_sms"}}''';

MarketingConsentBlock? _blockOf(String json) =>
    MarketingConsentBlock.fromJson(jsonDecode(json));

ConfigModel _configWith(Object? marketingConsent) => ConfigModel.fromJson(
    <String, dynamic>{'marketing_consent': marketingConsent});

Future<List<String>> _rowsOf(WidgetTester tester, MarketingConsentBlock? block,
    {Set<String> ticked = const <String>{}}) async {
  await tester.pumpWidget(MaterialApp(
    home: Scaffold(
      body: MarketingConsentBoxes(
        block: block,
        ticked: ticked,
        onChanged: (_) {},
      ),
    ),
  ));

  return tester
      .widgetList<Text>(find.byType(Text))
      .map((Text text) => text.data ?? '')
      .toList();
}

void main() {
  group('the shop decides whether there is a question at all', () {
    test('a config answer with no block asks nothing', () {
      expect(_configWith(null).marketingConsent, isNull);
      expect(ConfigModel.fromJson(<String, dynamic>{}).marketingConsent, isNull,
          reason: 'which is every shop today, and the screens are unchanged');
    });

    test('a block that says ask false is no block', () {
      expect(
          _blockOf(
              '{"ask": false, "channels": ["email"], "fields": {"email": "x"}}'),
          isNull);
    });

    test('a block with no field name for a channel does not offer that channel',
        () {
      final MarketingConsentBlock? block = _blockOf(
          '{"ask": true, "channels": ["email", "sms"], "fields": {"email": "marketing_consent_email"}}');

      expect(block, isNotNull);
      expect(block!.channels, <String>['email'],
          reason: 'a box whose answer cannot be posted is a box that lies');
      expect(block.fieldFor('sms'), isNull);
    });

    test('a block whose channels all lack a field is no block', () {
      expect(_blockOf('{"ask": true, "channels": ["email"], "fields": {}}'),
          isNull);
    });

    test('an answer this app cannot read leaves the forms as they are', () {
      expect(MarketingConsentBlock.fromJson('not an object'), isNull);
      expect(MarketingConsentBlock.fromJson(<String, Object?>{'ask': true}),
          isNull);
    });
  });

  group('the channels and the field names are the server\'s', () {
    test('the block carries the channels in the order the shop listed them',
        () {
      final MarketingConsentBlock block = _blockOf(_asksEmailAndSms)!;

      expect(block.channels, <String>['email', 'sms']);
      expect(block.purpose, 'newsletter');
      expect(block.fieldFor('EMAIL'), 'marketing_consent_email',
          reason: 'a channel is a channel whatever case it arrives in');
    });

    test(
        'a channel the shop has not listed has no field, and the app must not make one up',
        () {
      expect(_blockOf(_asksEmailAndSms)!.fieldFor('whatsapp'), isNull);
    });

    test(
        'the answer posts the server\'s field names, with 1 for ticked and 0 for not',
        () {
      final MarketingConsentBlock block = _blockOf(_asksEmailAndSms)!;

      expect(block.answer(<String>{'email'}), <String, String>{
        'marketing_consent_email': '1',
        'marketing_consent_sms': '0',
      });
      expect(
          block.answer(const <String>{}),
          <String, String>{
            'marketing_consent_email': '0',
            'marketing_consent_sms': '0',
          },
          reason:
              '0 and not an absent field: on the account page an unticked box is a withdrawal, and silence is not');
      expect(
          block.answer(<String>{'push'}),
          <String, String>{
            'marketing_consent_email': '0',
            'marketing_consent_sms': '0',
          },
          reason:
              'a channel the shop did not ask about is not posted, however it got into the set');
    });
  });

  group('what the registration sends', () {
    test(
        'a registration of a shop that asks nothing is the registration it is now',
        () {
      final RegisterModel register =
          RegisterModel(fName: 'Noura', email: 'noura@example.test');

      expect(
          register
              .toJson()
              .keys
              .where((String key) => key.startsWith('marketing_consent')),
          isEmpty);
    });

    test(
        'a ticked channel rides on the registration under the server\'s own field name',
        () {
      final RegisterModel register = RegisterModel(fName: 'Noura')
        ..marketingConsent =
            _blockOf(_asksEmailAndSms)!.answer(<String>{'sms'});

      final Map<String, dynamic> body = register.toJson();

      expect(body['marketing_consent_sms'], '1');
      expect(body['marketing_consent_email'], '0');
      expect(body['f_name'], 'Noura',
          reason: 'and everything the registration already sent is still sent');
    });
  });

  group('what the account page reads', () {
    test('the profile answer says which channels the customer holds', () {
      final ProfileModel profile = ProfileModel.fromJson(<String, dynamic>{
        'f_name': 'Noura',
        'marketing_consent': <String, Object?>{'email': true, 'sms': false},
      });

      expect(profile.marketingConsentHeld, <String>{'email'},
          reason: 'the held state: a channel answered false is not ticked');
    });

    test('a profile answer with no such key holds nothing', () {
      expect(
          ProfileModel.fromJson(<String, dynamic>{'f_name': 'Noura'})
              .marketingConsentHeld,
          isEmpty);
      expect(MarketingConsentBlock.heldFromJson('not a map'), isEmpty);
    });
  });

  group('the boxes themselves', () {
    testWidgets('a shop that asks nothing draws nothing',
        (WidgetTester tester) async {
      await _rowsOf(tester, null);

      expect(find.byType(Text), findsNothing,
          reason: 'the registration and account screens are unchanged today');
      expect(find.byType(InkWell), findsNothing);
    });

    testWidgets('a shop that asks draws one row per channel it listed',
        (WidgetTester tester) async {
      await _rowsOf(tester, _blockOf(_asksEmailAndSms));

      expect(find.byType(InkWell), findsNWidgets(2),
          reason: 'one tappable row per channel, and no more');
    });

    testWidgets(
        'a channel this build has no string for is labelled by its own code',
        (WidgetTester tester) async {
      final List<String> rows = await _rowsOf(
        tester,
        _blockOf(
            '{"ask": true, "channels": ["carrier_pigeon"], "fields": {"carrier_pigeon": "marketing_consent_carrier_pigeon"}}'),
      );

      expect(rows, contains('CARRIER_PIGEON'),
          reason:
              'a row a customer can read beats a blank one, the same choice the seller app made for an unknown market');
    });

    testWidgets('nothing is ticked unless it was passed in as ticked',
        (WidgetTester tester) async {
      await _rowsOf(tester, _blockOf(_asksEmailAndSms));
      final Iterable<Icon> empty = tester.widgetList<Icon>(find.byType(Icon));

      expect(empty, hasLength(2));
      expect(
          empty.every((Icon icon) => icon.color == Colors.transparent), isTrue,
          reason:
              'a box this app ticked would record a decision the customer did not make');

      await _rowsOf(tester, _blockOf(_asksEmailAndSms),
          ticked: <String>{'email'});
      final List<Icon> withOne =
          tester.widgetList<Icon>(find.byType(Icon)).toList();

      expect(withOne.where((Icon icon) => icon.color != Colors.transparent),
          hasLength(1),
          reason: 'exactly the channel that was ticked');
    });

    testWidgets(
        'tapping a row hands back the whole new set, and tapping it again takes it out',
        (WidgetTester tester) async {
      // Held by the test the way a screen holds it, because the widget holds none: the screen owns the set and rebuilds, and a test
      // that kept passing the first set would be measuring its own harness.
      Set<String> ticked = <String>{'email'};

      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: StatefulBuilder(
            builder: (BuildContext context,
                    void Function(void Function()) setState) =>
                MarketingConsentBoxes(
              block: _blockOf(_asksEmailAndSms),
              ticked: ticked,
              onChanged: (Set<String> next) => setState(() => ticked = next),
            ),
          ),
        ),
      ));

      await tester.tap(find.byType(InkWell).last);
      await tester.pump();
      expect(ticked, <String>{'email', 'sms'});

      await tester.tap(find.byType(InkWell).first);
      await tester.pump();
      expect(ticked, <String>{'sms'},
          reason:
              'unticking is a decision too, which the account page sends as a withdrawal');
    });
  });

  group('the strings', () {
    test('every language file carries the question and the four channels', () {
      for (final FileSystemEntity file
          in Directory('assets/language').listSync()) {
        if (!file.path.endsWith('.json')) {
          continue;
        }

        final Map<String, dynamic> strings =
            jsonDecode(File(file.path).readAsStringSync())
                as Map<String, dynamic>;

        for (final String key in <String>[
          'marketing_consent_ask',
          'marketing_consent_email',
          'marketing_consent_sms',
          'marketing_consent_whatsapp',
          'marketing_consent_push',
        ]) {
          expect(strings[key], isA<String>(),
              reason: '${file.path} is missing $key');
          expect('${strings[key]}'.trim(), isNotEmpty,
              reason: '${file.path} has $key empty');
        }
      }
    });
  });
}
