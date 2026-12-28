import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'compliance_claims.dart';

const List<String> _claims = [
  'The market is legally compliant',
  'Set the expiry date to stay tax compliant.',
  'We are a fully licensed platform operating in accordance with Syrian laws',
  'Registered and approved by the Ministry of Health',
  'متوافق مع القانون',
  'منصة مرخصة رسمياً',
  'نعمل وفقاً للقوانين النافذة',
  'مسجّلة ومعتمدة لدى وزارة الصحة',
  'La tienda cumple con la normativa de Kuwait',
  'Aprobado por el Ministerio de Salud',
  'यह स्टोर कानूनी रूप से अनुपालनशील है',
  'स्वास्थ्य मंत्रालय द्वारा अनुमोदित',
  'এই দোকান আইন মেনে চলে',
  'স্বাস্থ্য মন্ত্রণালয় কর্তৃক অনুমোদিত',
  'legally_compliant',
  'fullyCompliant',
];

const List<String> _noClaims = [
  'This storefront is not open for checkout yet.',
  'The legal documents are not approved',
  'It is not legally compliant',
  'Add your TIN, upload the certificate and set its expiry date.',
  'Approved products',
  'هذا المتجر غير متاح للشراء حتى الآن.',
  'غير متوافق مع القانون',
  'أضف رقمك الضريبي وارفع الشهادة وحدد تاريخ انتهائها.',
  'La tienda no cumple con la normativa',
  'यह स्टोर कानूनी रूप से अनुपालनशील नहीं है',
  'এই দোকান আইন মেনে চলে না',
];

/// The old brand by its names, and the countries it traded in or its texts were written for, none of them one of the six
/// this platform sells in. A text that names one speaks for another company or under another country's law.
final RegExp _oldBrand = RegExp(
  r'6\s?valley|6ভ্যালি|6valle|6\s?فالي|e-?food|pharmacy\s?ksa|pharmacy\s?syria',
  caseSensitive: false,
  unicode: true,
);

final RegExp _outsideCountry = RegExp(
  r'syria|siria|damascus|aleppo|egypt|jordan|lebanon|lebanese|iraq|turkey|turkish|bangladesh|\+963|'
  r'سوري|دمشق|حلب|مصر(?!ف)|الأردن|أردني|لبنان|العراق|عراقي|تركي(?!ز|ب)|بنغلاديش|सीरिया|সিরিয়া|বাংলাদেশ',
  caseSensitive: false,
  unicode: true,
);

/// The name of a country or a language, alone, is a choice in a list and says nothing about who sells.
bool _speaksForTheOldBrand(String text) =>
    _oldBrand.hasMatch(text) ||
    (_outsideCountry.hasMatch(text) && text.trim().contains(RegExp(r'\s')));

/// The name of a money, two words under the key of its code, is a choice in a list as well: the shop sells in markets of these countries.
bool _namesAMoney(String key, String text) =>
    RegExp(r'^currency_[a-z]{3}$').hasMatch(key) &&
    text.trim().split(RegExp(r'\s+')).length <= 2 &&
    !_oldBrand.hasMatch(text);

/// What the app says about itself: the platform approves nothing in law, and the texts of a market (terms, privacy, who
/// sells) come from the server, one approved version for one country, never from the build.
void main() {
  final List<MapEntry<String, MapEntry<String, dynamic>>> texts = [
    for (final file
        in Directory('assets/language').listSync().whereType<File>())
      if (file.path.endsWith('.json'))
        for (final text
            in (json.decode(file.readAsStringSync()) as Map<String, dynamic>)
                .entries)
          MapEntry(file.path, text),
  ];

  /// What a screen can say without a language file: the lines of the code that are neither a comment nor an import.
  final List<String> code = [
    for (final file
        in Directory('lib').listSync(recursive: true).whereType<File>())
      if (file.path.endsWith('.dart'))
        for (final line in file.readAsLinesSync())
          if ((line.contains("'") || line.contains('"')) &&
              !RegExp(r'^\s*(//|import |export |part )').hasMatch(line))
            '${file.path}: ${line.trim()}',
  ];

  test('a sentence that claims compliance is seen in every language', () {
    for (final sentence in _claims) {
      expect(claimsOfComplianceIn(sentence), isNotEmpty, reason: sentence);
    }
  });

  test('a refusal, a denial and an instruction claim nothing', () {
    for (final sentence in _noClaims) {
      expect(claimsOfComplianceIn(sentence), isEmpty, reason: sentence);
      expect(_speaksForTheOldBrand(sentence), isFalse, reason: sentence);
    }
  });

  test('a text of the old brand is seen, and the name of a country is not', () {
    for (final sentence in [
      'Join the largest beauty and pharmacy platform in Syria',
      'Syrian courts in Damascus have exclusive jurisdiction',
      'الهاتف: +963 11 000',
      'وفقاً للقوانين السورية النافذة',
      'Welcome to eFood',
      '6valley में आपका स्वागत है',
    ]) {
      expect(_speaksForTheOldBrand(sentence), isTrue, reason: sentence);
    }
    for (final sentence in [
      'Egypt',
      'التركية',
      'مصر',
      'تركيز الدواء (ملغم/مل)',
      'رسوم المصرف الإضافية',
    ]) {
      expect(_speaksForTheOldBrand(sentence), isFalse, reason: sentence);
    }
  });

  test('the name of a money is told from a sentence, wherever that stands', () {
    expect(_namesAMoney('currency_syp', 'Syrian Pound'), isTrue);
    expect(_namesAMoney('currency_egp', 'جنيه مصري'), isTrue);
    expect(_namesAMoney('currency_syp', 'Paid in Syrian Pounds'), isFalse);
    expect(_namesAMoney('currency_syp', 'eFood Pound'), isFalse);
    expect(_namesAMoney('about_us', 'Syrian Pound'), isFalse);
  });

  test('no text of a language file claims compliance', () {
    expect(texts, hasLength(greaterThan(5000)));

    final List<String> claims = [
      for (final MapEntry(key: file, value: text) in texts)
        if (claimsOfComplianceIn('${text.key} . ${text.value}').isNotEmpty)
          '$file ${text.key}: ${text.value}',
    ];

    expect(claims, isEmpty, reason: claims.join('\n'));
  });

  test('no text of a language file speaks for the old brand', () {
    final List<String> found = [
      for (final MapEntry(key: file, value: text) in texts)
        if ((_speaksForTheOldBrand('${text.value}') &&
                !_namesAMoney(text.key, '${text.value}')) ||
            RegExp('^syria', caseSensitive: false).hasMatch(text.key))
          '$file ${text.key}: ${text.value}',
    ];

    expect(found, isEmpty, reason: found.join('\n'));
  });

  test('no line of the code claims compliance or speaks for the old brand', () {
    expect(code, hasLength(greaterThan(5000)));

    // A sentence and an address are read; one word alone is an identifier (a package, the id of a notification
    // channel) that keeps the name it was published under.
    final RegExp literal = RegExp('\'([^\']*)\'|"([^"]*)"');
    bool saysIt(String line) => literal
        .allMatches(line)
        .map((quoted) => quoted[1] ?? quoted[2] ?? '')
        .where((said) => said.contains(RegExp(r'\s|://')))
        .any((said) =>
            _oldBrand.hasMatch(said) || _outsideCountry.hasMatch(said));

    final List<String> found = [
      for (final line in code)
        if (saysIt(line) || claimsOfComplianceIn(line).isNotEmpty) line,
    ];

    expect(found, isEmpty, reason: found.join('\n'));
  });
}
