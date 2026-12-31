import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import 'package:syriapharmacy/common/page/lavkoo_round_glass.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';

/// Sends the [address] of a page to somebody.
class ShareAnAddress extends StatelessWidget {
  const ShareAnAddress(this.address, {super.key});

  final String address;

  @override
  Widget build(BuildContext context) => LavkooRoundGlass(
        icon: Icons.ios_share_rounded,
        label: getTranslated('share', context)!,
        onTap: () {
          // An iPad opens the sheet beside the button that was touched.
          final button = context.findRenderObject()! as RenderBox;
          SharePlus.instance.share(ShareParams(
              text: address,
              sharePositionOrigin:
                  button.localToGlobal(Offset.zero) & button.size));
        },
      );
}
