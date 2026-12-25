import 'package:flutter/material.dart';
import 'package:syriapharmacy/theme/custom_theme_colors.dart';
import 'package:syriapharmacy/utill/dimensions.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';

class CustomLoaderWidget extends StatelessWidget {
  final double height;
  const CustomLoaderWidget({super.key, this.height = 1200});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      child: Stack(
        children: [
          Align(
            alignment: Alignment.center,
            child: Container(
                height: 80,
                width: 80,
                decoration: BoxDecoration(
                    color: Theme.of(context).primaryColor,
                    borderRadius:
                        BorderRadius.circular(Dimensions.paddingSizeDefault)),
                child: Center(
                  child: SpinKitCircle(
                    color: BrandColors.onPrimary,
                    size: 50.0,
                  ),
                )),
          ),
        ],
      ),
    );
  }
}
