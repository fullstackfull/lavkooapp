import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/page/lavkoo_round_glass.dart';
import 'package:syriapharmacy/features/address/domain/models/address_model.dart';
import 'package:syriapharmacy/helper/country_code_helper.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_pane.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_touch.dart';
import 'package:syriapharmacy/theme/experience/words_direction.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// The city, the country in the reader's language and the code, each in the direction of its own words and without a gap for what is missing.
String areaInWords(BuildContext context,
        {String? city, String? country, String? zip}) =>
    [
      city,
      if (country != null) CountryCodeHelper.nameOf(context, country),
      zip,
    ]
        .where((part) => part != null && part.isNotEmpty && part != 'null')
        .map((part) => '\u2068$part\u2069')
        .join('${getTranslated('list_comma', context)} ');

/// What an address is called and drawn as: the customer's home, their work, or another place.
extension AddressPlace on AddressModel {
  String get _type => (addressType ?? '').toLowerCase();

  IconData get icon => switch (_type) {
        'home' => Icons.home_outlined,
        'office' || 'workplace' => Icons.work_outline_rounded,
        _ => Icons.place_outlined,
      };

  String name(BuildContext context) =>
      getTranslated(
          switch (_type) {
            'home' => 'address_home',
            'office' || 'workplace' => 'address_office',
            _ => 'others',
          },
          context) ??
      addressType ??
      '';

  /// What stands under the street.
  String area(BuildContext context) =>
      areaInWords(context, city: city, country: country, zip: zip);

  /// What the server says about delivering here, not what this app guesses (J-14). Null while it says nothing, which is every store with
  /// the cross-border engine off. The sentence arrives in the customer's language, the same one the checkout refuses the order with.
  String? get refusal =>
      eligibility.refuses == true ? storefrontDeliveryRefusal : null;
}

/// One stop on the way the parcels take: the lamp of the place, its street in large words, and who opens the door there. The stops of a
/// list hang on one road.
class AddressStop extends StatelessWidget {
  const AddressStop(
    this.address, {
    super.key,
    this.isFirst = false,
    this.isLast = false,
    this.isChosen = false,
    this.onTap,
    this.below,
  });

  final AddressModel address;
  final bool isFirst;
  final bool isLast;
  final bool isChosen;
  final VoidCallback? onTap;

  /// What can be done with it.
  final Widget? below;

  static const double _lamp = 54;
  static const double _top = 14;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final palette = look.palette;
    final quiet = textRegular.copyWith(
        fontSize: 14, height: 1.6, color: look.garden.secondInk);
    final area = address.area(context);

    return Semantics(
      selected: onTap == null ? null : isChosen,
      button: onTap != null,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: CustomPaint(
            painter: _RoadPainter(
              look.garden.strongLine,
              isAfterOne: !isFirst,
              isBeforeOne: !isLast,
              isAtEnd: Directionality.of(context) == TextDirection.rtl,
            ),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Padding(
                padding: const EdgeInsets.only(top: _top),
                child: LavkooRoundPlate(
                  size: _lamp,
                  isLit: isChosen,
                  child: Icon(address.icon,
                      size: 25,
                      color: isChosen
                          ? look.garden.lampInk
                          : look.garden.sandText),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Padding(
                  padding: EdgeInsets.only(top: _top, bottom: isLast ? 14 : 28),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                          address.isBilling ?? false
                              ? '${address.name(context)} — ${getTranslated('billing_address', context)}'
                              : address.name(context),
                          style: textBold.copyWith(
                              fontSize: 14,
                              height: 1.4,
                              color: look.garden.sandText)),
                      const SizedBox(height: 2),
                      Text(address.address ?? '',
                          textDirection: directionOf(address.address ?? ''),
                          textAlign: beginningOf(context),
                          style: tajawalHeavy.copyWith(
                              fontSize: 19, height: 1.4, color: palette.text)),
                      if (area.isNotEmpty) Text(area, style: quiet),
                      if (address.contactPersonName case final name?
                          when name.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Text(name,
                              style: textMedium.copyWith(
                                  fontSize: 14,
                                  height: 1.5,
                                  color: palette.text)),
                        ),
                      if (address.phone case final phone? when phone.isNotEmpty)
                        Text(phone,
                            textDirection: TextDirection.ltr, style: quiet),
                      if (address.refusal case final refusal?)
                        AddressRefusal(refusal),
                      if (below != null) below!,
                    ],
                  ),
                ),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}

/// The road from one stop to the next, in dots, behind the lamps.
class _RoadPainter extends CustomPainter {
  const _RoadPainter(this.colour,
      {required this.isAfterOne,
      required this.isBeforeOne,
      required this.isAtEnd});

  final Color colour;
  final bool isAfterOne;
  final bool isBeforeOne;

  /// The lamps stand on the right, where the language begins there.
  final bool isAtEnd;

  static const double _step = 8;
  static const double _gap = 6;

  @override
  void paint(Canvas canvas, Size size) {
    final dot = Paint()..color = colour;
    final x =
        isAtEnd ? size.width - AddressStop._lamp / 2 : AddressStop._lamp / 2;
    void walk(double from, double to) {
      for (var y = from; y < to; y += _step) {
        canvas.drawCircle(Offset(x, y), 1.5, dot);
      }
    }

    if (isAfterOne) walk(0, AddressStop._top - _gap);
    if (isBeforeOne) {
      walk(AddressStop._top + AddressStop._lamp + _gap, size.height);
    }
  }

  @override
  bool shouldRepaint(_RoadPainter old) =>
      old.colour != colour ||
      old.isAfterOne != isAfterOne ||
      old.isBeforeOne != isBeforeOne ||
      old.isAtEnd != isAtEnd;
}

/// One saved address among those an order can go to.
class AddressTypeWidget extends StatelessWidget {
  const AddressTypeWidget(
      {super.key,
      this.address,
      this.isChosen = false,
      this.onTap,
      this.isFirst = true,
      this.isLast = true});

  final AddressModel? address;
  final bool isChosen;
  final VoidCallback? onTap;
  final bool isFirst;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final address = this.address;
    if (address == null) return const SizedBox.shrink();

    return AddressStop(
      address,
      isChosen: isChosen,
      isFirst: isFirst,
      isLast: isLast,
      onTap: onTap == null
          ? null
          : () {
              if (!isChosen) LavkooTouch.selection();
              onTap!();
            },
    );
  }
}

/// Why nothing can be sent to an address from the storefront the customer is on.
class AddressRefusal extends StatelessWidget {
  const AddressRefusal(this.reason, {super.key});

  final String reason;

  @override
  Widget build(BuildContext context) => LavkooPane(
        kind: PaneKind.inset,
        margin: const EdgeInsets.only(top: 10),
        padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
        child: Text(reason,
            style: textMedium.copyWith(
                fontSize: 14,
                height: 1.5,
                color: LavkooLook.of(context).palette.error)),
      );
}
