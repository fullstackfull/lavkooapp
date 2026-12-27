import 'package:flutter/material.dart';
import 'package:syriapharmacy/helper/date_converter.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/common/basewidget/custom_button_widget.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/features/storefront/controllers/storefront_controller.dart';
import 'package:syriapharmacy/features/storefront/domain/models/storefront_country.dart';
import 'package:syriapharmacy/features/storefront/widgets/storefront_chooser_sheet.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';
import 'package:syriapharmacy/utill/images.dart';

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
    final palette = LavkooLook.of(context).palette;

    return PopScope(
      canPop: false,
      child: Scaffold(
        backgroundColor: palette.background,
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(28),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Image.asset(Images.maintenance, width: 200, height: 200),
                const SizedBox(height: 20),
                Text(getTranslated('storefront_maintenance_title', context) ?? '',
                    textAlign: TextAlign.center,
                    style: tajawalBlack.copyWith(
                        fontSize: 24, height: 1.4, color: palette.text)),
                const SizedBox(height: 10),
                Text(
                    message.isNotEmpty
                        ? message
                        : getTranslated('storefront_maintenance_body', context) ??
                            '',
                    textAlign: TextAlign.center,
                    style: textRegular.copyWith(
                        fontSize: 15, height: 1.7, color: palette.mutedText)),
                if (until != null) ...[
                  const SizedBox(height: 10),
                  Text(
                      '${getTranslated('storefront_maintenance_expected_back', context) ?? ''}: ${DateConverter.ofUtc(until)}',
                      textAlign: TextAlign.center,
                      style: textMedium.copyWith(
                          fontSize: 14, color: palette.text)),
                ],
                const SizedBox(height: 28),
                CustomButton(
                    buttonText: getTranslated('try_again', context),
                    isLoading: _asking,
                    onTap: _asking ? null : _askAgain),
                if (controller.canChoose) ...[
                  const SizedBox(height: 10),
                  CustomButton(
                      isBorder: true,
                      buttonText: getTranslated('choose_your_country', context),
                      onTap: () => StorefrontChooserSheet.show(context)),
                ],
              ]),
            ),
          ),
        ),
      ),
    );
  }
}
