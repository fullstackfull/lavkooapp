import 'package:flutter/material.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';

/// The number of a place in an order, large and thin.
class RankNumber extends StatelessWidget {
  const RankNumber(this.rank, {super.key, required this.size});

  final int rank;
  final double size;

  @override
  Widget build(BuildContext context) => Text(
        '$rank',
        textScaler: TextScaler.noScaling,
        style: LavkooLook.of(context)
            .figure(size, color: LavkooLook.of(context).garden.sand)
            .copyWith(height: 1),
      );
}
