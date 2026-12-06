import 'package:flutter_test/flutter_test.dart';
import 'package:syriapharmacy/features/checkout/domain/models/legal_documents_shown.dart';
import 'package:syriapharmacy/features/splash/domain/models/business_pages_model.dart';

/// What the checkout claims it showed the customer, and why it claims a PAGE rather than a document type (GCC-11, J-15).
///
/// The server has been able to record what a customer agreed to for several rounds -- `StorefrontLegalAcceptance` writes one receipt per
/// order and per required document, carrying the text's version, its hash, the locale it was served in and the market the order was sold
/// in -- and it can only write that receipt for a document the client says it SHOWED, because a receipt for a text nobody was shown would
/// be worse than none. This app said nothing, so the plumbing was complete on the server and no order ever carried a claim.
///
/// The claim names the page slug the checkout rendered. The document TYPE (`terms`, `privacy`, `refund`) is the server's own vocabulary and
/// the map between type and page lives in the server's configuration; an app that sent types would be keeping a second copy of that map,
/// and the copy that drifts is always the client's. The backend reads either form and maps a slug through its own map
/// (`CheckoutLegalAcceptanceTest::test_the_page_the_checkout_rendered_is_recorded_as_the_type_it_stands_for`).
void main() {
  BusinessPageModel page(String slug) => BusinessPageModel(slug: slug);

  group('the documents a checkout shows', () {
    test('are the two it always links, for a shop with no other pages', () {
      expect(
        LegalDocumentsShown.of(<BusinessPageModel>[]),
        <String>['terms-and-conditions', 'privacy-policy'],
      );
    });

    test('include the refund policy once the shop has published that page', () {
      expect(
        LegalDocumentsShown.of(<BusinessPageModel>[page('refund-policy')]),
        <String>['terms-and-conditions', 'privacy-policy', 'refund-policy'],
      );
    });

    test('do not include a page the shop has not published', () {
      expect(
        LegalDocumentsShown.of(
            <BusinessPageModel>[page('about-us'), page('contact-us')]),
        <String>['terms-and-conditions', 'privacy-policy'],
      );
    });

    test(
        'are the same for a null page list as for an empty one, because a shop that answered nothing showed the links anyway',
        () {
      expect(LegalDocumentsShown.of(null),
          LegalDocumentsShown.of(<BusinessPageModel>[]));
    });

    test(
        'name no document type, because the type is the server\'s word for the page',
        () {
      final List<String> shown =
          LegalDocumentsShown.of(<BusinessPageModel>[page('refund-policy')]);

      expect(shown, isNot(contains('terms')));
      expect(shown, isNot(contains('privacy')));
      expect(shown, isNot(contains('refund')));
    });
  });

  group('what the placement request carries', () {
    test('is nothing at all until the customer accepts', () {
      expect(
        LegalDocumentsShown.requestField(
            <BusinessPageModel>[page('refund-policy')],
            accepted: false),
        isNull,
        reason:
            'an unticked box is not an acceptance, and a null adds no parameter to the request',
      );
    });

    test('is the pages it showed, comma separated, once the customer accepts',
        () {
      expect(
        LegalDocumentsShown.requestField(<BusinessPageModel>[], accepted: true),
        'terms-and-conditions,privacy-policy',
      );
    });

    test('grows with the pages the shop publishes', () {
      expect(
        LegalDocumentsShown.requestField(
            <BusinessPageModel>[page('refund-policy')],
            accepted: true),
        'terms-and-conditions,privacy-policy,refund-policy',
      );
    });

    test('is in the order the screen draws the links', () {
      final String? field = LegalDocumentsShown.requestField(
          <BusinessPageModel>[page('refund-policy')],
          accepted: true);

      expect(field!.split(','),
          LegalDocumentsShown.of(<BusinessPageModel>[page('refund-policy')]));
    });

    test(
        'never carries a blank entry a server would have to read as a document',
        () {
      final String field = LegalDocumentsShown.requestField(
          <BusinessPageModel>[page('refund-policy')],
          accepted: true)!;

      expect(field.split(','), everyElement(isNotEmpty));
      expect(field, isNot(contains(' ')));
    });
  });

  /// The lists are `static const`, so the screen and the request read the same two declarations rather than two copies of one rule. If a
  /// document is ever added to the screen without being added here, this is the test that notices it is not being claimed.
  group('the one list', () {
    test('is what both the screen and the request read', () {
      expect(LegalDocumentsShown.alwaysShown,
          <String>['terms-and-conditions', 'privacy-policy']);
      expect(LegalDocumentsShown.shownWhenThePageExists,
          <String>['refund-policy']);
    });

    test('holds every slug the request would carry and nothing else', () {
      final List<String> declared = <String>[
        ...LegalDocumentsShown.alwaysShown,
        ...LegalDocumentsShown.shownWhenThePageExists,
      ];

      expect(LegalDocumentsShown.of(<BusinessPageModel>[page('refund-policy')]),
          declared);
    });
  });
}
