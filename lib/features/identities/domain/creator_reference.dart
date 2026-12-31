import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:syriapharmacy/features/privacy/privacy_consent.dart';
import 'package:syriapharmacy/features/privacy/whose_answers.dart';
import 'package:syriapharmacy/utill/app_constants.dart';

/// The word of the shop that says which link of a person this customer opened. It goes with every request, so the order and the payment
/// carry it, and says nothing of who the customer is.
///
/// It is written down only once the customer may be measured: until then it lies in the memory of this start, and a no takes it away. One
/// that an earlier customer of the phone brought counts for nobody else.
class CreatorReference {
  const CreatorReference(this._settings);

  final SharedPreferences _settings;

  static Map<String, String>? _heard;

  static final RegExp _word = RegExp(r'^\d{1,18}\.\d{1,12}\.[0-9a-f]{32}$');

  /// Takes it out of the shop's answer to a link that was opened.
  void hear(Object? creator) {
    final Object? word = creator is Map ? creator['reference'] : null;
    if (word is! String || !_word.hasMatch(word)) return;
    _heard = <String, String>{
      'word': word,
      'at': DateTime.now().toUtc().toIso8601String(),
    };
  }

  Map<String, String> get headers {
    final PrivacyConsent consent = PrivacyConsent(_settings);
    if (!consent.mayMeasure) {
      if (consent.answer == false) forget();
      return const <String, String>{};
    }
    if (_heard case final Map<String, String> heard) {
      _settings.setString(AppConstants.creatorReference, jsonEncode(heard));
      _heard = null;
    }
    final Map<dynamic, dynamic>? kept = _kept;
    final DateTime? at = DateTime.tryParse('${kept?['at']}');
    final WhoseAnswers whose = WhoseAnswers(_settings);

    return kept == null || !whose.counts(at) || !whose.isStillOf(at)
        ? const <String, String>{}
        : <String, String>{
            AppConstants.creatorReferenceHeader: '${kept['word']}'
          };
  }

  void forget() {
    _heard = null;
    if (_settings.containsKey(AppConstants.creatorReference)) {
      _settings.remove(AppConstants.creatorReference);
    }
  }

  Map<dynamic, dynamic>? get _kept {
    try {
      final Object? kept = jsonDecode(
          _settings.getString(AppConstants.creatorReference) ?? 'null');

      return kept is Map ? kept : null;
    } on FormatException {
      return null;
    }
  }
}
