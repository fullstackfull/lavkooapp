import 'package:country_code_picker/country_code_picker.dart';
import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/page/lavkoo_page.dart';
import 'package:syriapharmacy/common/page/lavkoo_parts.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/features/contact_us/controllers/contact_us_controller.dart';
import 'package:syriapharmacy/features/contact_us/domain/models/contact_us_body.dart';
import 'package:syriapharmacy/helper/velidate_check.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/features/auth/controllers/auth_controller.dart';
import 'package:syriapharmacy/features/splash/controllers/splash_controller.dart';
import 'package:syriapharmacy/main.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';
import 'package:syriapharmacy/utill/images.dart';
import 'package:syriapharmacy/common/basewidget/custom_button_widget.dart';
import 'package:syriapharmacy/common/basewidget/custom_textfield_widget.dart';
import 'package:provider/provider.dart';

class ContactUsScreen extends StatefulWidget {
  const ContactUsScreen({super.key});

  @override
  State<ContactUsScreen> createState() => _ContactUsScreenState();
}

class _ContactUsScreenState extends State<ContactUsScreen> {
  TextEditingController fullNameController = TextEditingController();
  TextEditingController emailController = TextEditingController();
  TextEditingController phoneController = TextEditingController();
  TextEditingController subjectController = TextEditingController();
  TextEditingController messageController = TextEditingController();
  final GlobalKey<FormState> contactFormKey = GlobalKey<FormState>();

  @override
  void initState() {
    super.initState();
    // A shop that has set no country of its own leaves the one that was chosen last.
    final country = Provider.of<SplashController>(context, listen: false)
        .configModel
        ?.countryCode;
    final dialCode = country == null
        ? null
        : CountryCode.fromCountryCode(country).dialCode;
    if (dialCode != null) {
      Provider.of<AuthController>(context, listen: false)
          .setCountryCode(dialCode, notify: false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = LavkooLook.of(context).palette;

    return LavkooPage(
      screen: 'shop-contact',
      title: getTranslated('contact_us', context)!,
      bottom: Consumer<ContactUsController>(
        builder: (context, profileProvider, _) => LavkooActionBar(
          child: CustomButton(
              isLoading: profileProvider.isLoading,
              buttonText: getTranslated('send_request', context),
              onTap: () {
                if (contactFormKey.currentState?.validate() ?? false) {
                  String name = fullNameController.text.trim();
                  String email = emailController.text.trim();
                  String phone = phoneController.text.trim();
                  String subject = subjectController.text.trim();
                  String message = messageController.text.trim();

                  ContactUsBody contactUsBody = ContactUsBody(
                      name: name,
                      email: email,
                      phone: phone,
                      subject: subject,
                      message: message);

                  profileProvider.contactUs(contactUsBody).then((isSuccess) {
                    if (isSuccess) {
                      Navigator.of(Get.context!).pop();
                    }
                  });
                }
              }),
        ),
      ),
      slivers: [
        SliverList.list(children: [
          LavkooPanel(
            color: palette.surfaceAlt,
            child: Row(children: [
              Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                          getTranslated('get_in_touch', context) ??
                              "Get in Touch",
                          style: tajawalBlack.copyWith(
                              fontSize: 19, height: 1.4, color: palette.text)),
                      const SizedBox(height: 4),
                      Text(
                          getTranslated('contact_us_subtitle', context) ??
                              "We would love to hear from you. Send us a message and we will respond as soon as possible.",
                          style: textRegular.copyWith(
                              fontSize: 14,
                              height: 1.6,
                              color: palette.mutedText)),
                    ]),
              ),
              const SizedBox(width: 12),
              ExcludeSemantics(
                child: Image.asset(Images.contactUsBg,
                    width: 92, height: 92, fit: BoxFit.contain),
              ),
            ]),
          ),
          LavkooPanel(
            child: Consumer<AuthController>(
              builder: (context, authProvider, _) => Form(
                key: contactFormKey,
                autovalidateMode: AutovalidateMode.disabled,
                child: Column(children: [
                  CustomTextFieldWidget(
                    controller: fullNameController,
                    required: true,
                    labelText: getTranslated('full_name', context),
                    hintText: getTranslated('enter_full_name', context),
                    validator: (value) => ValidateCheck.validateEmptyText(
                        value, 'name_is_required'),
                  ),
                  const SizedBox(height: 16),
                  CustomTextFieldWidget(
                    hintText: getTranslated('email', context),
                    required: true,
                    labelText: getTranslated('email', context),
                    controller: emailController,
                    validator: (value) => ValidateCheck.validateEmail(value),
                  ),
                  const SizedBox(height: 16),
                  CustomTextFieldWidget(
                    hintText: getTranslated('enter_mobile_number', context),
                    labelText: getTranslated('enter_mobile_number', context),
                    controller: phoneController,
                    required: true,
                    showCodePicker: true,
                    countryDialCode: authProvider.countryDialCode,
                    onCountryChanged: (CountryCode countryCode) {
                      authProvider.countryDialCode = countryCode.dialCode!;
                      authProvider.setCountryCode(countryCode.dialCode!);
                    },
                    isAmount: true,
                    inputAction: TextInputAction.next,
                    inputType: TextInputType.phone,
                    validator: (value) => ValidateCheck.validateEmptyText(
                        value, 'phone_is_required'),
                  ),
                  const SizedBox(height: 16),
                  CustomTextFieldWidget(
                    required: true,
                    labelText: getTranslated('subject', context),
                    hintText: getTranslated('subject', context),
                    controller: subjectController,
                    validator: (value) => ValidateCheck.validateEmptyText(
                        value, 'subject_is_required'),
                  ),
                  const SizedBox(height: 16),
                  CustomTextFieldWidget(
                      maxLines: 5,
                      required: true,
                      controller: messageController,
                      labelText: getTranslated('message', context),
                      hintText: getTranslated('message', context),
                      validator: (value) => ValidateCheck.validateEmptyText(
                          value, 'message_is_required')),
                ]),
              ),
            ),
          ),
        ]),
      ],
    );
  }
}
