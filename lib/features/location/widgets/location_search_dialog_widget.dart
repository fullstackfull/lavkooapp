import 'dart:async';

import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/common/basewidget/custom_textfield_widget.dart';
import 'package:syriapharmacy/common/page/lavkoo_parts.dart';
import 'package:syriapharmacy/common/page/lavkoo_sheet.dart';
import 'package:syriapharmacy/features/location/controllers/location_controller.dart';
import 'package:syriapharmacy/features/location/domain/models/prediction_model.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';

/// Looks for a place by its name; the one that is taken moves the map there.
class LocationSearchDialogWidget extends StatefulWidget {
  final GoogleMapController? mapController;
  const LocationSearchDialogWidget({super.key, required this.mapController});

  @override
  State<LocationSearchDialogWidget> createState() =>
      _LocationSearchDialogWidgetState();
}

class _LocationSearchDialogWidgetState
    extends State<LocationSearchDialogWidget> {
  static const Duration _pause = Duration(milliseconds: 350);

  Timer? _asking;
  String _written = '';
  List<Suggestions> _found = const [];

  @override
  void dispose() {
    _asking?.cancel();
    super.dispose();
  }

  void _write(String words) {
    _written = words.trim();
    _asking?.cancel();
    _asking = Timer(_pause, _look);
  }

  Future<void> _look() async {
    final sought = _written;
    final found = sought.isEmpty
        ? const <Suggestions>[]
        : await context
            .read<LocationController>()
            .searchLocation(context, sought);
    // An answer to what is no longer written is dropped.
    if (mounted && sought == _written) setState(() => _found = found);
  }

  void _take(Suggestions place) {
    context.read<LocationController>().setLocation(
        place.placePrediction?.placeId,
        place.placePrediction?.text?.text,
        widget.mapController);
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) => SizedBox(
        height: MediaQuery.sizeOf(context).height * .7,
        child: LavkooSheet(
          title: getTranslated('search_location', context),
          isScrolled: false,
          child: Column(children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
              child: CustomTextFieldWidget(
                icon: Icons.search_rounded,
                hintText: getTranslated('delivery_address_hint', context),
                inputType: TextInputType.streetAddress,
                inputAction: TextInputAction.search,
                onChanged: _write,
              ),
            ),
            Expanded(
              child: ListView(children: [
                for (final place in _found)
                  LavkooRow(
                      icon: Icons.location_on_outlined,
                      title: place.placePrediction?.text?.text ?? '',
                      onTap: () => _take(place)),
              ]),
            ),
          ]),
        ),
      );
}
