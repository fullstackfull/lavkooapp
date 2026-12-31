import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:syriapharmacy/data/datasource/remote/dio/dio_client.dart';
import 'package:syriapharmacy/di_container.dart';
import 'package:syriapharmacy/utill/app_constants.dart';

/// The app's half of the shop's analytics.
///
/// The server records everything it can see for itself, and in the app that is much less than on
/// the web: a shopper who taps a banner and lands on a product screen makes one call for that
/// product and none that says a banner sent them there. So the merchant comparing two banners had
/// numbers for the web half of their audience and nothing for the half on a phone.
///
/// Deliberately small. It reports a name and an id — never a price, never who the shopper is — and
/// the shop refuses anything else anyway. Every path swallows its own failures: measuring a tap
/// must never be the reason the tap does not open.
class AnalyticsReporter {
  const AnalyticsReporter._();

  /// Events waiting to travel together.
  ///
  /// Impressions arrive in bursts — a shopper scrolls and five sections come into view within a
  /// second — and five requests to say so would cost more than the measurement is worth on a phone
  /// connection. A tap is different and leaves immediately: it precedes navigation.
  static final List<Map<String, dynamic>> _queue = [];
  static Timer? _timer;

  /// Section entities already reported this session, so scrolling back up counts nothing.
  static final Set<String> _seenSections = {};

  /// A banner was taken. [bannerId] is the row in Banner Setup, which is what the merchant's
  /// report is keyed on; a card typed straight into the theme builder has no such row and is not
  /// reported rather than being counted against a banner it did not come from.
  static void bannerClicked(int? bannerId) {
    if (bannerId == null || bannerId <= 0) return;

    _queue.add({'name': 'banner_clicked', 'entity_type': 'banner', 'entity_id': '$bannerId'});
    _takeTheTap();
    _flush();
  }

  /// How long after a tap on a section what opens is still what was tapped.
  static const Duration _tapLasts = Duration(seconds: 3);

  /// How many products the app remembers the section of.
  static const int _remembered = 50;

  static ({String section, String? experiment, DateTime at})? _tapped;

  /// The section a product was taken from: "12", or "12|an-experiment:b" where the section is a version of one.
  static final Map<int, String> _cameFrom = {};

  /// Somebody tapped inside a composed section. What it leads to is told when it opens.
  static void sectionTapped(String section, {String? experiment}) =>
      _tapped = (section: section, experiment: experiment, at: DateTime.now());

  /// The page of a product was opened, or the product was put in the basket: from the section that was tapped a moment ago, or from none.
  static void productTaken(int? productId) {
    final from = _takeTheTap();
    if (from == null || productId == null) return;

    _cameFrom.remove(productId);
    _cameFrom[productId] = from;
    if (_cameFrom.length > _remembered) _cameFrom.remove(_cameFrom.keys.first);
    _flush();
  }

  /// What the shop is told of a product that goes into the basket; null where no section led to it.
  static String? cameFrom(int? productId) => _cameFrom[productId];

  static String? _takeTheTap() {
    final tap = _tapped;
    _tapped = null;
    if (tap == null || DateTime.now().difference(tap.at) > _tapLasts) return null;

    final experiment = tap.experiment ?? '';
    _queue.add({
      'name': 'section_clicked',
      'entity_type': 'theme_section',
      'entity_id': tap.section,
      if (experiment.isNotEmpty) 'properties': {'experiment': experiment},
    });
    return experiment.isEmpty ? tap.section : '${tap.section}|$experiment';
  }

  /// A composed section reached the shopper's screen.
  ///
  /// The merchant's real question about an arrangement is how far down it anyone gets, and only
  /// the client that drew the page can answer it. Reported once per section per session: a shopper
  /// scrolling up and back down has not seen it twice, and the shop's own few-second window is
  /// what catches an accidental repeat.
  static void sectionViewed(int? sectionId, {String? experiment}) =>
      sectionSeen(sectionId != null && sectionId > 0 ? '$sectionId' : null, experiment: experiment);

  /// Same report, string identity: stored sections report their row id, campaign overlay
  /// sections report `campaign-{id}` — the shape the shop's ingest names as the one non-numeric
  /// identity it accepts. Without this, campaign reach counted web shoppers only.
  static void sectionSeen(String? entityId, {String? experiment}) {
    if (entityId == null || entityId.isEmpty) return;
    if (!_seenSections.add(entityId)) return;

    _queue.add({
      'name': 'section_viewed',
      'entity_type': 'theme_section',
      'entity_id': entityId,
      // The variant this impression was OF, when the section is one — half the audience is on a
      // phone, and an experiment measured only on the web is measured on somebody else's shop.
      if (experiment != null && experiment.isNotEmpty)
        'properties': {'experiment': experiment},
    });

    if (_queue.length >= 20) {
      _flush();
      return;
    }

    _timer?.cancel();
    _timer = Timer(const Duration(seconds: 2), _flush);
  }

  static const List<String> _checkoutSteps = ['checkout_started', 'checkout_address_set', 'checkout_shipping_set', 'checkout_payment_selected'];

  /// How many steps of the open checkout have been told, or null while none is open: the ways to pay also fill a wallet.
  static int? _stepsTold;

  /// The checkout was opened: the first step, and the others can be told again.
  static void checkoutOpened() {
    _stepsTold = 0;
    _tellSteps(upTo: 1);
  }

  static void checkoutClosed() => _stepsTold = null;

  /// Where the order goes was chosen.
  static void checkoutAddressChosen() => _tellSteps(upTo: 2);

  /// How the order is paid was chosen. Whoever is there has an address and a delivery, also when both were filled in from the last time.
  static void checkoutPaymentChosen() => _tellSteps(upTo: _checkoutSteps.length);

  static void _tellSteps({required int upTo}) {
    final told = _stepsTold;
    if (told == null || told >= upTo) return;

    _queue.addAll([for (final name in _checkoutSteps.sublist(told, upTo)) {'name': name}]);
    _stepsTold = upTo;
    _flush();
  }

  /// Forget what this session has seen — a new published theme is a new arrangement.
  static void resetSectionViews() => _seenSections.clear();

  static void _flush() {
    _timer?.cancel();
    _timer = null;

    if (_queue.isEmpty) return;

    final events = List<Map<String, dynamic>>.of(_queue);
    _queue.clear();

    _send(events);
  }

  static Future<void> _send(List<Map<String, dynamic>> events) async {
    try {
      await sl<DioClient>().post(AppConstants.analyticsEventsUri, data: {'events': events});
    } catch (error) {
      if (kDebugMode) debugPrint('[analytics] ${events.length} event(s) not reported: $error');
    }
  }
}
