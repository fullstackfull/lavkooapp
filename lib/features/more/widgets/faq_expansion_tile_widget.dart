import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/page/lavkoo_parts.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// A question of the customers, with its answer under it when it is touched.
class FaqExpansionTileWidget extends StatelessWidget {
  const FaqExpansionTileWidget({
    super.key,
    required this.index,
    required this.question,
    required this.answer,
  });

  final int index;
  final String question;
  final String answer;

  @override
  Widget build(BuildContext context) {
    return LavkooFold(
      mark: '${index + 1}',
      title: question,
      child: Text(answer,
          style: textRegular.copyWith(
              fontSize: 15,
              height: 1.8,
              color: LavkooLook.of(context).palette.mutedText)),
    );
  }
}
