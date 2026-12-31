import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/basewidget/product_widget.dart';
import 'package:syriapharmacy/common/page/lavkoo_parts.dart';
import 'package:syriapharmacy/features/identities/domain/models/identity.dart';
import 'package:syriapharmacy/features/identities/widgets/beside_a_product.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/words_direction.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// The name of a list, and what is said over it.
class ChosenHead extends StatelessWidget {
  const ChosenHead(this.list, {super.key});

  final ChosenList list;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 14, bottom: 6),
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          if (list.title.isNotEmpty)
            LavkooHeading(list.title,
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 4)),
          if (list.intro case final intro?)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 6),
              child: Text(intro,
                  textAlign: beginningOf(context),
                  style: textRegular.copyWith(
                      fontSize: 15,
                      height: 1.5,
                      color: LavkooLook.of(context).palette.mutedText)),
            ),
        ]),
      );
}

/// A product as anywhere in the shop, with its step above it and what they say of it below.
class ChosenCard extends StatelessWidget {
  const ChosenCard(this.one, {super.key});

  final ChosenProduct one;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (one.step case final step?)
        Padding(
          padding: const EdgeInsets.fromLTRB(10, 10, 10, 2),
          child: Text(step,
              textAlign: beginningOf(context),
              style: textBold.copyWith(
                  fontSize: 15, height: 1.4, color: look.garden.sandText)),
        ),
      ProductWidget(productModel: one.product, productNameLine: 2),
      if (one.beside case final beside?)
        Padding(
          padding: const EdgeInsets.fromLTRB(8, 0, 8, 10),
          child: BesideTheProduct(beside),
        ),
      if (one.says case final says?)
        Padding(
          padding: const EdgeInsets.fromLTRB(10, 2, 10, 14),
          child: Text(says,
              textAlign: beginningOf(context),
              style: textRegular.copyWith(
                  fontSize: 14, height: 1.5, color: look.palette.mutedText)),
        ),
    ]);
  }
}
