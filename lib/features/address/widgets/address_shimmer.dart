import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/page/lavkoo_bones.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_outline.dart';

/// The stops of the road before the shop has said where they are.
class AddressBones extends StatelessWidget {
  const AddressBones({super.key});

  @override
  Widget build(BuildContext context) => LavkooBones(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
          child: Column(children: [
            for (var stop = 0; stop < 3; stop++)
              Padding(
                padding: const EdgeInsets.only(bottom: 46),
                child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      LavkooBone(
                          width: 54, height: 54, outline: RoundOutline.all(27)),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            LavkooBone.line(14, share: .24),
                            const SizedBox(height: 10),
                            LavkooBone.line(20, share: .86),
                            const SizedBox(height: 10),
                            LavkooBone.line(14, share: .5),
                          ],
                        ),
                      ),
                    ]),
              ),
          ]),
        ),
      );
}
