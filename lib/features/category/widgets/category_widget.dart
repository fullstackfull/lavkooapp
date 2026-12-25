import 'package:flutter/material.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/features/category/domain/models/category_model.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';
import 'package:syriapharmacy/common/basewidget/custom_image_widget.dart';

class CategoryWidget extends StatelessWidget {
  final CategoryModel category;
  final int index;
  final int length;
  const CategoryWidget(
      {super.key,
        required this.category,
        required this.index,
        required this.length});

  static const double nameLineHeight = 1.3;
  static const double side = 76;

  /// The picture, and room under it for a name of two lines.
  static double heightOf(BuildContext context) =>
      side +
      8 +
      MediaQuery.textScalerOf(context).scale(13) * nameLineHeight * 2;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);

    return Column(mainAxisSize: MainAxisSize.min, children: [
      Container(
        width: side,
        height: side,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
            color: look.palette.surfaceAlt, borderRadius: look.innerCorners),
        child: CustomImageWidget(image: '${category.displayImageUrl}'),
      ),
      const SizedBox(height: 8),
      Text(category.name ?? '',
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
          style: textMedium.copyWith(
              fontSize: 13,
              height: nameLineHeight,
              color: look.palette.text)),
    ]);
  }
}
