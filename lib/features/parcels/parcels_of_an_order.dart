/// How far one parcel is, as the shop tells a customer.
enum ParcelState {
  confirmed,
  preparing,
  onTheWay,
  delayed,
  delivered,
  returned;

  static ParcelState of(Object? told) => switch ('$told') {
        'delivered' => delivered,
        'returned' => returned,
        'on_the_way' => onTheWay,
        'delayed' => delayed,
        'preparing' => preparing,
        _ => confirmed,
      };
}

class Parcel {
  const Parcel({
    required this.number,
    required this.state,
    required this.stateInWords,
    required this.holds,
    this.sentBy,
    this.trackingNumber,
    this.trackingPage,
  });

  factory Parcel.fromJson(Map<String, dynamic> told) => Parcel(
        number: '${told['shipment_number'] ?? ''}',
        state: ParcelState.of(told['status']),
        stateInWords: '${told['status_label'] ?? ''}',
        holds: [
          if (told['items'] case final List<dynamic> items)
            for (final Map<dynamic, dynamic> item in items.whereType<Map>())
              (
                name: '${item['name'] ?? ''}',
                quantity: int.tryParse('${item['quantity']}') ?? 1
              )
        ],
        sentBy: _said(told['sent_by']),
        trackingNumber: _said(told['tracking_number']),
        trackingPage: _pageOf(told['tracking_url']),
      );

  final String number;
  final ParcelState state;
  final String stateInWords;
  final List<({String name, int quantity})> holds;

  /// The company at the door, where the shop wants its customers to know it.
  final String? sentBy;
  final String? trackingNumber;
  final Uri? trackingPage;

  static String? _said(Object? told) =>
      '${told ?? ''}'.trim().isEmpty ? null : '$told'.trim();

  static Uri? _pageOf(Object? told) {
    final Uri? page = Uri.tryParse(_said(told) ?? '');

    return page != null && page.isScheme('https') && page.host.isNotEmpty
        ? page
        : null;
  }
}

/// The parcels one order comes in. The shop answers nothing for an order it sends itself.
class ParcelsOfAnOrder {
  const ParcelsOfAnOrder(
      {required this.parcels, required this.stateInWords, this.notice});

  static ParcelsOfAnOrder? fromAnswer(Object? answer) {
    if (answer
        case {
          'fulfillments': {'shipments': final List<dynamic> shipments} &&
              final Map<dynamic, dynamic> told
        } when shipments.isNotEmpty) {
      return ParcelsOfAnOrder(
        stateInWords: '${told['status_label'] ?? ''}',
        notice: Parcel._said(told['notice']),
        parcels: [
          for (final Map<dynamic, dynamic> shipment
              in shipments.whereType<Map>())
            Parcel.fromJson(Map<String, dynamic>.from(shipment))
        ],
      );
    }
    return null;
  }

  final List<Parcel> parcels;
  final String stateInWords;

  /// That there are several, or that the only one holds a part of the order.
  final String? notice;
}
