import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/basewidget/custom_button_widget.dart';
import 'package:syriapharmacy/common/page/lavkoo_ask_again.dart';
import 'package:syriapharmacy/common/page/lavkoo_empty.dart';
import 'package:syriapharmacy/helper/shops_answer.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_scene.dart';

/// Stands in the place of an order that did not come: the shop shows none of this number, or could not be asked at all.
class OrderNotShown extends StatelessWidget {
  const OrderNotShown({super.key, required this.onAsk});

  final Future<void> Function() onAsk;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
        valueListenable: ShopsAnswer.trouble,
        builder: (context, trouble, _) => trouble != null
            ? LavkooAskAgain(onAsk: onAsk)
            : LavkooEmpty(
                scene: LavkooScene.searchNone,
                title: getTranslated('order_cannot_be_shown', context)!,
                note: getTranslated('order_cannot_be_shown_note', context),
                action: CustomButton(
                    buttonText: getTranslated('retry', context), onTap: onAsk),
              ),
      );
}
