import 'package:flutter/material.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';
import 'package:syriapharmacy/features/location/controllers/location_controller.dart';
import 'package:syriapharmacy/features/location/domain/models/prediction_model.dart'
    as prediction_model;
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:provider/provider.dart';
import 'package:flutter_typeahead/flutter_typeahead.dart';

class LocationSearchDialogWidget extends StatelessWidget {
  final GoogleMapController? mapController;
  const LocationSearchDialogWidget({super.key, required this.mapController});

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final palette = look.palette;

    return SafeArea(
      child: Align(
        alignment: Alignment.topCenter,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          child: Material(
            color: palette.surface,
            borderRadius: look.cardCorners,
            clipBehavior: Clip.antiAlias,
            child: TypeAheadField(
              builder: (context, controller, focusNode) => TextField(
                controller: controller,
                textInputAction: TextInputAction.search,
                focusNode: focusNode,
                autofocus: true,
                textCapitalization: TextCapitalization.words,
                keyboardType: TextInputType.streetAddress,
                style: textRegular.copyWith(fontSize: 16, color: palette.text),
                decoration: InputDecoration(
                  hintText: getTranslated('search_location', context),
                  hintStyle: textRegular.copyWith(
                      fontSize: 16, color: palette.mutedText),
                  prefixIcon:
                      Icon(Icons.search_rounded, color: palette.mutedText),
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(vertical: 16),
                ),
              ),
              suggestionsCallback: (pattern) async {
                if (pattern.isEmpty) {
                  return <prediction_model.Suggestions>[];
                }
                return await Provider.of<LocationController>(context,
                        listen: false)
                    .searchLocation(context, pattern);
              },
              itemBuilder: (context, prediction_model.Suggestions suggestion) =>
                  ListTile(
                leading: Icon(Icons.location_on_outlined, color: palette.text),
                title: Text(suggestion.placePrediction?.text?.text ?? '',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: textRegular.copyWith(
                        fontSize: 15, color: palette.text)),
              ),
              hideOnEmpty: true,
              errorBuilder: (_, value) => const SizedBox(),
              onSelected: (prediction_model.Suggestions suggestion) {
                Provider.of<LocationController>(context, listen: false)
                    .setLocation(suggestion.placePrediction?.placeId,
                        suggestion.placePrediction?.text?.text, mapController);
                Navigator.pop(context);
              },
            ),
          ),
        ),
      ),
    );
  }
}
