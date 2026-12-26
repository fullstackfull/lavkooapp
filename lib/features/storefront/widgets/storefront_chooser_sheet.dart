import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/page/lavkoo_sheet.dart';
import 'package:syriapharmacy/common/page/lavkoo_parts.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/common/basewidget/custom_button_widget.dart';
import 'package:syriapharmacy/common/basewidget/show_custom_snakbar_widget.dart';
import 'package:syriapharmacy/features/storefront/controllers/storefront_controller.dart';
import 'package:syriapharmacy/features/storefront/domain/models/storefront_country.dart';
import 'package:syriapharmacy/features/storefront/storefront_switcher.dart';
import 'package:syriapharmacy/helper/route_healper.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// The sheet in which the customer chooses the country whose store they shop in: every storefront the server lists, with whether it takes
/// orders yet or is open for browsing only. It looks like the language and currency sheets next to it in the settings.
///
/// Choosing does everything in [StorefrontSwitcher]. When it is done the sheet closes and [onSwitched] takes the customer to the home
/// screen, which is what everything they had open belonged to the previous storefront needs: nothing of it is left to look at.
class StorefrontChooserSheet extends StatefulWidget {
  const StorefrontChooserSheet({super.key, required this.onSwitched});

  /// What happens once the customer is on the storefront they chose. The settings pass the way to the home screen.
  final VoidCallback onSwitched;

  /// Opens the sheet over the settings, and sends the customer to the home screen once they have chosen another storefront.
  static Future<void> show(BuildContext context) {
    return showModalBottomSheet<void>(
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      context: context,
      builder: (_) => StorefrontChooserSheet(
        onSwitched: () => RouterHelper.getDashboardRoute(
            action: RouteAction.pushNamedAndRemoveUntil),
      ),
    );
  }

  /// The language-file key of the name of each country the shop is known to serve. A country opened later is shown by the name the shop gives it.
  static const Map<String, String> nameKeys = <String, String>{
    'SA': 'storefront_name_sa',
    'AE': 'storefront_name_ae',
    'KW': 'storefront_name_kw',
    'QA': 'storefront_name_qa',
    'BH': 'storefront_name_bh',
    'OM': 'storefront_name_om',
  };

  /// The name of the country with [code] in the language of the app: the one the shop gives it, then the one this app has, and the code itself
  /// when neither names it.
  static String nameOf(BuildContext context, String code) {
    final String? key = nameKeys[code];
    final String? own = key == null ? null : getTranslated(key, context);
    final StorefrontCountry? served =
        Provider.of<StorefrontController?>(context, listen: false)
            ?.listed(code);

    return (served == null
            ? own
            : served.servedName.inLanguage(
                Localizations.maybeLocaleOf(context)?.languageCode,
                orOwn: own)) ??
        code;
  }

  @override
  State<StorefrontChooserSheet> createState() => _StorefrontChooserSheetState();
}

class _StorefrontChooserSheetState extends State<StorefrontChooserSheet> {
  late String _selectedCode;
  bool _switching = false;

  @override
  void initState() {
    super.initState();
    _selectedCode =
        Provider.of<StorefrontController>(context, listen: false).current.code;
  }

  String _nameOf(StorefrontCountry storefront) =>
      StorefrontChooserSheet.nameOf(context, storefront.code);

  Future<void> _choose(List<StorefrontCountry> storefronts) async {
    final StorefrontCountry? chosen = storefronts
        .where(
            (StorefrontCountry storefront) => storefront.code == _selectedCode)
        .firstOrNull;
    if (chosen == null) {
      return;
    }

    final StorefrontSwitcher switcher =
        Provider.of<StorefrontSwitcher>(context, listen: false);
    setState(() => _switching = true);

    final StorefrontSwitch result = await switcher.switchTo(chosen);
    if (!mounted) {
      return;
    }

    switch (result) {
      case StorefrontSwitch.switched:
        Navigator.pop(context);
        widget.onSwitched();
      case StorefrontSwitch.unchanged:
        Navigator.pop(context);
      case StorefrontSwitch.failed:
        setState(() => _switching = false);
        showCustomSnackBarWidget(
          getTranslated('storefront_switch_failed', context),
          context,
          snackBarType: SnackBarType.error,
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final StorefrontController controller =
        context.watch<StorefrontController>();
    final List<StorefrontCountry> storefronts = controller.available;

    return LavkooSheet(
      title: getTranslated('choose_your_country', context) ?? '',
      note: getTranslated('storefront_choose_hint', context) ?? '',
      action: CustomButton(
        buttonText: getTranslated('select', context),
        isLoading: _switching,
        onTap: _switching ? null : () => _choose(storefronts),
      ),
      rows: [
        for (final storefront in storefronts)
          _StorefrontOption(
            name: _nameOf(storefront),
            code: storefront.code,
            sells: controller.canSell(storefront),
            selected: storefront.code == _selectedCode,
            onTap: _switching
                ? null
                : () => setState(() => _selectedCode = storefront.code),
          ),
      ],
    );
  }
}

class _StorefrontOption extends StatelessWidget {
  const _StorefrontOption({
    required this.name,
    required this.code,
    required this.sells,
    required this.selected,
    required this.onTap,
  });

  final String name;
  final String code;
  final bool sells;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final String status = getTranslated(
            sells
                ? 'storefront_orders_available'
                : 'storefront_browse_only_label',
            context) ??
        '';

    return Semantics(
      button: true,
      selected: selected,
      label: '$name, $status',
      excludeSemantics: true,
      onTap: onTap,
      child: LavkooChoice(
        title: name,
        subtitle: status,
        leading: name == code
            ? null
            : LavkooMark(
                picture: Center(
                  child: Text(code,
                      textScaler: TextScaler.noScaling,
                      style: textBold.copyWith(
                          fontSize: 12,
                          height: 1,
                          color: LavkooLook.of(context).palette.primary)),
                ),
              ),
        isChosen: selected,
        onTap: onTap,
      ),
    );
  }
}
