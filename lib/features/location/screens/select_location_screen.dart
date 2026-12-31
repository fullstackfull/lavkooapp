import 'package:flutter/material.dart';
import 'package:geocoding/geocoding.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/common/basewidget/custom_button_widget.dart';
import 'package:syriapharmacy/common/page/lavkoo_empty.dart';
import 'package:syriapharmacy/common/page/lavkoo_page.dart';
import 'package:syriapharmacy/common/page/lavkoo_round_glass.dart';
import 'package:syriapharmacy/features/location/controllers/location_controller.dart';
import 'package:syriapharmacy/features/location/map_key.dart';
import 'package:syriapharmacy/features/location/widgets/location_search_dialog_widget.dart';
import 'package:syriapharmacy/features/splash/controllers/splash_controller.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_outline.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_pane.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_rings.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_scene.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

class SelectLocationScreen extends StatefulWidget {
  final GoogleMapController? googleMapController;
  const SelectLocationScreen({super.key, required this.googleMapController});
  @override
  SelectLocationScreenState createState() => SelectLocationScreenState();
}

class SelectLocationScreenState extends State<SelectLocationScreen> {
  GoogleMapController? _controller;
  CameraPosition? _cameraPosition;

  @override
  void initState() {
    super.initState();
    Provider.of<LocationController>(context, listen: false).setPickData();
    _lookForTheKey();
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  /// Taken for granted until the phone says otherwise, so that a map with its key is there at once.
  bool _hasKey = true;

  Future<void> _lookForTheKey() async {
    final bool isThere = await MapKey.isThere();
    if (mounted && !isThere) setState(() => _hasKey = false);
  }

  void _search() => showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (_) => LocationSearchDialogWidget(mapController: _controller),
      );

  void _take(LocationController location) {
    final map = widget.googleMapController;
    if (map != null) {
      map.moveCamera(CameraUpdate.newCameraPosition(CameraPosition(
          target: LatLng(
              location.pickPosition.latitude, location.pickPosition.longitude),
          zoom: 16)));
      location.setAddAddressData();
    }
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final palette = LavkooLook.of(context).palette;
    final location = context.watch<LocationController>();

    if (context.read<SplashController>().configModel!.mapApiStatus != 1 ||
        !_hasKey) {
      return LavkooPage(
          title: getTranslated('select_delivery_address', context)!,
          slivers: [
            SliverFillRemaining(
              hasScrollBody: false,
              child: LavkooEmpty(
                  scene: LavkooScene.pin,
                  title: getTranslated('no_map_here', context)!),
            ),
          ]);
    }

    return Scaffold(
      backgroundColor: palette.background,
      body: Stack(children: [
        Positioned.fill(
            child: GoogleMap(
          mapType: MapType.normal,
          initialCameraPosition: CameraPosition(
              target: LatLng(
                  location.position.latitude, location.position.longitude),
              zoom: 16),
          zoomControlsEnabled: false,
          compassEnabled: false,
          indoorViewEnabled: true,
          mapToolbarEnabled: true,
          onCameraIdle: () =>
              location.updateMapPosition(_cameraPosition, false, null, context),
          onCameraMove: (position) => _cameraPosition = position,
          onMapCreated: (controller) => _controller = controller,
        )),
        const Center(
          child: Padding(
            // The point of the pin stands on the place, not its middle.
            padding: EdgeInsets.only(bottom: 74),
            child: IgnorePointer(
                child: LavkooStill(LavkooScene.pin, size: 92, hasHalo: false)),
          ),
        ),
        PositionedDirectional(
          top: 0,
          start: 12,
          end: 12,
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Row(children: [
                LavkooRoundButton(
                    icon: Icons.arrow_back_rounded,
                    label: MaterialLocalizations.of(context).backButtonTooltip,
                    onTap: () => Navigator.of(context).maybePop()),
                const Spacer(),
                LavkooRoundButton(
                    icon: Icons.my_location_rounded,
                    label: getTranslated('use_current_location', context)!,
                    onTap: () => location.getCurrentLocation(context, false,
                        mapController: _controller)),
              ]),
            ),
          ),
        ),
        Positioned(
          bottom: 0,
          right: 0,
          left: 0,
          child: _FoundPlace(
              isLooking: location.loading,
              place: location.pickAddress,
              onSearch: _search,
              onTake: () => _take(location)),
        ),
      ]),
    );
  }
}

/// What the pin stands on, in words, and the button that takes it.
class _FoundPlace extends StatelessWidget {
  const _FoundPlace(
      {required this.isLooking,
      required this.place,
      required this.onSearch,
      required this.onTake});

  final bool isLooking;
  final Placemark? place;
  final VoidCallback onSearch;
  final VoidCallback onTake;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final street = [
      place?.name,
      place?.subAdministrativeArea,
      place?.isoCountryCode
    ].where((part) => part != null && part.isNotEmpty).join(' ');

    return LavkooPane(
      kind: PaneKind.solid,
      isUnderLamp: true,
      outline:
          RoundOutline(BorderRadius.vertical(top: look.stageCorners.topLeft)),
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
      child: SafeArea(
        top: false,
        minimum: const EdgeInsets.only(bottom: 16),
        child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 60),
                child: Row(children: [
                  Expanded(
                    child: isLooking
                        ? const Align(
                            alignment: AlignmentDirectional.centerStart,
                            child: LavkooRings(width: 48))
                        : Text(
                            street.isEmpty
                                ? getTranslated('move_the_map', context)!
                                : street,
                            maxLines: 3,
                            style: tajawalBlack.copyWith(
                                fontSize: 20,
                                height: 1.35,
                                color: look.palette.text)),
                  ),
                  const SizedBox(width: 12),
                  LavkooRoundGlass(
                      icon: Icons.search_rounded,
                      label: getTranslated('search_location', context)!,
                      onTap: onSearch),
                ]),
              ),
              const SizedBox(height: 14),
              CustomButton(
                  buttonText: getTranslated('select_location', context),
                  onTap: isLooking ? null : onTake),
            ]),
      ),
    );
  }
}
