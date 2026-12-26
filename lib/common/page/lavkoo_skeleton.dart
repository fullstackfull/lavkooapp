import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/basewidget/look_shimmer.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';

/// The shape of what is on its way: panels with a picture and two lines, in the measures of the ones that will take their place.
class LavkooSkeleton extends StatelessWidget {
  const LavkooSkeleton(
      {super.key,
      this.count = 4,
      this.height = 116,
      this.hasPicture = true,
      this.padding = const EdgeInsets.fromLTRB(16, 4, 16, 14)});

  /// What the two lines and the space between them take, with the hairline around the panel.
  static const double _lines = 40;

  final int count;
  final double height;
  final bool hasPicture;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final palette = look.palette;

    return Semantics(
      label: MaterialLocalizations.of(context).refreshIndicatorSemanticLabel,
      child: ExcludeSemantics(
        child: Padding(
          padding: padding,
          child: Column(children: [
            for (var at = 0; at < count; at++)
              Container(
                height: height,
                margin: EdgeInsets.only(bottom: at < count - 1 ? 14 : 0),
                // A low row keeps room for its two lines.
                padding:
                    EdgeInsets.all(((height - _lines) / 2).clamp(0.0, 16.0)),
                decoration: look.card.copyWith(boxShadow: const []),
                child: LookShimmer(
                  baseColor: palette.surfaceAlt,
                  highlightColor: palette.surface,
                  child: Row(children: [
                    if (hasPicture) ...[
                      AspectRatio(aspectRatio: 1, child: _bone(look)),
                      const SizedBox(width: 14),
                    ],
                    Expanded(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          FractionallySizedBox(
                              widthFactor: .7,
                              child: SizedBox(height: 14, child: _bone(look))),
                          const SizedBox(height: 10),
                          FractionallySizedBox(
                              widthFactor: .45,
                              child: SizedBox(height: 12, child: _bone(look))),
                        ],
                      ),
                    ),
                  ]),
                ),
              ),
          ]),
        ),
      ),
    );
  }

  static Widget _bone(LavkooLook look) => DecoratedBox(
        decoration: BoxDecoration(
            color: look.palette.surfaceAlt, borderRadius: look.innerCorners),
      );
}
