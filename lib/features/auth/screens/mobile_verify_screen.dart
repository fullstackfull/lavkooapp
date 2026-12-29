import 'package:country_code_picker/country_code_picker.dart';
import 'package:flutter/material.dart';
import 'package:syriapharmacy/features/auth/widgets/door.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/features/auth/controllers/auth_controller.dart';
import 'package:syriapharmacy/features/splash/controllers/splash_controller.dart';
import 'package:syriapharmacy/common/basewidget/custom_button_widget.dart';
import 'package:syriapharmacy/common/basewidget/show_custom_snakbar_widget.dart';
import 'package:syriapharmacy/common/basewidget/custom_textfield_widget.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/helper/velidate_check.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_scene.dart';

class MobileVerificationScreen extends StatefulWidget {
  final String tempToken;
  const MobileVerificationScreen(this.tempToken, {super.key});

  @override
  MobileVerificationScreenState createState() =>
      MobileVerificationScreenState();
}

class MobileVerificationScreenState extends State<MobileVerificationScreen> {
  final TextEditingController _numberController = TextEditingController();
  final GlobalKey<FormState> _form = GlobalKey<FormState>();
  final FocusNode _numberFocus = FocusNode();
  String? _countryDialCode;

  @override
  void initState() {
    super.initState();
    _countryDialCode = CountryCode.fromCountryCode(
            Provider.of<SplashController>(context, listen: false)
                    .configModel
                    ?.countryCode ??
                'BD')
        .dialCode;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final number = ModalRoute.of(context)?.settings.arguments;
    if (number is String && _numberController.text.isEmpty) {
      _numberController.text = number;
    }
  }

  @override
  void dispose() {
    _numberController.dispose();
    _numberFocus.dispose();
    super.dispose();
  }

  Future<void> _sendTheCode(AuthController account) async {
    if (!(_form.currentState?.validate() ?? false)) return;

    final number = '${_countryDialCode ?? ''}${_numberController.text.trim()}';
    final answer = await account.sendOtpToPhone(number, widget.tempToken);
    if (answer.isSuccess) {
      account.updatePhone(number);
    } else if (mounted) {
      showCustomSnackBarWidget(
          getTranslated('phone_number_already_exist', context), context,
          snackBarType: SnackBarType.error);
    }
  }

  @override
  Widget build(BuildContext context) => Consumer<AuthController>(
        builder: (context, account, _) => ValueListenableBuilder(
          valueListenable: _numberController,
          builder: (context, written, form) => Door(
            title: getTranslated('mobile_verification', context)!,
            note: getTranslated('a_code_will_be_sent', context),
            object: LavkooScene.chat,
            opening: written.text.trim().length > 6 ? .5 : 0,
            onBack: Navigator.canPop(context)
                ? () => Navigator.maybePop(context)
                : null,
            child: form!,
          ),
          child: Form(
            key: _form,
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  CustomTextFieldWidget(
                    showCodePicker: true,
                    countryDialCode: _countryDialCode,
                    onCountryChanged: (CountryCode country) =>
                        _countryDialCode = country.dialCode,
                    labelText: getTranslated('mobile_number', context),
                    hintText: getTranslated('number_hint', context),
                    controller: _numberController,
                    focusNode: _numberFocus,
                    inputAction: TextInputAction.done,
                    inputType: TextInputType.phone,
                    validator: (written) => ValidateCheck.validateEmptyText(
                        written, 'enter_phone_number'),
                  ),
                  const SizedBox(height: 18),
                  CustomButton(
                    isLoading: account.isPhoneNumberVerificationButtonLoading,
                    buttonText: getTranslated('continue', context)?.trim(),
                    onTap: account.isPhoneNumberVerificationButtonLoading
                        ? null
                        : () => _sendTheCode(account),
                  ),
                ]),
          ),
        ),
      );
}
