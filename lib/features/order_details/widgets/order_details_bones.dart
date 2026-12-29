import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/page/lavkoo_bones.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_outline.dart';

/// An order the shop has not told yet, in the shape it will have: where it stands, what is in it, and its receipt.
class OrderDetailsBones extends StatelessWidget {
  const OrderDetailsBones({super.key, required this.hasStage});

  /// Whether where it stands is not known either.
  final bool hasStage;

  @override
  Widget build(BuildContext context) => LavkooBones(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            if (hasStage)
              Padding(
                padding: const EdgeInsets.only(top: 4, bottom: 22),
                child: LavkooBone(height: 252, outline: RoundOutline.all(28)),
              ),
            Row(children: [
              LavkooBone(width: 52, height: 52, outline: RoundOutline.all(26)),
              const SizedBox(width: 12),
              Expanded(child: LavkooBone.line(17, share: .4)),
            ]),
            for (var line = 0; line < 2; line++)
              Padding(
                padding: const EdgeInsets.only(top: 18),
                child: Row(children: [
                  const LavkooBone(
                      width: 78, height: 94, outline: NicheOutline()),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        LavkooBone.line(15, share: .9),
                        const SizedBox(height: 9),
                        LavkooBone.line(14, share: .3),
                        const SizedBox(height: 11),
                        LavkooBone.line(19, share: .44),
                      ],
                    ),
                  ),
                ]),
              ),
            const SizedBox(height: 26),
            const LavkooBone(height: 210, outline: ReceiptOutline()),
          ]),
        ),
      );
}
