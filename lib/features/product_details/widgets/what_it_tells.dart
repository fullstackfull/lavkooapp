import 'package:flutter/material.dart';
import 'package:syriapharmacy/features/product_details/domain/models/told_fact.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/words_direction.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// What the product tells in fields of its own, one under the other on the page's own ground: each by its name, and under it the words
/// or the answers.
class WhatItTells extends StatelessWidget {
  const WhatItTells({super.key, required this.facts});

  final List<ToldFact> facts;

  @override
  Widget build(BuildContext context) {
    final palette = LavkooLook.of(context).palette;

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final fact in facts)
            Container(
              padding: const EdgeInsets.symmetric(vertical: 14),
              decoration: BoxDecoration(
                  border: Border(bottom: BorderSide(color: palette.border))),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Semantics(
                    header: true,
                    child: Text(fact.name,
                        style: textBold.copyWith(
                            fontSize: 15.5, color: palette.text)),
                  ),
                  const SizedBox(height: 8),
                  if (fact.choices.isEmpty)
                    SizedBox(
                      width: double.infinity,
                      child: Text(fact.text,
                          textDirection: directionOf(fact.text),
                          style: textRegular.copyWith(
                              fontSize: 15.5,
                              height: 1.7,
                              color: palette.text)),
                    )
                  else
                    Wrap(spacing: 8, runSpacing: 8, children: [
                      for (final choice in fact.choices)
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 6),
                          decoration: ShapeDecoration(
                              shape: StadiumBorder(
                                  side: BorderSide(color: palette.border))),
                          child: Text(choice,
                              style: textMedium.copyWith(
                                  fontSize: 14, color: palette.text)),
                        ),
                    ]),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
