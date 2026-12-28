import 'package:country_code_picker/country_code_picker.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/common/basewidget/custom_button_widget.dart';
import 'package:syriapharmacy/common/basewidget/custom_textfield_widget.dart';
import 'package:syriapharmacy/common/page/lavkoo_call_or_write.dart';
import 'package:syriapharmacy/common/page/lavkoo_field_group.dart';
import 'package:syriapharmacy/common/page/lavkoo_page.dart';
import 'package:syriapharmacy/features/auth/controllers/auth_controller.dart';
import 'package:syriapharmacy/features/contact_us/controllers/contact_us_controller.dart';
import 'package:syriapharmacy/features/contact_us/domain/models/contact_us_body.dart';
import 'package:syriapharmacy/features/splash/controllers/splash_controller.dart';
import 'package:syriapharmacy/helper/velidate_check.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';

/// Two ways to reach the shop at once, and a letter to it.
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
    final dialCode =
        country == null ? null : CountryCode.fromCountryCode(country).dialCode;
    if (dialCode != null) {
      Provider.of<AuthController>(context, listen: false)
          .setCountryCode(dialCode, notify: false);
    }
  }

  @override
  void dispose() {
    for (final field in [
      fullNameController,
      emailController,
      phoneController,
      subjectController,
      messageController
    ]) {
      field.dispose();
    }
    super.dispose();
  }

  Future<void> _send(ContactUsController letters) async {
    if (!(contactFormKey.currentState?.validate() ?? false)) return;
    final isSent = await letters.contactUs(ContactUsBody(
        name: fullNameController.text.trim(),
        email: emailController.text.trim(),
        phone: phoneController.text.trim(),
        subject: subjectController.text.trim(),
        message: messageController.text.trim()));
    if (isSent && mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final letters = context.watch<ContactUsController>();
    final shop = context.read<SplashController>().configModel;

    return LavkooPage(
      screen: 'shop-contact',
      title: getTranslated('contact_us', context)!,
      bottom: LavkooActionBar(
        child: CustomButton(
            isLoading: letters.isLoading,
            buttonText: getTranslated('send_request', context),
            onTap: () => _send(letters)),
      ),
      slivers: [
        SliverList.list(children: [
          if (LavkooCallOrWrite.isPossible(
              telephone: shop?.companyPhone, email: shop?.companyEmail))
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
              child: LavkooCallOrWrite(
                  telephone: shop?.companyPhone, email: shop?.companyEmail),
            ),
          Form(
            key: contactFormKey,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Column(children: [_whoWrites(), _whatIsWritten()]),
            ),
          ),
        ]),
      ],
    );
  }

  Widget _whatIsWritten() => LavkooFieldGroup(
        getTranslated('your_message', context)!,
        children: [
          CustomTextFieldWidget(
            required: true,
            labelText: getTranslated('subject', context),
            hintText: getTranslated('write_your_subject', context),
            controller: subjectController,
            capitalization: TextCapitalization.sentences,
            validator: (value) =>
                ValidateCheck.validateEmptyText(value, 'subject_is_required'),
          ),
          CustomTextFieldWidget(
              maxLines: 5,
              required: true,
              controller: messageController,
              inputType: TextInputType.multiline,
              inputAction: TextInputAction.newline,
              capitalization: TextCapitalization.sentences,
              labelText: getTranslated('message', context),
              validator: (value) => ValidateCheck.validateEmptyText(
                  value, 'message_is_required')),
        ],
      );

  Widget _whoWrites() => LavkooFieldGroup(
        getTranslated('about_you', context)!,
        children: [
          CustomTextFieldWidget(
            controller: fullNameController,
            required: true,
            capitalization: TextCapitalization.words,
            inputType: TextInputType.name,
            labelText: getTranslated('full_name', context),
            validator: (value) =>
                ValidateCheck.validateEmptyText(value, 'name_is_required'),
          ),
          CustomTextFieldWidget(
            required: true,
            inputType: TextInputType.emailAddress,
            labelText: getTranslated('email', context),
            controller: emailController,
            validator: ValidateCheck.validateEmail,
          ),
          Consumer<AuthController>(
            builder: (context, account, _) => CustomTextFieldWidget(
              labelText: getTranslated('enter_mobile_number', context),
              controller: phoneController,
              required: true,
              showCodePicker: true,
              countryDialCode: account.countryDialCode,
              onCountryChanged: (CountryCode country) {
                account.countryDialCode = country.dialCode!;
                account.setCountryCode(country.dialCode!);
              },
              isAmount: true,
              inputAction: TextInputAction.next,
              inputType: TextInputType.phone,
              validator: (value) =>
                  ValidateCheck.validateEmptyText(value, 'phone_is_required'),
            ),
          ),
        ],
      );
}
