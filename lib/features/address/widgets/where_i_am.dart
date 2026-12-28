import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/common/basewidget/lavkoo_button.dart';
import 'package:syriapharmacy/features/location/controllers/location_controller.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// Writes the street from where the phone is. The phone is asked only when this is touched, and a no is answered with the way to a yes.
class WhereIAm extends StatefulWidget {
  const WhereIAm({super.key});

  @override
  State<WhereIAm> createState() => _WhereIAmState();
}

class _WhereIAmState extends State<WhereIAm> {
  bool _isRefused = false;

  Future<void> _ask() async {
    final permission = await Geolocator.requestPermission();
    if (!mounted) return;
    final isAllowed = permission == LocationPermission.always ||
        permission == LocationPermission.whileInUse;
    setState(() => _isRefused = !isAllowed);
    if (isAllowed) {
      context.read<LocationController>().getCurrentLocation(context, true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final isLooking =
        context.select<LocationController, bool>((place) => place.loading);

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      LavkooButton(
        look: look,
        isQuiet: true,
        label: getTranslated('use_current_location', context)!,
        icon: Icon(Icons.my_location_rounded,
            size: 20, color: look.garden.sandText),
        stage: isLooking ? ButtonStage.working : ButtonStage.ready,
        onTap: isLooking ? null : _ask,
      ),
      if (_isRefused) ...[
        const SizedBox(height: 8),
        Text(getTranslated('you_denied', context)!,
            style: textRegular.copyWith(
                fontSize: 14, height: 1.5, color: look.garden.secondInk)),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: TextButton(
              onPressed: Geolocator.openAppSettings,
              child: Text(getTranslated('open_the_settings', context)!)),
        ),
      ],
    ]);
  }
}
