import 'package:syriapharmacy/data/model/image_full_url.dart';

/// What the shop tells of one request beside its answer: how much of it goes back, the parcel, how to send it, and a second look at a refusal.
class ReturnTold {
  const ReturnTold(
      {this.id,
      this.quantity,
      this.isExchange = false,
      this.variant,
      this.exchangeOrderId,
      this.instructions,
      this.parcel,
      this.secondLook});

  final int? id;
  final int? quantity;
  final bool isExchange;
  final String? variant;
  final int? exchangeOrderId;
  final String? instructions;
  final ReturnParcel? parcel;
  final SecondLook? secondLook;

  factory ReturnTold.fromJson(Map<String, dynamic> json) => ReturnTold(
        id: json['id'],
        quantity: (json['quantity'] as num?)?.toInt(),
        isExchange: json['wanted'] == 'exchange',
        variant: json['wanted_variant'],
        exchangeOrderId: json['exchange_order_id'],
        instructions: json['instructions'],
        parcel: json['return_shipment'] == null
            ? null
            : ReturnParcel.fromJson(json['return_shipment']),
        secondLook: json['second_look'] == null
            ? null
            : SecondLook.fromJson(json['second_look']),
      );
}

class ReturnParcel {
  const ReturnParcel(
      {required this.step,
      required this.reference,
      this.status,
      this.carrier,
      this.number});

  /// In the shop's own words.
  final String step;
  final String reference;
  final String? status;
  final String? carrier;
  final String? number;

  factory ReturnParcel.fromJson(Map<String, dynamic> json) => ReturnParcel(
      step: '${json['step']}',
      reference: '${json['reference']}',
      status: json['status'],
      carrier: json['carrier'],
      number: json['tracking_number']);

  static const way = ['authorized', 'in_transit', 'received'];

  /// How far along [way] it has come.
  int get reached => switch (status) {
        'in_transit' => 1,
        'received' || 'restocked' || 'rejected' => 2,
        _ => 0,
      };

  bool get isTurnedAway => status == 'rejected';
}

/// The platform looks again at a request the shop refused or did not answer.
class SecondLook {
  const SecondLook(
      {this.mayBeAsked = false,
      this.until,
      this.isAgainstSilence = false,
      this.message,
      this.images = const [],
      this.shopAnswer,
      this.isOpen = false});

  final bool mayBeAsked;
  final String? until;
  final bool isAgainstSilence;
  final String? message;
  final List<String> images;
  final String? shopAnswer;
  final bool isOpen;

  factory SecondLook.fromJson(Map<String, dynamic> json) => SecondLook(
        mayBeAsked: json['may_be_asked'] == true,
        until: json['until'],
        isAgainstSilence: json['against'] == 'silence',
        message: json['message'],
        images: [
          for (final picture in json['images'] as List<dynamic>? ?? const [])
            if (picture is Map<String, dynamic>)
              if (ImageFullUrl.fromJson(picture).path case final path?) path
        ],
        shopAnswer: json['shop_answer'],
        isOpen: json['is_open'] == true,
      );
}
