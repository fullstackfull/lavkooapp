import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:syriapharmacy/features/privacy/whose_answers.dart';
import 'package:syriapharmacy/utill/app_constants.dart';

/// How the country of the shop wants the customer to be asked before anything is measured or advertised, as `privacy_consent` of the
/// config says it. The server that sends none has no such rule.
class PrivacyRule {
  const PrivacyRule({
    required this.isAsked,
    required this.startsBeforeTheAnswer,
    required this.header,
    required this.accepted,
    required this.refused,
    required this.days,
  });

  static const String usualHeader = 'X-Privacy-Consent';
  static const String usualRefusal = 'refused';

  final bool isAsked;

  /// False: nothing is measured and nothing advertised before a yes. True: it goes on until a no.
  final bool startsBeforeTheAnswer;

  final String header;
  final String accepted;
  final String refused;

  /// An older answer is asked for again.
  final int days;

  static PrivacyRule? fromJson(Object? json) {
    if (json is! Map) return null;
    String word(String key, String otherwise) {
      final String said = '${json[key] ?? ''}'.trim();
      return said.isEmpty ? otherwise : said;
    }

    final int days = int.tryParse('${json['days']}') ?? 0;
    return PrivacyRule(
      isAsked: json['ask'] == true,
      startsBeforeTheAnswer: json['starts_before_the_answer'] == true,
      header: word('header', usualHeader),
      accepted: word('accepted', 'accepted'),
      refused: word('refused', usualRefusal),
      days: days > 0 ? days : 180,
    );
  }
}

/// What the customer of this phone answered to being measured and advertised to, and the rule it was asked under.
///
/// Both lie in the settings of the phone, because the first request of a start is made before the server has said anything. The rule is of
/// the country the shop is open for, and goes when the customer leaves that country ([forgetTheRule]).
class PrivacyConsent {
  const PrivacyConsent(this._settings, {this.now = DateTime.now});

  final SharedPreferences _settings;
  final DateTime Function() now;

  PrivacyRule? get rule =>
      PrivacyRule.fromJson(_read(AppConstants.privacyRule));

  /// True for a yes, false for a no, null where there is no answer that still stands. A yes ends with its days; a no is asked about again
  /// and holds until then.
  bool? get answer {
    final Map<dynamic, dynamic>? said = _said;
    if (said == null) return null;

    return said['yes'] == true && !_stands(said) ? null : said['yes'] as bool;
  }

  /// Whether it is young enough, and not the yes of somebody who has left.
  bool _stands(Map<dynamic, dynamic> said) =>
      !_isOld(said) &&
      (said['yes'] == false || _whose.isStillOf(_timeOf(said)));

  WhoseAnswers get _whose => WhoseAnswers(_settings);

  /// The answer that is written down, where it is of the customer this phone is used by.
  Map<dynamic, dynamic>? get _said {
    final Object? said = _read(AppConstants.privacyAnswer);

    return said is Map && said['yes'] is bool && _whose.counts(_timeOf(said))
        ? said
        : null;
  }

  static DateTime? _timeOf(Map<dynamic, dynamic> said) =>
      DateTime.tryParse('${said['at']}');

  /// Whether the customer is to be asked now.
  bool get isToBeAsked {
    if (!(rule?.isAsked ?? false) || _whose.isWaiting) return false;
    final Map<dynamic, dynamic>? said = _said;

    return said == null || !_stands(said);
  }

  /// Whether the app may measure for advertising. Never without a rule: nobody could have been asked.
  bool get mayMeasure => switch (rule) {
        null => false,
        final PrivacyRule rule =>
          answer ?? (rule.startsBeforeTheAnswer && !_whose.isWaiting),
      };

  /// What every request to the shop says of it: nothing before there is an answer. A no is said also while the rule of a country is not
  /// known yet, for that country may be one that measures until it hears a no.
  Map<String, String> get headers => switch ((rule, answer)) {
        (final PrivacyRule rule, final bool yes) => <String, String>{
            rule.header: yes ? rule.accepted : rule.refused,
          },
        (null, false) => const <String, String>{
            PrivacyRule.usualHeader: PrivacyRule.usualRefusal,
          },
        _ => const <String, String>{},
      };

  /// Takes the rule out of an answer of the config. True where it is another than before.
  Future<bool> hear(Object? json) async {
    final String? before = _settings.getString(AppConstants.privacyRule);
    final String? now = json is Map ? jsonEncode(json) : null;
    if (now == before) return false;
    now == null
        ? await _settings.remove(AppConstants.privacyRule)
        : await _settings.setString(AppConstants.privacyRule, now);

    return true;
  }

  /// Until the next country has said its own, nothing is measured and no yes is told.
  Future<void> forgetTheRule() => _settings.remove(AppConstants.privacyRule);

  Future<void> say({required bool yes}) => _settings.setString(
      AppConstants.privacyAnswer,
      jsonEncode(<String, Object>{
        'yes': yes,
        'at': now().toUtc().toIso8601String(),
      }));

  bool _isOld(Map<dynamic, dynamic> said) {
    final DateTime? at = _timeOf(said);
    final int days = rule?.days ?? 180;

    return at == null || now().difference(at) >= Duration(days: days);
  }

  Object? _read(String key) {
    final Object? stored = _settings.get(key);
    if (stored is! String) return null;
    try {
      return jsonDecode(stored);
    } on FormatException {
      return null;
    }
  }
}
