import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/common/basewidget/custom_image_widget.dart';
import 'package:syriapharmacy/features/category/controllers/category_controller.dart';
import 'package:syriapharmacy/features/dynamic_theme/domain/models/theme_schema.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_stage.dart';

/// What a banner stands on that its merchant gave no picture: the drawn stage, and in its arch the
/// photograph of the category it leads to, where the shop has one.
class BannerStage extends StatelessWidget {
  const BannerStage({
    super.key,
    required this.leadsTo,
    required this.seed,
    this.under = 0,
  });

  final ThemeAction leadsTo;

  /// See [LavkooDrawnStage].
  final int seed;
  final double under;

  @override
  Widget build(BuildContext context) {
    // Nobody keeps categories where a page is drawn on its own, as in a preview of it.
    final photograph = leadsTo.type == 'category'
        ? context.select<CategoryController?, String?>(
            (categories) => categories?.pictureOf(leadsTo.id))
        : null;

    return LavkooDrawnStage(
      seed: seed,
      under: under,
      photograph: photograph == null
          ? null
          : CustomImageWidget(image: photograph, fit: BoxFit.cover),
    );
  }
}
