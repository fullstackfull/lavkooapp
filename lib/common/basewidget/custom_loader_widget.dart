import 'package:flutter/material.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_outline.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_pane.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_rings.dart';

/// Over a page while the shop is asked for something that must be answered first.
class CustomLoaderWidget extends StatelessWidget {
  const CustomLoaderWidget({super.key});

  @override
  Widget build(BuildContext context) => Center(
        child: LavkooPane(
          kind: PaneKind.solid,
          outline: RoundOutline(LavkooLook.of(context).cardCorners),
          padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 30),
          child: const LavkooRings(width: 72),
        ),
      );
}
