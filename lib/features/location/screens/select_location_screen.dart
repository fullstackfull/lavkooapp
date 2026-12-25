import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/page/lavkoo_page.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';
import 'package:syriapharmacy/features/location/controllers/location_controller.dart';
import 'package:syriapharmacy/features/location/widgets/location_search_dialog_widget.dart';
import 'package:syriapharmacy/features/splash/controllers/splash_controller.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/common/basewidget/custom_button_widget.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:provider/provider.dart';

class SelectLocationScreen extends StatefulWidget {
  final GoogleMapController? googleMapController;
  const SelectLocationScreen({super.key, required this.googleMapController});
  @override
  SelectLocationScreenState createState() => SelectLocationScreenState();
}

class SelectLocationScreenState extends State<SelectLocationScreen> {
  GoogleMapController? _controller;
  final TextEditingController _locationController = TextEditingController();
  CameraPosition? _cameraPosition;

  @override
  void initState() {
    super.initState();
    Provider.of<LocationController>(context, listen: false).setPickData();
  }

  @override
  void dispose() {
    super.dispose();
    _controller!.dispose();
  }

  void _openSearchDialog(
      BuildContext context, GoogleMapController? mapController) async {
    showDialog(
        context: context,
        builder: (context) =>
            LocationSearchDialogWidget(mapController: mapController));
  }

  @override
  Widget build(BuildContext context) {
    _locationController.text =
        '${Provider.of<LocationController>(context).address.name ?? ''}, '
        '${Provider.of<LocationController>(context).address.subAdministrativeArea ?? ''}, '
        '${Provider.of<LocationController>(context).address.isoCountryCode ?? ''}';

    final look = LavkooLook.of(context);
    final palette = look.palette;
    final locationController = context.watch<LocationController>();
    final place = locationController.pickAddress;

    return Scaffold(
      backgroundColor: palette.background,
      body: Provider.of<SplashController>(context, listen: false)
                  .configModel!
                  .mapApiStatus !=
              1
          ? LavkooPage(
              title: getTranslated('select_delivery_address', context)!,
              slivers: const [])
          : Stack(children: [
              Positioned.fill(
                  child: GoogleMap(
                mapType: MapType.normal,
                initialCameraPosition: CameraPosition(
                    target: LatLng(locationController.position.latitude,
                        locationController.position.longitude),
                    zoom: 16),
                zoomControlsEnabled: false,
                compassEnabled: false,
                indoorViewEnabled: true,
                mapToolbarEnabled: true,
                onCameraIdle: () => locationController.updateMapPosition(
                    _cameraPosition, false, null, context),
                onCameraMove: ((position) => _cameraPosition = position),
                onMapCreated: (GoogleMapController controller) {
                  _controller = controller;
                },
              )),
              Center(
                child: Padding(
                  // The point of the pin stands on the place, not its middle.
                  padding: const EdgeInsets.only(bottom: 48),
                  child: IgnorePointer(
                    child: Icon(Icons.location_on,
                        color: palette.primary, size: 50),
                  ),
                ),
              ),
              if (locationController.loading)
                Center(child: CircularProgressIndicator(color: palette.accent)),
              Positioned(
                top: 0,
                left: 16,
                right: 16,
                child: SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Row(children: [
                      LavkooRoundButton(
                          icon: Icons.arrow_back_rounded,
                          label: MaterialLocalizations.of(context)
                              .backButtonTooltip,
                          onTap: () => Navigator.of(context).maybePop()),
                      const SizedBox(width: 10),
                      if (place != null)
                        Expanded(
                          child: Material(
                            color: palette.surface,
                            elevation: 2,
                            shadowColor: palette.text.withValues(alpha: .25),
                            borderRadius: look.inputCorners,
                            child: InkWell(
                              borderRadius: look.inputCorners,
                              onTap: () =>
                                  _openSearchDialog(context, _controller),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 16, vertical: 14),
                                child: Row(children: [
                                  Expanded(
                                    child: Text(
                                        place.name != null
                                            ? '${place.name ?? ''} ${place.subAdministrativeArea ?? ''} '
                                                '${place.isoCountryCode ?? ''}'
                                            : '',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: textMedium.copyWith(
                                            fontSize: 14.5,
                                            color: palette.text)),
                                  ),
                                  Icon(Icons.search_rounded,
                                      size: 22, color: palette.text),
                                ]),
                              ),
                            ),
                          ),
                        ),
                    ]),
                  ),
                ),
              ),
              Positioned(
                bottom: 0,
                right: 0,
                left: 0,
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                        child: LavkooRoundButton(
                            icon: Icons.my_location_rounded,
                            label:
                                getTranslated('use_current_location', context)!,
                            onTap: () => locationController.getCurrentLocation(
                                context, false,
                                mapController: _controller)),
                      ),
                      LavkooActionBar(
                        child: CustomButton(
                            buttonText:
                                getTranslated('select_location', context),
                            onTap: () {
                              if (widget.googleMapController != null) {
                                widget.googleMapController!.moveCamera(
                                    CameraUpdate.newCameraPosition(
                                        CameraPosition(
                                            target: LatLng(
                                                locationController
                                                    .pickPosition.latitude,
                                                locationController
                                                    .pickPosition.longitude),
                                            zoom: 16)));
                                locationController.setAddAddressData();
                              }
                              Navigator.of(context).pop();
                            }),
                      ),
                    ]),
              ),
            ]),
    );
  }
}
