import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/common/basewidget/custom_button_widget.dart';
import 'package:syriapharmacy/common/page/lavkoo_notice.dart';
import 'package:syriapharmacy/features/storefront/controllers/storefront_controller.dart';
import 'package:syriapharmacy/features/storefront/domain/models/storefront_country.dart';
import 'package:syriapharmacy/features/storefront/widgets/storefront_chooser_sheet.dart';
import 'package:syriapharmacy/helper/date_converter.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_scene.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// What the customer sees instead of a storefront the server has put in maintenance (J-08): the server's message for them, when it expects the stop to end, a way to
/// ask again and, when the shop serves more than one storefront, a way to leave for another. The screen is built from the server's own entry for the storefront, so
/// it is there only while that answer says maintenance, and it is gone as soon as a newer answer says otherwise: the controller notifies, and the screen that shows
/// it (the dashboard) builds what it always showed.
class StorefrontMaintenanceScreen extends StatefulWidget {
  const StorefrontMaintenanceScreen({super.key});

  @override
  State<StorefrontMaintenanceScreen> createState() =>
      _StorefrontMaintenanceScreenState();
}

class _StorefrontMaintenanceScreenState
    extends State<StorefrontMaintenanceScreen> {
  bool _asking = false;

  Future<void> _askAgain() async {
    setState(() => _asking = true);
    await Provider.of<StorefrontController>(context, listen: false).refresh();
    if (mounted) {
      setState(() => _asking = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final StorefrontController controller =
        context.watch<StorefrontController>();
    final StorefrontCountry? entry = controller.currentEntry;
    final String message = entry?.stopMessage?.trim() ?? '';
    final String? until = entry?.stopUntil;
    return PopScope(
      canPop: false,
      child: LavkooNotice(
        object: LavkooScene.pin,
        title: getTranslated('storefront_maintenance_title', context) ?? '',
        note: message.isNotEmpty
            ? message
            : getTranslated('storefront_maintenance_body', context) ?? '',
        children: [
          if (until != null) ...[
            Text(
                '${getTranslated('storefront_maintenance_expected_back', context) ?? ''}: ${DateConverter.ofUtc(until)}',
                style: tajawalHeavy.copyWith(
                    fontSize: 16,
                    height: 1.5,
                    color: LavkooLook.of(context).night.garden.sandBright)),
          ],
        ],
        foot: Column(mainAxisSize: MainAxisSize.min, children: [
          CustomButton(
              buttonText: getTranslated('try_again', context),
              isLoading: _asking,
              onTap: _asking ? null : _askAgain),
          if (controller.canChoose) ...[
            const SizedBox(height: 10),
            CustomButton(
                isBorder: true,
                buttonText: getTranslated('another_country', context),
                onTap: () => StorefrontChooserSheet.show(context)),
          ],
        ]),
      ),
    );
  }
}
