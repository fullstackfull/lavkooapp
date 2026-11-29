import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:syriapharmacy/helper/digital_file_address.dart';
import 'package:syriapharmacy/utill/app_constants.dart';

/// Fetching a digital file the platform keeps off the public disk (M1-09).
///
/// While `DIGITAL_FILES_PRIVATE` is off the platform answers a public storage address, which is what this app has always been given and
/// what it has always fetched with no identity at all. While it is on the platform answers the authenticated route of the area that asked,
/// and this app asks `api/v1`, so it is answered a route of its own behind `apiGuestCheck` -- and BOTH of this app's download paths fetched
/// it carrying nothing, so the moment that switch is turned on a buyer who had paid could not download their file.
///
/// `apiGuestCheck` accepts either of two identities and this covers both, because a guest who checked out as a guest owns the order and has
/// no token at all: a fix that sent only the header would leave exactly that buyer refused.
///
/// The second half of this is where neither identity may go. A download address is a string from an answer and the app fetches whatever it
/// is given, so the rules below are what keep a bearer token, and the identifier of a guest's basket, out of a bucket's access log.
///
/// **No client is built here**: this is the rule and two source scans. A test of this app that built a real `HttpClient` would be pointed
/// at `https://lavkoo.com`, which is production.
void main() {
  const String token = 'customer-session-token';
  const String guest = '90210';
  const String own = AppConstants.baseUrl;
  const String ourFile =
      '$own/api/v1/customer/order/digital-product-download/12/manual.pdf';
  const String publicFile =
      '$own/storage/app/public/digital-product/manual.pdf';

  Map<String, String> headersFor(String? address,
          {String baseUrl = own, String? credential = token}) =>
      DigitalFileAddress.headersFor(address,
          baseUrl: baseUrl, token: credential);

  String? addressFor(String? address,
          {String baseUrl = own,
          String? credential,
          String? guestId = guest}) =>
      DigitalFileAddress.addressFor(address,
          baseUrl: baseUrl, token: credential, guestId: guestId);

  group('whether there is an address at all', () {
    test(
        'an answer that carries none is no address, and the word null least of all',
        () {
      expect(DigitalFileAddress.of(null), isNull);
      expect(DigitalFileAddress.of(''), isNull);
      expect(DigitalFileAddress.of('   '), isNull);
      expect(DigitalFileAddress.of('null'), isNull,
          reason:
              'a file the platform cannot address answers path: null, and this app interpolates that path into a string');
    });

    test('an address is itself, without the spaces around it', () {
      expect(DigitalFileAddress.of(ourFile), ourFile);
      expect(DigitalFileAddress.of('  $ourFile  '), ourFile);
    });
  });

  group('where the credential goes', () {
    test('to this app\'s own authenticated digital-file route', () {
      for (final String route in DigitalFileAddress.authenticatedRoutes) {
        expect(headersFor('$own${route}12/file.pdf'),
            <String, String>{'Authorization': 'Bearer $token'},
            reason: route);
      }
    });

    test('and to nowhere else at all', () {
      final Map<String, String> elsewhere = <String, String>{
        'the public storage folder on our own host': publicFile,
        'a bucket':
            'https://files.example-cdn.com/api/v1/customer/order/digital-product-download/12/manual.pdf',
        'our own host over plain http':
            ourFile.replaceFirst('https://', 'http://'),
        'another route of our own API': '$own/api/v1/customer/order/list',
        'a seller route this app does not hold':
            '$own/api/v3/seller/orders/digital-file/12/manual.pdf',
        'a relative path with no host':
            '/api/v1/customer/order/digital-product-download/12/manual.pdf',
        'a path that merely contains ours':
            '$own/redirect?to=/api/v1/customer/order/digital-product-download/12',
      };

      elsewhere.forEach((String what, String address) {
        expect(headersFor(address), isEmpty, reason: what);
      });
    });

    test(
        'nothing is sent when there is no credential to send, and an empty one is no credential',
        () {
      expect(headersFor(ourFile, credential: null), isEmpty);
      expect(headersFor(ourFile, credential: ''), isEmpty);
      expect(headersFor(ourFile, credential: '   '), isEmpty,
          reason:
              '`Bearer ` with nothing after it is a header that claims there is a credential');
    });

    test('and nothing is sent for an address that is no address', () {
      expect(headersFor(null), isEmpty);
      expect(headersFor('null'), isEmpty);
    });
  });

  group('the guest, who has no token', () {
    test('a guest\'s basket identity is added to our own authenticated route',
        () {
      expect(addressFor(ourFile), '$ourFile?guest_id=$guest');
    });

    test(
        'and to nothing else: not to a public address, not to a bucket, not to another host',
        () {
      expect(addressFor(publicFile), publicFile);
      expect(
          addressFor(
              'https://files.example-cdn.com/api/v1/customer/order/digital-product-download/12/manual.pdf'),
          'https://files.example-cdn.com/api/v1/customer/order/digital-product-download/12/manual.pdf');
    });

    test('a signed-in customer\'s address is exactly what the server composed',
        () {
      expect(addressFor(ourFile, credential: token), ourFile,
          reason:
              'the token is the identity, so the basket identifier has no business in the URL as well');
    });

    test('an address that already carries one is left alone', () {
      expect(addressFor('$ourFile?guest_id=11'), '$ourFile?guest_id=11');
    });

    test(
        'no guest and no token leaves the address as it is, rather than sending an empty identity',
        () {
      expect(addressFor(ourFile, guestId: null), ourFile);
      expect(addressFor(ourFile, guestId: '  '), ourFile);
    });

    test('an answer carrying no address stays no address', () {
      expect(addressFor(null), isNull);
      expect(addressFor('null'), isNull);
    });
  });

  group('by reading the source', () {
    /// The source with its `//` comments stripped and every run of whitespace flattened to one space, so an assertion does not depend on
    /// where `dart format` happens to wrap.
    String codeOf(String path) => File(path)
        .readAsStringSync()
        .replaceAll(RegExp(r'//[^\n]*'), '')
        .replaceAll(RegExp(r'\s+'), ' ');

    test('the iOS fetch sets the headers on the request it opens', () {
      final String repository = codeOf(
          'lib/features/order_details/domain/repositories/order_details_repository.dart');

      expect(repository, contains('DigitalFileAddress.headersFor('));
      expect(repository, contains('DigitalFileAddress.addressFor('));
      expect(repository, contains('headers.forEach(request.headers.set)'));
      // What it used to do: open the request and close it without touching its headers.
      expect(
          repository,
          isNot(contains(
              'client.getUrl(Uri.parse(url!)).then( (HttpClientRequest request) { return request.close(); }, )')),
          reason: 'the fetch that carried nothing');
    });

    test('the queued Android download is given the same headers', () {
      final String controller = codeOf(
          'lib/features/order_details/controllers/order_details_controller.dart');

      expect(
          controller,
          contains(
              'FlutterDownloader.enqueue( url: _addressOfADownload(url),'));
      expect(controller, contains('headers: _headersOfADownload(url),'));
      expect(controller, contains('DigitalFileAddress.headersFor(url,'));
      // What it used to do: queue the bare url with no headers argument at all.
      expect(
          controller, isNot(contains('FlutterDownloader.enqueue( url: url,')),
          reason: 'the download that carried nothing');
    });

    test('neither path writes a rule of its own', () {
      for (final String path in <String>[
        'lib/features/order_details/domain/repositories/order_details_repository.dart',
        'lib/features/order_details/controllers/order_details_controller.dart',
      ]) {
        expect(codeOf(path), isNot(contains("'Authorization': 'Bearer")),
            reason:
                'a second copy of the rule is a second place a credential can go somewhere it should not');
      }
    });
  });
}
