import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/page/lavkoo_fills.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// How far a request has come: it was received, it is in hand, it is closed.
class RequestRoad extends StatelessWidget {
  const RequestRoad({super.key, required this.status});

  /// As the shop writes it: pending, open or close.
  final String? status;

  static const List<String> _stops = [
    'request_was_sent',
    'request_is_looked_at',
    'request_is_closed'
  ];

  int get _reached => switch (status) { 'pending' => 0, 'open' => 1, _ => 2 };

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);

    return Semantics(
      label: getTranslated(_stops[_reached], context),
      excludeSemantics: true,
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        for (final (index, stop) in _stops.indexed)
          Expanded(
            child: Column(children: [
              Row(children: [
                Expanded(child: _way(look, index, isBefore: true)),
                SizedBox.square(
                    dimension: 24, child: Center(child: _bead(look, index))),
                Expanded(child: _way(look, index, isBefore: false)),
              ]),
              const SizedBox(height: 4),
              Text(getTranslated(stop, context)!,
                  textAlign: TextAlign.center,
                  style: (index == _reached ? tajawalHeavy : textRegular)
                      .copyWith(
                          fontSize: 13.5,
                          height: 1.4,
                          color: index == _reached
                              ? look.palette.text
                              : look.palette.mutedText)),
            ]),
          ),
      ]),
    );
  }

  Widget _bead(LavkooLook look, int index) => index > _reached
      ? Container(
          width: 9,
          height: 9,
          decoration: BoxDecoration(
              shape: BoxShape.circle, color: look.garden.strongLine))
      : LavkooFilled(
          index == 2
              ? LavkooFill.done
              : index < _reached
                  ? LavkooFill.solid
                  : LavkooFill.gloss,
          size: Size.square(index == _reached ? 20 : 12));

  Widget _way(LavkooLook look, int index, {required bool isBefore}) {
    final isEdge = isBefore ? index == 0 : index == _stops.length - 1;
    final isGone = isBefore ? index <= _reached : index < _reached;

    return Container(
      height: 2,
      color: isEdge
          ? null
          : isGone
              ? look.garden.sand
              : look.garden.line,
    );
  }
}
