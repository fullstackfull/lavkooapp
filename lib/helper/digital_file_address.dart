/// Where a digital file can be fetched from, and what fetching it has to carry (M1-09, J-09).
///
/// A digital product's file used to live in the public storage folder, so every answer that mentioned one carried a public address and
/// anybody with the link had the file. The platform can now keep those files off the public disk (`DIGITAL_FILES_PRIVATE`), and while it
/// does, the answer carries the authenticated route of the AREA THAT ASKED instead (`DigitalFileAddressService`). This app asks `api/v1`,
/// so it is answered a route of its own, behind `apiGuestCheck` -- and both download paths fetched it with nothing at all, so the moment
/// that switch is turned on a buyer who has paid for a digital product cannot download it.
///
/// `apiGuestCheck` takes either of two identities, which is why this answers both: a signed-in customer's bearer token, or a guest's
/// `guest_id`. A guest who checked out as a guest owns the order and has no token at all, so a fix that sent only the header would leave
/// exactly that buyer refused.
///
/// The second half of this is where neither may go. A download address is a string from an answer and the app fetches whatever it is given,
/// so the rule below is what keeps a bearer token, and the identifier of a guest's basket, out of a bucket's access log. It is the shape the
/// seller app already uses (`DigitalFileAddress` there, K-17), deliberately not a second rule of its own.
abstract final class DigitalFileAddress {
  /// The routes of this app's own area that stream a digital file to whoever holds an identity the shop accepts.
  ///
  /// One, because the customer area has one: `customer-api.orders.digital-file`. While the private mode is off the answer is a public
  /// storage address instead, and that one needs no identity and must not be given one.
  static const List<String> authenticatedRoutes = <String>[
    '/api/v1/customer/order/digital-product-download/',
  ];

  /// The query parameter `apiGuestCheck` reads a guest's identity from.
  static const String guestParameter = 'guest_id';

  /// The address to fetch, or null when the answer carries none.
  ///
  /// A file the platform cannot address answers `path: null` beside the status 404, and this app interpolates that path into a string --
  /// `'${model.digitalFileReadyFullUrl?.path}'` -- so the downloader was handed the four letters `null` as a URL and failed with a message
  /// about a malformed address.
  static String? of(String? answered) {
    final String address = (answered ?? '').trim();

    return address.isEmpty || address == 'null' ? null : address;
  }

  /// Whether [answered] is one of this app's own authenticated digital-file addresses: this host, this scheme, one of those paths.
  ///
  /// Everything else is a bucket, a CDN, a public storage address on the same host, a scheme the app was not built for, or another host
  /// altogether, and carries no identity of ours.
  static bool isOurAuthenticatedRoute(String? answered,
      {required String baseUrl}) {
    final String? address = of(answered);
    if (address == null) {
      return false;
    }

    final Uri? asked = Uri.tryParse(address);
    final Uri? own = Uri.tryParse(baseUrl);

    if (asked == null ||
        own == null ||
        !asked.hasAuthority ||
        asked.host != own.host ||
        asked.scheme != own.scheme) {
      return false;
    }

    return authenticatedRoutes.any(asked.path.startsWith);
  }

  /// The headers a fetch of [answered] must carry: the customer's bearer token, and only to one of our own authenticated routes.
  static Map<String, String> headersFor(
    String? answered, {
    required String baseUrl,
    required String? token,
  }) {
    if (token == null ||
        token.trim().isEmpty ||
        !isOurAuthenticatedRoute(answered, baseUrl: baseUrl)) {
      return const <String, String>{};
    }

    return <String, String>{'Authorization': 'Bearer ${token.trim()}'};
  }

  /// The address to fetch, with a guest's identity added where that is the only identity there is.
  ///
  /// Only to one of our own authenticated routes, only when there is no token to send instead, and only when the address does not already
  /// carry one -- so a signed-in customer's download is the address exactly as the server composed it, and a public address is never
  /// touched at all.
  static String? addressFor(
    String? answered, {
    required String baseUrl,
    required String? token,
    required String? guestId,
  }) {
    final String? address = of(answered);
    final String guest = (guestId ?? '').trim();

    if (address == null ||
        guest.isEmpty ||
        (token != null && token.trim().isNotEmpty) ||
        !isOurAuthenticatedRoute(address, baseUrl: baseUrl)) {
      return address;
    }

    final Uri asked = Uri.parse(address);

    return asked.queryParameters.containsKey(guestParameter)
        ? address
        : asked.replace(queryParameters: <String, String>{
            ...asked.queryParameters,
            guestParameter: guest,
          }).toString();
  }
}
