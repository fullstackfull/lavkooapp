import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/common/basewidget/custom_image_widget.dart';
import 'package:syriapharmacy/common/page/lavkoo_sheet.dart';
import 'package:syriapharmacy/features/compare/controllers/compare_controller.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_window.dart';

/// Asks whether everything on the counter is to go, and shows what that is.
class RemoveFromCompareListBottomSheet extends StatelessWidget {
  const RemoveFromCompareListBottomSheet({super.key, this.photos = const []});

  final List<String?> photos;

  static const Size _niche = Size(72, 90);

  void _confirm(BuildContext context) {
    context.read<CompareController>().removeAllCompareList();
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) => LavkooConfirm(
        picture: photos.isEmpty
            ? null
            : Row(mainAxisSize: MainAxisSize.min, children: [
                for (final (at, photo) in photos.indexed)
                  Padding(
                    padding: EdgeInsetsDirectional.only(start: at > 0 ? 12 : 0),
                    child: LavkooNiche(
                      width: _niche.width,
                      height: _niche.height,
                      child: CustomImageWidget(
                          image: photo ?? '',
                          fit: BoxFit.cover,
                          drawnWidth: _niche.width),
                    ),
                  ),
              ]),
        title: getTranslated('remove_all_compare', context)!,
        confirm: getTranslated('clear_all', context)!,
        isDanger: true,
        onConfirm: () => _confirm(context),
      );
}
