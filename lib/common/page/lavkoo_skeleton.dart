import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/page/lavkoo_bones.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_outline.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_pane.dart';

/// The shape of what is on its way: panes with a picture and two lines, in the measures of the ones
/// that will take their place.
class LavkooSkeleton extends StatelessWidget {
  const LavkooSkeleton(
      {super.key,
      this.count = 4,
      this.height = 116,
      this.hasPicture = true,
      this.padding = const EdgeInsets.fromLTRB(16, 4, 16, 14)});

  /// What the two lines and the space between them take, with the hairline around the pane.
  static const double _lines = 40;

  final int count;
  final double height;
  final bool hasPicture;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) => LavkooBones(
        child: Padding(
          padding: padding,
          child: Column(children: [
            for (var at = 0; at < count; at++)
              Padding(
                padding: EdgeInsets.only(bottom: at < count - 1 ? 14 : 0),
                child: _pane(context, at),
              ),
          ]),
        ),
      );

  Widget _pane(BuildContext context, int at) {
    final look = LavkooLook.of(context);
    // A low row keeps room for its two lines.
    final air = ((height - _lines) / 2).clamp(0.0, 14.0);

    return Container(
      height: height,
      padding: EdgeInsets.all(air),
      decoration: PaneDecoration.of(look, isUnderLamp: at == 0),
      child: Row(children: [
        if (hasPicture) ...[
          AspectRatio(
            aspectRatio: .84,
            child: LavkooBone(
                outline: NicheOutline(foot: (height * .12).clamp(4, 16))),
          ),
          const SizedBox(width: 14),
        ],
        Expanded(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              LavkooBone.line(14, share: .7),
              const SizedBox(height: 10),
              LavkooBone.line(12, share: .45),
            ],
          ),
        ),
      ]),
    );
  }
}
