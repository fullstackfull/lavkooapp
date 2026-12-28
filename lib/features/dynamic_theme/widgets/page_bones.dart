import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/page/lavkoo_arch.dart';
import 'package:syriapharmacy/common/page/lavkoo_bones.dart';
import 'package:syriapharmacy/features/dynamic_theme/renderers/product_section_renderer.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_outline.dart';

/// A page of sections on its way, in the order such pages have: a stage, a row of arches and a row
/// of products.
class PageBones extends StatelessWidget {
  const PageBones({super.key});

  static const double _stage = 236;
  static const double _between = 28;

  @override
  Widget build(BuildContext context) => LavkooBones(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: LavkooBone(
                  height: _stage,
                  outline: RoundOutline(LavkooLook.of(context).stageCorners)),
            ),
            const SizedBox(height: _between),
            LavkooArchRow.bones(),
            const SizedBox(height: _between),
            const ProductRailShimmer(),
          ],
        ),
      );
}
