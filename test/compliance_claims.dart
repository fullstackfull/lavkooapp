/// The sentences that claim a country, a shop or the platform is legally compliant, certified, licensed or approved
/// by an authority, in the five languages of the platform.
///
/// They are the phrases of `tests/Support/ComplianceClaimScanner.php` in the server's repository, copied in the
/// spelling they are matched in: a phrase added there is added here. They read text and not meaning, and a phrase
/// that is denied just before it ("not legally compliant") is no claim.
library;

/// One spelling for what a reader sees as one letter.
const Map<String, String> _oneSpelling = {
  '٠': '0',
  '١': '1',
  '٢': '2',
  '٣': '3',
  '٤': '4',
  '٥': '5',
  '٦': '6',
  '٧': '7',
  '٨': '8',
  '٩': '9',
  '٪': '%',
  'أ': 'ا',
  'إ': 'ا',
  'آ': 'ا',
  'ٱ': 'ا',
  'ى': 'ي',
  'á': 'a',
  'é': 'e',
  'í': 'i',
  'ó': 'o',
  'ú': 'u',
  'ü': 'u',
  'ñ': 'n',
  '\u0958': 'क',
  '\u095B': 'ज',
  '\u095E': 'फ',
  '\u093C': '',
  '\u09DF': 'য\u09BC',
  '\u09DC': 'ড\u09BC',
  '\u09DD': 'ঢ\u09BC',
  '\u200C': '',
  '\u200D': '',
};

/// The name of a claim and the patterns, over normalised text, that make it.
const Map<String, List<String>> _claims = {
  r'legally compliant': [
    r'\blegal(?:ly)?\s+complian(?:t|ce)\b',
    r'\bcomplian(?:t|ce)\s+(?:legally|by\s+law)\b',
  ],
  r'fully compliant': [
    r'\b(?:fully|totally|completely|entirely|wholly)\s+complian(?:t|ce)\b',
    r'\b(?:in\s+)?(?:full|total|complete)\s+complian(?:t|ce)\b',
  ],
  r'100% compliant': [
    r'\b100\s*(?:%|percent|per\s+cent)\s+(?:legal(?:ly)?\s+)?(?:complian(?:t|ce)|legal|lawful)\b',
    r'\bcomplian(?:t|ce)\s+(?:at|by)\s+100\s*(?:%|percent)',
  ],
  r'compliant with the law': [
    r'\bcompl(?:iant|iance|y|ies|ied|ying)\s+with\s+(?:(?:the|all|any|local|national|applicable|relevant|saudi|gcc|uae|kuwaiti|qatari|bahraini|omani|emirati)\s+)*(?:laws?|legal|legislation|regulations?|regulatory|vat|tax|taxes|gdpr|pdpl|zatca|data\s+protection|privacy|consumer\s+protection|sharia)\b',
  ],
  r'compliant': [
    r'\bcompliant\b',
  ],
  r'certified': [
    r'\bcertified\b',
    r'\bcertifies\b',
  ],
  r'approved by the authority': [
    r'\b(?:approved|registered|regulated|licen[cs]ed|accredited|authori[sz]ed|recogni[sz]ed|endorsed|supervised)\s+by\s+(?:\p{L}+\s+){0,4}?(?:authorit(?:y|ies)|government|ministry|ministries|regulators?|regulatory\s+bod(?:y|ies)|state)\b',
  ],
  r'fully licensed': [
    r'\b(?:fully|officially|legally|duly)\s+(?:licen[cs]ed|registered|accredited|authori[sz]ed)\b',
  ],
  r'in accordance with the law': [
    r'\bin\s+(?:full\s+)?(?:accordance|conformity|line|compliance)\s+with\s+(?:\p{L}+\s+){0,4}?(?:laws?|legislation|regulations)\b',
    r'\b(?:according\s+to|subject\s+to)\s+(?:\p{L}+\s+){0,3}?laws?\b',
  ],
  r'government approved': [
    r'\b(?:government|authority|authorities|regulator|ministry|state)\s+(?:approved|certified|endorsed|verified)\b',
  ],
  r'guaranteed legal': [
    r'\bguarantee[sd]?\s+(?:(?:full|legal|regulatory)\s+)*(?:legal(?:ly)?|lawful|complian(?:t|ce)|legality)\b',
    r'\blegally\s+guaranteed\b',
    r'\bguaranteed\s+by\s+law\b',
  ],
  r'legally approved': [
    r'\blegally\s+(?:approved|certified|cleared|verified|endorsed|authori[sz]ed)\b',
    r'\b(?:fully|completely|totally)\s+(?:legal|lawful)\b',
  ],
  r'ممتثل': [
    r'(?<!\p{L})ممتثل[ةهاونيم]*(?!\p{L})',
  ],
  r'متوافق مع القانون': [
    r'(?<!\p{L})(?:متوافق|ممتثل|مطابق|ملتزم)[ةهاونيم]*\s+(?:مع\s+|ل|ب)?(?:ال|ل)?(?:قانون|قوانين|انظمه|انظمة|نظام|لوائح|تشريع|ضريب|ضرائب)',
  ],
  r'متوافق قانونيا': [
    r'(?<!\p{L})(?:متوافق|ممتثل)[ةهاونيم]*\s+قانوني[اةه]?(?!\p{L})',
    r'(?<!\p{L})قانوني[اةه]?\s+(?:متوافق|ممتثل|ملتزم)',
    r'(?<!\p{L})(?:ال)?امتثال\s+(?:ال)?قانوني',
  ],
  r'متوافق بالكامل': [
    r'(?<!\p{L})(?:متوافق|ممتثل)[ةهاونيم]*\s+(?:بالكامل|كليا|تماما|بشكل\s+كامل|بنسبه\s+100)',
    r'100\s*%\s*(?:متوافق|ممتثل|قانوني)',
    r'(?<!\p{L})(?:ال)?امتثال\s+(?:(?:ال)?قانوني[ةه]?\s+)?(?:ال)?(?:كامل|تام)',
  ],
  r'معتمد قانونيا': [
    r'(?<!\p{L})(?:معتمد|مصدق|موثق)[ةهاونيم]*\s+قانوني[اةه]?(?!\p{L})',
    r'(?<!\p{L})قانوني[اةه]?\s+(?:بالكامل|كليا|تماما)',
  ],
  r'معتمد من الجهات': [
    r'(?<!\p{L})(?:و)?(?:معتمد|مصدق|مرخص|موثق|مسجل)[ةهاونيم]*\s+(?:و?(?:معتمد|مصدق|مرخص|موثق|مسجل)[ةهاونيم]*\s+)?(?:من(?:\s+(?:قبل|جانب))?|لدي|بواسطه|بواسطة|عن\s+طريق)\s+(?:ال)?(?:جهات|جهه|جهة|سلطه|سلطة|سلطات|حكومه|حكومة|حكومي|حكوميه|وزاره|وزارة|هيئه|هيئة|دوله|دولة)',
    r'(?<!\p{L})(?:معتمد|مصدق|مرخص)[ةهاونيم]*\s+(?:حكومي|رسمي)[اةه]?(?!\p{L})',
  ],
  r'فواتير متوافقة': [
    r'(?<!\p{L})(?:ال)?فواتير\s+(?:\p{L}+\s+){0,2}?و?متوافق[ةه]',
  ],
  r'مرخص بالكامل': [
    r'(?<!\p{L})(?:ال)?(?:مرخص|مسجل)[ةهاونيم]*\s+(?:بالكامل|كليا|قانوني[اةه]?|رسمي[اةه]?|بشكل\s+(?:كامل|رسمي|قانوني))(?!\p{L})',
  ],
  r'وفقا للقانون': [
    r'(?<!\p{L})و?(?:وفقا?|طبقا|بموجب|بمقتضي|حسب)\s+(?:ل|لل)?(?:ال)?(?:قانون|قوانين|تشريع)[\p{L}]*(?!\s+حقوق)',
  ],
  r'مضمون قانونيا': [
    r'(?<!\p{L})مضمون[ةه]?ا?\s+قانوني',
    r'(?<!\p{L})(?:نضمن|يضمن|تضمن|ضمان)\s+(?:لك\s+|لكم\s+)?(?:ال)?(?:امتثال|توافق|التزام)',
  ],
  r'conforme a la ley': [
    r'\b(?:conformes?|acordes?|de\s+(?:acuerdo|conformidad))\s+(?:con|a|al)\s+(?:\p{L}+\s+){0,3}?(?:ley(?:es)?|legislacion|normativas?|regulacion(?:es)?|reglamentos?|normas\s+(?:legales|fiscales)|obligaciones\s+(?:legales|fiscales))\b',
    r'\bcumpl(?:e|en|es|ir|imos|iendo)\s+(?:\p{L}+\s+)?(?:con\s+)?(?:la|las|el|los|sus|tus)\s+(?:\p{L}+\s+){0,2}?(?:ley(?:es)?|legislacion|normativas?|regulacion(?:es)?|reglamentos?|normas\s+(?:legales|fiscales)|obligaciones\s+(?:legales|fiscales))\b',
  ],
  r'legalmente conforme': [
    r'\b(?:legal|fiscal)mente\s+(?:conformes?|aprobad[oa]s?|autorizad[oa]s?|certificad[oa]s?|validad[oa]s?)\b',
    r'\bcumplimiento\s+(?:legal|fiscal|normativo|tributario|de\s+la\s+ley)\b',
  ],
  r'totalmente autorizado': [
    r'\b(?:totalmente|plenamente|completamente|oficialmente|debidamente)\s+(?:conformes?|autorizad[oa]s?|licenciad[oa]s?|registrad[oa]s?|acreditad[oa]s?|certificad[oa]s?|legal(?:es)?)\b',
    r'\b100\s*%\s+(?:legal(?:es)?|conformes?)\b',
  ],
  r'aprobado por la autoridad': [
    r'\b(?:aprobad|autorizad|registrad|regulad|certificad|acreditad|avalad|homologad)[oa]s?\s+(?:y\s+\p{L}+\s+)?por\s+(?:\p{L}+\s+){0,3}?(?:autoridad(?:es)?|gobierno|ministerios?|reguladore?s?|organismos?\s+regulador(?:es)?|estado)\b',
  ],
  r'garantía legal': [
    r'\b(?:garantizamos|garantiza|garantizad[oa])\s+(?:\p{L}+\s+){0,3}?(?:legalidad|cumplimiento|legalmente|por\s+(?:la\s+)?ley)\b',
  ],
  r'कानून का अनुपालन': [
    r'(?<![\p{L}\p{M}])(?:कानूनी\s+रूप\s+से|कानूनन|विधिक\s+रूप\s+से)\s+(?:पूरी\s+तरह\s+)?(?:अनुपालन|अनुपालक|अनुरूप|मान्य|वैध|पंजीकृत|(?:अनुमोदित|स्वीकृत|प्रमाणित|मान्यता\s+प्राप्त|पंजीकृत|लाइसेंस\s*प्राप्त|विनियमित))[\p{L}\p{M}]*(?![\p{L}\p{M}])(?!\s+(?:[\p{L}\p{M}]+\s+){0,3}(?:नहीं|नही|मत)(?![\p{L}\p{M}]))',
    r'(?<![\p{L}\p{M}])(?:कानून|कानूनों|नियमों|विनियमों|कर)\s+(?:(?:का|के|की)\s+)?(?:पूर्ण\s+|पूरी\s+तरह\s+(?:से\s+)?)?(?:अनुपालन|पालन|अनुपालक)[\p{L}\p{M}]*(?![\p{L}\p{M}])(?!\s+(?:[\p{L}\p{M}]+\s+){0,3}(?:नहीं|नही|मत)(?![\p{L}\p{M}]))',
    r'(?<![\p{L}\p{M}])कानून(?:ों)?\s+के\s+(?:अनुसार|अनुरूप|मुताबिक|तहत)(?![\p{L}\p{M}])(?!\s+(?:[\p{L}\p{M}]+\s+){0,3}(?:नहीं|नही|मत)(?![\p{L}\p{M}]))',
    r'(?<![\p{L}\p{M}])कानूनी\s+अनुपालन(?![\p{L}\p{M}])(?!\s+(?:[\p{L}\p{M}]+\s+){0,3}(?:नहीं|नही|मत)(?![\p{L}\p{M}]))',
    r'(?<![\p{L}\p{M}])(?:अनुपालनशील|अनुपालक)(?![\p{L}\p{M}])(?!\s+(?:[\p{L}\p{M}]+\s+){0,3}(?:नहीं|नही|मत)(?![\p{L}\p{M}]))',
    r'(?<![\p{L}\p{M}])अनुपालन\s+(?:बिलिंग|में\s+(?:है|हैं|बने))(?![\p{L}\p{M}])(?!\s+(?:[\p{L}\p{M}]+\s+){0,3}(?:नहीं|नही|मत)(?![\p{L}\p{M}]))',
  ],
  r'पूरी तरह लाइसेंस प्राप्त': [
    r'(?<![\p{L}\p{M}])(?:पूरी\s+तरह(?:\s+से)?|पूर्णतः|आधिकारिक\s+(?:रूप\s+से|तौर\s+पर))\s+(?:(?:अनुमोदित|स्वीकृत|प्रमाणित|मान्यता\s+प्राप्त|पंजीकृत|लाइसेंस\s*प्राप्त|विनियमित)|लाइसेंस|कानूनी|वैध|अनुपालनशील|अनुपालन)(?![\p{L}\p{M}])(?!\s+(?:[\p{L}\p{M}]+\s+){0,3}(?:नहीं|नही|मत)(?![\p{L}\p{M}]))',
  ],
  r'सरकार द्वारा अनुमोदित': [
    r'(?<![\p{L}\p{M}])(?:सरकार|सरकारी|मंत्रालय|प्राधिकरण|प्राधिकारी|नियामक|अधिकारियों|अधिकारी)\s+(?:द्वारा|से)\s+(?:[\p{L}\p{M}]+\s+){0,2}?(?:अनुमोदित|स्वीकृत|प्रमाणित|मान्यता\s+प्राप्त|पंजीकृत|लाइसेंस\s*प्राप्त|विनियमित)(?![\p{L}\p{M}])(?!\s+(?:[\p{L}\p{M}]+\s+){0,3}(?:नहीं|नही|मत)(?![\p{L}\p{M}]))',
  ],
  r'कानूनी गारंटी': [
    r'(?<![\p{L}\p{M}])(?:कानूनी\s+(?:रूप\s+से\s+)?गारंटी|(?:अनुपालन|वैधता)\s+की\s+गारंटी)(?![\p{L}\p{M}])(?!\s+(?:[\p{L}\p{M}]+\s+){0,3}(?:नहीं|नही|मत)(?![\p{L}\p{M}]))',
  ],
  r'আইন মেনে চলে': [
    r'(?<![\p{L}\p{M}])(?:আইনিভাবে|আইনগতভাবে|আইনত)\s+(?:সম্পূর্ণ\s+)?(?:মেনে\s+চল|সম্মত|অনুগত|বৈধ|(?:অনুমোদিত|স্বীকৃত|প্রত্যয়িত|নিবন্ধিত|লাইসেন্সপ্রাপ্ত|লাইসেন্স\s+প্রাপ্ত|নিয়ন্ত্রিত))[\p{L}\p{M}]*(?![\p{L}\p{M}])(?!\s+(?:[\p{L}\p{M}]+\s+){0,3}(?:নয়|না|নেই|নহে)(?![\p{L}\p{M}]))',
    r'(?<![\p{L}\p{M}])(?:আইন|আইনের|আইনকানুন|নিয়মকানুন|বিধিমালা|কর|ট্যাক্স|ভ্যাট)\s+(?:সম্পূর্ণ(?:ভাবে)?\s+)?(?:মেনে\s+চল|প্রতিপালন|অনুগত|সম্মত)[\p{L}\p{M}]*(?![\p{L}\p{M}])(?!\s+(?:[\p{L}\p{M}]+\s+){0,3}(?:নয়|না|নেই|নহে)(?![\p{L}\p{M}]))',
    r'(?<![\p{L}\p{M}])(?:আইন|আইনের)\s+(?:অনুযায়ী|অনুসারে|মোতাবেক)(?![\p{L}\p{M}])(?!\s+(?:[\p{L}\p{M}]+\s+){0,3}(?:নয়|না|নেই|নহে)(?![\p{L}\p{M}]))',
    r'(?<![\p{L}\p{M}])(?:আইনি|আইনগত)\s+(?:সম্মতি|প্রতিপালন|আনুগত্য)(?![\p{L}\p{M}])(?!\s+(?:[\p{L}\p{M}]+\s+){0,3}(?:নয়|না|নেই|নহে)(?![\p{L}\p{M}]))',
    r'(?<![\p{L}\p{M}])সঙ্গতিপূর্ণ\s+বিলিং',
  ],
  r'সম্পূর্ণ লাইসেন্সপ্রাপ্ত': [
    r'(?<![\p{L}\p{M}])(?:সম্পূর্ণ(?:ভাবে|রূপে)?|পুরোপুরি|আনুষ্ঠানিকভাবে|সরকারিভাবে)\s+(?:(?:অনুমোদিত|স্বীকৃত|প্রত্যয়িত|নিবন্ধিত|লাইসেন্সপ্রাপ্ত|লাইসেন্স\s+প্রাপ্ত|নিয়ন্ত্রিত)|বৈধ|আইনি|আইনসম্মত|অনুগত)(?![\p{L}\p{M}])(?!\s+(?:[\p{L}\p{M}]+\s+){0,3}(?:নয়|না|নেই|নহে)(?![\p{L}\p{M}]))',
  ],
  r'সরকার কর্তৃক অনুমোদিত': [
    r'(?<![\p{L}\p{M}])(?:সরকার|সরকারি|মন্ত্রণালয়|কর্তৃপক্ষ|নিয়ন্ত্রক)(?:ের|এর)?\s+(?:কর্তৃক|দ্বারা)\s+(?:[\p{L}\p{M}]+\s+){0,2}?(?:অনুমোদিত|স্বীকৃত|প্রত্যয়িত|নিবন্ধিত|লাইসেন্সপ্রাপ্ত|লাইসেন্স\s+প্রাপ্ত|নিয়ন্ত্রিত)(?![\p{L}\p{M}])(?!\s+(?:[\p{L}\p{M}]+\s+){0,3}(?:নয়|না|নেই|নহে)(?![\p{L}\p{M}]))',
  ],
  r'আইনি নিশ্চয়তা': [
    r'(?<![\p{L}\p{M}])আইনি\s+(?:নিশ্চয়তা|গ্যারান্টি)(?![\p{L}\p{M}])(?!\s+(?:[\p{L}\p{M}]+\s+){0,3}(?:নয়|না|নেই|নহে)(?![\p{L}\p{M}]))',
  ],
};

final RegExp _denied = RegExp(
  r'(?<!\p{L})(?:و|ف)?(?:not|non|no|never|nor|without|cannot|nunca|sin|(?:isn|aren|wasn|weren|can|won)\s+t|غير|لا|ليس|ليست|لم|لن|بدون|دون|عدم)\s+(?:(?:yet|been|be|being|is|are|was|were|a|an|the|currently|really|necessarily|always|legally|fully|officially|automatically|es|esta|estan|son|se|todavia|aun|يتم|تتم|بعد|كان|كانت|يكون|تكون)\s+){0,3}$',
  unicode: true,
);

final Map<String, List<RegExp>> _patterns = {
  for (final claim in _claims.entries)
    claim.key: [
      for (final pattern in claim.value) RegExp(pattern, unicode: true),
    ],
};

/// The names of the claims [text] makes, none of them denied just before it. A key is text too: a missing translation
/// is shown as its key.
List<String> claimsOfComplianceIn(String text) {
  final String normalised = _normalise(text);

  return [
    for (final claim in _patterns.entries)
      if (claim.value.any(
        (pattern) => pattern.allMatches(normalised).any(
              (match) =>
                  !_denied.hasMatch(normalised.substring(0, match.start)),
            ),
      ))
        claim.key,
  ];
}

String _normalise(String text) {
  String read = text
      .replaceAllMapped(RegExp('([a-z0-9])(?=[A-Z])'), (at) => '${at[1]} ')
      .toLowerCase();
  _oneSpelling.forEach((from, to) => read = read.replaceAll(from, to));

  return read
      .replaceAll(RegExp('[\u064B-\u065F\u0670\u0640]+'), '')
      .replaceAll(RegExp(r'[^\p{L}\p{M}\p{N}%]+', unicode: true), ' ')
      .trim();
}
