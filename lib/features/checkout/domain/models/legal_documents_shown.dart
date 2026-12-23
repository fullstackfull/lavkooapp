import 'dart:convert';

import 'package:syriapharmacy/features/splash/domain/models/business_pages_model.dart';
import 'package:syriapharmacy/features/splash/domain/models/legal_text_shown.dart';

/// The legal documents the checkout actually puts in front of the customer (GCC-11, J-15).
///
/// The server keeps the record of what a customer agreed to -- `StorefrontLegalAcceptance` writes one receipt per order and per required
/// document, with the text's version, its hash, the locale it was served in and the market the order was sold in. It can only write that
/// receipt for a document the CLIENT says it showed, because a receipt for a text nobody was shown would be worse than none, and until this
/// list existed the app said nothing: the plumbing was complete on the server and no order ever carried a claim.
///
/// **This names PAGES, not document types.** The type (`terms`, `privacy`, `refund`) is the server's own vocabulary and the map between a
/// type and its page lives in the server's configuration. An app that sent types would be keeping a second copy of that map, and the copy
/// that drifts is always the client's -- a page renamed on the server would leave every installed build naming a type for a text it no
/// longer shows. So this sends the slug the checkout rendered and lets the server say what it means.
///
/// **One list, read twice.** `CheckoutConditionCheckBox` draws a link per document and this is what it draws them from, so the claim the
/// request carries cannot name a document the screen did not show, and a document added to the screen is in the claim without anybody
/// remembering to add it.
///
/// **And the VERSION of each, when the page says it (J-329).** A text can be republished between the screen and the order, so an answer that
/// names the type, the version, the storefront and the language of the text it shows ([BusinessPageModel.legalText]) is sent back as it came:
/// the server then records the text the customer read and not the one that replaced it. A server that names none is sent the names alone.
class LegalDocumentsShown {
  const LegalDocumentsShown._();

  /// Shown on every checkout. Both are linked unconditionally by the terms row, and a shop with no such page shows a link to nothing --
  /// which is a gap in the shop's own pages and not a reason to stop claiming what the screen displayed.
  static const List<String> alwaysShown = <String>[
    'terms-and-conditions',
    'privacy-policy',
  ];

  /// Shown only where the shop has published the page, which is how the terms row already decides whether to draw the link.
  static const List<String> shownWhenThePageExists = <String>[
    'refund-policy',
  ];

  /// The pages this checkout shows, in the order the terms row draws them.
  static List<String> of(List<BusinessPageModel>? pages) => <String>[
        ...alwaysShown,
        ...shownWhenThePageExists
            .where((String slug) => _published(slug, pages)),
      ];

  /// What every placement request carries, whichever way the order is paid, or null when the customer has not accepted: one string, because
  /// two of the four requests are a GET. It is the list of the texts as JSON when the pages name their versions, and the names of the pages
  /// with commas between when they do not. Null rather than an empty string, so an unaccepted checkout adds no parameter at all and the request
  /// is byte for byte the one this app sends today.
  static String? requestField(List<BusinessPageModel>? pages,
      {required bool accepted}) {
    if (!accepted) {
      return null;
    }

    final List<String> shown = of(pages);
    final List<LegalTextShown> versions = (pages ?? <BusinessPageModel>[])
        .where((BusinessPageModel page) => shown.contains(page.slug))
        .map((BusinessPageModel page) => page.legalText)
        .nonNulls
        .toList();

    if (versions.isNotEmpty) {
      return jsonEncode(versions);
    }

    return shown.isEmpty ? null : shown.join(',');
  }

  static bool _published(String slug, List<BusinessPageModel>? pages) =>
      (pages ?? const <BusinessPageModel>[])
          .any((BusinessPageModel page) => page.slug == slug);
}
