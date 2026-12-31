import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';

import '../tool/library_advisories.dart';

String _report(
        {bool isFaulty = false,
        bool isTakenBack = false,
        bool isGivenUp = false}) =>
    jsonEncode(<String, Object>{
      'packages': <Object>[
        <String, Object>{
          'package': 'acme',
          'isDiscontinued': isGivenUp,
          'isCurrentRetracted': isTakenBack,
          'isCurrentAffectedByAdvisory': isFaulty,
          'current': <String, String>{'version': '1.2.0'},
        },
      ],
    });

String _but(
        {String version = '1.2.0', String reason = 'the part is not used'}) =>
    jsonEncode(<Object>[
      <String, String>{
        'package': 'acme',
        'version': version,
        'reason': reason,
        'until': '2027-01-31'
      },
    ]);

int _code(String report,
        {String exceptions = '[]', String today = '2027-01-31'}) =>
    judge(report, exceptions, today: today).code;

void main() {
  test('a known fault and a version that was taken back stop the build', () {
    expect(_code(_report()), 0);
    expect(_code(_report(isFaulty: true)), 1);
    expect(_code(_report(isTakenBack: true)), 1);
    expect(_code(_report(isGivenUp: true)), 0);
  });

  test('an exception is of one version, has a reason and ends on its day', () {
    final String report = _report(isFaulty: true);
    expect(_code(report, exceptions: _but()), 0);
    expect(_code(report, exceptions: _but(), today: '2027-02-01'), 1);
    expect(_code(report, exceptions: _but(version: '1.1.0')), 1);
    expect(_code(report, exceptions: _but(reason: ' ')), 2);
  });

  test('a report that says nothing of advisories did not check', () {
    expect(_code(''), 2);
    expect(_code('{"packages": []}'), 2);
    expect(_code('{"packages": [{"package": "acme"}]}'), 2);
  });
}
