import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/basewidget/custom_button_widget.dart';
import 'package:syriapharmacy/common/narrowing/narrowed_products.dart';
import 'package:syriapharmacy/common/narrowing/narrowing.dart';
import 'package:syriapharmacy/common/page/lavkoo_empty.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_scene.dart';

/// Nothing is cleared just now, or nothing of what was asked for.
class NothingCleared extends StatelessWidget {
  const NothingCleared({super.key, required this.found, required this.written});

  final NarrowedProducts found;
  final TextEditingController written;

  @override
  Widget build(BuildContext context) {
    final wasLookedFor = found.words.isNotEmpty || !found.narrowing.isNone;

    return LavkooEmpty(
      scene: wasLookedFor ? LavkooScene.searchNone : LavkooScene.shelf,
      title: getTranslated(
          wasLookedFor ? 'no_product_found' : 'nothing_is_cleared', context)!,
      action: wasLookedFor
          ? CustomButton(
              isBorder: true,
              buttonText: getTranslated('view_all_products', context),
              onTap: () {
                written.clear();
                found.askFor(words: '', narrowing: const Narrowing());
              })
          : null,
    );
  }
}
