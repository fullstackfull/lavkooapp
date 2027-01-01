/// How one part of the basket may be brought, as the shop offers it. None of it changes what the customer pays.
class PartToBring {
  PartToBring._(Map<dynamic, dynamic> told)
      : cartGroupId = '${told['cart_group_id']}',
        ways = <WayOfDelivery>[
          for (final Map<dynamic, dynamic> one in _maps(told['ways']))
            WayOfDelivery._(one)
        ],
        times = <TimeOfDelivery>[
          for (final Map<dynamic, dynamic> one in _maps(told['times']))
            TimeOfDelivery._(one)
        ];

  final String cartGroupId;
  final List<WayOfDelivery> ways;
  final List<TimeOfDelivery> times;

  /// The way the shop holds as chosen; null leaves it to the shop.
  int? get chosenWay =>
      ways.where((WayOfDelivery way) => way.isChosen).firstOrNull?.id;

  String? get chosenTime =>
      times.where((TimeOfDelivery time) => time.isChosen).firstOrNull?.key;

  static List<PartToBring> listOf(dynamic told) => <PartToBring>[
        for (final Map<dynamic, dynamic> one
            in _maps(told is Map ? told['parts'] : null))
          if (_maps(one['ways']).isNotEmpty) PartToBring._(one),
      ];

  static Iterable<Map<dynamic, dynamic>> _maps(dynamic told) => told is List
      ? told.whereType<Map<dynamic, dynamic>>()
      : const <Map<dynamic, dynamic>>[];
}

class WayOfDelivery {
  WayOfDelivery._(Map<dynamic, dynamic> told)
      : id = int.tryParse('${told['id']}') ?? 0,
        name = '${told['name'] ?? ''}',
        promisedOn = DateTime.tryParse('${told['promised_on'] ?? ''}'),
        workingDays = _between('${told['time'] ?? ''}'),
        isCollected = told['customer_collects'] == true,
        takesCash = told['takes_cash'] != false,
        isChosen = told['is_chosen'] == true,
        points = <PointOfACarrier>[
          for (final Map<dynamic, dynamic> one
              in PartToBring._maps(told['points']))
            PointOfACarrier._(one)
        ];

  final int id;
  final String name;
  final DateTime? promisedOn;

  /// The first and the last of the working days the carrier names, where it names them that way.
  final (String, String)? workingDays;

  /// Whether the customer fetches it from a place of the carrier.
  final bool isCollected;
  final bool takesCash;
  final bool isChosen;
  final List<PointOfACarrier> points;

  static (String, String)? _between(String time) {
    final RegExpMatch? found =
        RegExp(r'^(\d+)\s*to\s*(\d+)\s*working\s*days$', caseSensitive: false)
            .firstMatch(time.trim());
    return found == null ? null : (found[1]!, found[2]!);
  }
}

class PointOfACarrier {
  PointOfACarrier._(Map<dynamic, dynamic> told)
      : name = '${told['name'] ?? ''}',
        address = '${told['address'] ?? ''}',
        hours = '${told['hours'] ?? ''}';

  final String name;
  final String address;
  final String hours;
}

class TimeOfDelivery {
  TimeOfDelivery._(Map<dynamic, dynamic> told)
      : key = '${told['key'] ?? ''}',
        day = DateTime.tryParse('${told['day'] ?? ''}'),
        hours = '${told['from'] ?? ''} - ${told['to'] ?? ''}',
        isChosen = told['is_chosen'] == true;

  final String key;
  final DateTime? day;
  final String hours;
  final bool isChosen;
}
