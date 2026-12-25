import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/page/lavkoo_skeleton.dart';

class AddressShimmerWidget extends StatelessWidget {
  const AddressShimmerWidget({super.key, this.height = 150});

  final double height;

  @override
  Widget build(BuildContext context) =>
      LavkooSkeleton(count: 3, height: height);
}
