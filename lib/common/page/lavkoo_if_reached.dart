import 'package:flutter/material.dart';
import 'package:syriapharmacy/helper/shops_answer.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_scene.dart';

/// Around what a page draws while it waits, and around what it says where the shop has nothing: both are true only as long as the shop can
/// be reached. Where it cannot, the page says so over everything on it, and here its candle has gone out.
class LavkooIfReached extends StatelessWidget {
  const LavkooIfReached({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
        valueListenable: ShopsAnswer.trouble,
        builder: (context, trouble, child) => trouble == null
            ? child!
            : const Padding(
                padding: EdgeInsets.all(24),
                child: Center(
                  child: LavkooStill(LavkooScene.candleOut,
                      size: 176, hasHalo: true),
                ),
              ),
        child: child,
      );
}
