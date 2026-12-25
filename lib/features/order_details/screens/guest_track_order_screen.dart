import 'package:country_code_picker/country_code_picker.dart';
import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/page/lavkoo_page.dart';
import 'package:syriapharmacy/common/page/lavkoo_parts.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:lottie/lottie.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_motion.dart';
import 'package:syriapharmacy/features/order_details/controllers/order_details_controller.dart';
import 'package:syriapharmacy/features/splash/controllers/splash_controller.dart';
import 'package:syriapharmacy/features/splash/domain/models/config_model.dart';
import 'package:syriapharmacy/helper/country_code_helper.dart';
import 'package:syriapharmacy/helper/route_healper.dart';
import 'package:syriapharmacy/helper/velidate_check.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';
import 'package:syriapharmacy/common/basewidget/custom_button_widget.dart';
import 'package:syriapharmacy/common/basewidget/custom_textfield_widget.dart';
import 'package:provider/provider.dart';

class GuestTrackOrderScreen extends StatefulWidget {
  final String? orderId;
  final String? phone;
  const GuestTrackOrderScreen({super.key, this.orderId, this.phone});

  @override
  State<GuestTrackOrderScreen> createState() => _GuestTrackOrderScreenState();
}

class _GuestTrackOrderScreenState extends State<GuestTrackOrderScreen> {
  String? countryCode;

  TextEditingController orderIdController = TextEditingController();
  TextEditingController phoneNumberController = TextEditingController();

  GlobalKey<FormState> formKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    if (widget.orderId != null) {
      orderIdController.text = widget.orderId ?? '';
    }

    if (widget.phone != null) {
      String countryCodee =
          CountryCodeHelper.getCountryCode(widget.phone ?? '')!;
      countryCode = countryCodee;

      String phoneNumberOnly = CountryCodeHelper.extractPhoneNumber(
          countryCode!, widget.phone ?? '');
      phoneNumberController.text = phoneNumberOnly;
    } else {
      final ConfigModel configModel =
          Provider.of<SplashController>(context, listen: false).configModel!;
      countryCode ??=
          CountryCode.fromCountryCode(configModel.countryCode!).dialCode;
    }
  }

  @override
  void dispose() {
    orderIdController.dispose();
    phoneNumberController.dispose();
    super.dispose();
  }

  void _goHome() => RouterHelper.getDashboardRoute(
      action: RouteAction.pushReplacement, page: 'home');

  Future<void> _track(OrderDetailsController tracking) async {
    FocusManager.instance.primaryFocus?.unfocus();
    String orderId = orderIdController.text.trim();
    String phone = countryCode! + phoneNumberController.text.trim();

    if (formKey.currentState?.validate() ?? false) {
      await tracking
          .trackOrder(
        orderId: orderId,
        phoneNumber: phone,
        isUpdate: true,
      )
          .then((value) async {
        if (value.response?.statusCode == 200) {
          await tracking.getTrackOrderDetailsId(orderId: orderId);

          if (context.mounted) {
            RouterHelper.getTrackingResultRoute(
              action: RouteAction.push,
              orderID: orderId,
            );
            orderIdController.text = '';
            phoneNumberController.text = '';
          }
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final tracking = context.watch<OrderDetailsController>();
    final palette = LavkooLook.of(context).palette;

    return PopScope(
      canPop: Navigator.canPop(context),
      onPopInvokedWithResult: (didPop, result) {
        if (widget.phone != null) _goHome();
      },
      child: LavkooPage(
        title: getTranslated('track_order', context)!,
        onBack: () => widget.phone != null ? _goHome() : Navigator.pop(context),
        slivers: [
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(32, 0, 32, 20),
              child: Column(children: [
                Lottie.asset('assets/lottie/truck.json',
                    controller: LavkooMotion.stillFrame(context), height: 150),
                const SizedBox(height: 12),
                Text(getTranslated('track_your_order_from_here', context)!,
                    textAlign: TextAlign.center,
                    style: textRegular.copyWith(
                        fontSize: 15, height: 1.6, color: palette.mutedText)),
              ]),
            ),
          ),
          SliverToBoxAdapter(
            child: LavkooPanel(
              padding: const EdgeInsets.all(20),
              child: Form(
                key: formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    CustomTextFieldWidget(
                        controller: orderIdController,
                        isAmount: true,
                        inputType: TextInputType.phone,
                        hintText: getTranslated('enter_order_id', context),
                        labelText: getTranslated('order_id', context),
                        required: true,
                        validator: (value) => ValidateCheck.validateEmptyText(
                            value, 'order_id_is_required')),
                    const SizedBox(height: 18),
                    CustomTextFieldWidget(
                        countryDialCode: countryCode,
                        showCodePicker: true,
                        inputType: TextInputType.phone,
                        controller: phoneNumberController,
                        inputAction: TextInputAction.done,
                        hintText: getTranslated('enter_phone_number', context),
                        required: true,
                        labelText: getTranslated('phone_number', context),
                        validator: (value) => ValidateCheck.validateEmptyText(
                            value, 'phone_number_is_required'),
                        onCountryChanged: (CountryCode value) =>
                            countryCode = value.dialCode),
                    const SizedBox(height: 22),
                    CustomButton(
                        isLoading: tracking.searching,
                        buttonText: getTranslated('track_order', context),
                        onTap: () => _track(tracking)),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
