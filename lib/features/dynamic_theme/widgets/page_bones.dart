import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/page/lavkoo_arch.dart';
import 'package:syriapharmacy/common/page/lavkoo_bones.dart';
import 'package:syriapharmacy/common/page/lavkoo_page.dart';
import 'package:syriapharmacy/features/dynamic_theme/renderers/product_section_renderer.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_outline.dart';

/// A page of sections on its way, in the order such pages have: a cover up to the edge of the glass, a row of arches and a row of
/// products.
class PageBones extends StatelessWidget {
  const PageBones({super.key});

  static const double _cover = 292;
  static const double _between = 28;

  @override
  Widget build(BuildContext context) => LavkooBones(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              height: _cover,
              child: Stack(clipBehavior: Clip.none, children: [
                Positioned.fill(
                  top: -LavkooPage.headerOf(context),
                  child: LavkooBone(
                    outline: RoundOutline(BorderRadius.vertical(
                        bottom:
                            LavkooLook.of(context).stageCorners.bottomLeft)),
                  ),
                ),
              ]),
            ),
            const SizedBox(height: _between),
            LavkooArchRow.bones(),
            const SizedBox(height: _between),
            const ProductRailShimmer(),
          ],
        ),
      );
}
