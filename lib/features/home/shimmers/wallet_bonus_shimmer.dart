import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/page/lavkoo_skeleton.dart';

class WalletBonusListShimmer extends StatelessWidget {
  const WalletBonusListShimmer({super.key});

  @override
  Widget build(BuildContext context) =>
      const LavkooSkeleton(count: 1, height: 150, hasPicture: false);
}
