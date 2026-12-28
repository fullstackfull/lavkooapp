import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/features/setting/widgets/setting_door.dart';
import 'package:syriapharmacy/features/storefront/controllers/storefront_controller.dart';
import 'package:syriapharmacy/features/storefront/widgets/market_flag.dart';
import 'package:syriapharmacy/features/storefront/widgets/storefront_chooser_sheet.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';

/// The settings' row that opens the storefront chooser, next to the language and the currency. It is there only while the customer has a
/// country to choose: storefronts are on and the server lists more than one. Otherwise there is nothing in its place, and a build with
/// storefronts off has exactly the settings it always had.
class StorefrontSettingsEntry extends StatelessWidget {
  const StorefrontSettingsEntry({super.key});

  @override
  Widget build(BuildContext context) {
    if (!context.watch<StorefrontController>().canChoose) {
      return const SizedBox.shrink();
    }

    final market = context.watch<StorefrontController>().current.code;

    return SettingDoor(
      picture: MarketFlag(market, width: 50),
      title: getTranslated('choose_your_country', context)!,
      value: StorefrontChooserSheet.nameOf(context, market),
      onTap: () => StorefrontChooserSheet.show(context),
    );
  }
}
