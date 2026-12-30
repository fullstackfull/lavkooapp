import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:syriapharmacy/common/basewidget/custom_button_widget.dart';
import 'package:syriapharmacy/common/basewidget/custom_textfield_widget.dart';
import 'package:syriapharmacy/common/basewidget/show_custom_snakbar_widget.dart';
import 'package:syriapharmacy/common/page/lavkoo_field_group.dart';
import 'package:syriapharmacy/common/page/lavkoo_if_reached.dart';
import 'package:syriapharmacy/common/page/lavkoo_page.dart';
import 'package:syriapharmacy/common/page/lavkoo_parts.dart';
import 'package:syriapharmacy/di_container.dart' as di;
import 'package:syriapharmacy/features/auth/controllers/auth_controller.dart';
import 'package:syriapharmacy/features/auth/domain/models/signup_model.dart';
import 'package:syriapharmacy/features/auth/enums/from_page.dart';
import 'package:syriapharmacy/features/marketing/domain/models/marketing_consent_block.dart';
import 'package:syriapharmacy/features/marketing/widgets/marketing_consent_boxes_widget.dart';
import 'package:syriapharmacy/features/marketing_consent/marketing_consent_answer.dart';
import 'package:syriapharmacy/features/marketing_consent/marketing_consent_store.dart';
import 'package:syriapharmacy/features/profile/controllers/profile_contrroller.dart';
import 'package:syriapharmacy/features/profile/domain/models/profile_model.dart';
import 'package:syriapharmacy/features/profile/widgets/delete_account_bottom_sheet_widget.dart';
import 'package:syriapharmacy/features/profile/widgets/own_data_copy_row.dart';
import 'package:syriapharmacy/features/profile/widgets/profile_portrait.dart';
import 'package:syriapharmacy/features/splash/controllers/splash_controller.dart';
import 'package:syriapharmacy/features/splash/domain/models/config_model.dart';
import 'package:syriapharmacy/features/storefront/controllers/storefront_controller.dart';
import 'package:syriapharmacy/helper/image_size_checker.dart';
import 'package:syriapharmacy/helper/route_healper.dart';
import 'package:syriapharmacy/helper/velidate_check.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/main.dart';
import 'package:syriapharmacy/push_notification/storefront_topic_subscriber.dart';

class ProfileScreen1 extends StatefulWidget {
  final bool formVerification;
  const ProfileScreen1({super.key, this.formVerification = false});

  @override
  State<ProfileScreen1> createState() => _ProfileScreen1State();
}

class _ProfileScreen1State extends State<ProfileScreen1> {
  final FocusNode _fNameFocus = FocusNode();
  final FocusNode _lNameFocus = FocusNode();
  final FocusNode _emailFocus = FocusNode();
  final FocusNode _phoneFocus = FocusNode();
  final FocusNode _passwordFocus = FocusNode();
  final FocusNode _confirmPasswordFocus = FocusNode();
  final FocusNode _presentPasswordFocus = FocusNode();

  final TextEditingController _firstNameController = TextEditingController();
  final TextEditingController _lastNameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _confirmPasswordController =
      TextEditingController();
  final TextEditingController _presentPasswordController =
      TextEditingController();

  /// What the shop said when it wanted the present password. It names the other way too, for an account that was opened without one.
  String? _whyThePresentPassword;

  bool isMailChanged = false;
  bool isPhoneChanged = false;

  File? file;
  final GlobalKey<FormState> _form = GlobalKey<FormState>();

  /// The marketing channels ticked on this screen, and null until the customer touches a box: what is shown until then is what the
  /// profile answer says they HOLD. On this screen an unticked box is a WITHDRAWAL, so an answer nobody gave is never sent.
  Set<String>? _marketingChoice;

  MarketingConsentBlock? get _asked =>
      Provider.of<SplashController>(Get.context!, listen: false)
          .configModel
          ?.marketingConsent;

  /// The fields to post, or nothing at all: nothing when the shop asks nothing, and nothing until the customer has touched a box.
  Map<String, String> _marketingAnswer() {
    final Set<String>? ticked = _marketingChoice;

    return ticked == null
        ? const <String, String>{}
        : _asked?.answer(ticked) ?? const <String, String>{};
  }

  /// The device's OWN record of the answer just saved, through the one writer the consent sheet uses: the device store decides whether
  /// this device is on a market's marketing topic, so a push grant that reached only the server would be one the device never acts on.
  /// Keyed by CHANNEL and not by the server's field name, because the device's store is.
  Future<void> _recordTheAnswerOnThisDeviceToo() async {
    final Set<String>? ticked = _marketingChoice;
    final MarketingConsentBlock? asked = _asked;
    if (ticked == null || asked == null) {
      return;
    }

    final String market =
        Provider.of<StorefrontController>(Get.context!, listen: false)
            .current
            .code;

    await MarketingConsentAnswer.recordAll(
      store: MarketingConsentStore(await SharedPreferences.getInstance()),
      topics: di.sl<StorefrontTopicSubscriber>(),
      market: market,
      byChannel: <String, bool>{
        for (final String channel in asked.channels)
          channel: ticked.contains(channel),
      },
    );
  }

  void _choose() async {
    final pickedFile = await ImageValidationHelper.validateAndPickImage(
        source: ImageSource.gallery, context: context);

    if (pickedFile != null) {
      setState(() => file = File(pickedFile.path));
    }
  }

  bool _isUnchanged(ProfileModel user) =>
      user.fName == _firstNameController.text &&
      user.lName == _lastNameController.text &&
      user.phone == _phoneController.text &&
      user.email == _emailController.text &&
      file == null &&
      _marketingChoice == null &&
      _passwordController.text.isEmpty &&
      _confirmPasswordController.text.isEmpty;

  Future<void> _updateUserAccount() async {
    final account = Provider.of<ProfileController>(context, listen: false);
    final user = account.userInfoModel!;
    if (_isUnchanged(user)) {
      showCustomSnackBarWidget(
          getTranslated('change_something_to_update', context), context,
          snackBarType: SnackBarType.warning);
      return;
    }
    if (!(_form.currentState?.validate() ?? false)) return;

    final (first, last, number, address) =
        (user.fName, user.lName, user.phone, user.email);
    user
      ..method = 'put'
      ..fName = _firstNameController.text
      ..lName = _lastNameController.text
      ..phone = _phoneController.text
      ..email = _emailController.text;
    final response = await account.updateUserInfo(
      user,
      _passwordController.text,
      file,
      Provider.of<AuthController>(context, listen: false).getUserToken(),
      marketingConsent: _marketingAnswer(),
      presentPassword: _presentPasswordController.text,
    );
    if (!response.isSuccess) {
      // Nothing was saved, so nothing is held as saved: the next press sends it again.
      user
        ..fName = first
        ..lName = last
        ..phone = number
        ..email = address;
      if (account.wantsThePresentPassword && mounted) {
        setState(() => _whyThePresentPassword = response.message);
        _presentPasswordFocus.requestFocus();
      }
      showCustomSnackBarWidget(response.message ?? '', Get.context!,
          snackBarType: SnackBarType.error);
      return;
    }
    await _recordTheAnswerOnThisDeviceToo();
    account.getUserInfo(Get.context!);
    showCustomSnackBarWidget(
        getTranslated('profile_info_updated_successfully', Get.context!),
        Get.context!,
        snackBarType: SnackBarType.success);
    if (!mounted) return;
    _passwordController.clear();
    _confirmPasswordController.clear();
    _presentPasswordController.clear();
    setState(() => _whyThePresentPassword = null);
  }

  String? _faultOfPassword(String? written) {
    final length = (written ?? '').trim().length;
    return length == 0 || length >= 8
        ? null
        : getTranslated('minimum_password_is_8_character', context);
  }

  String? _faultOfRepeat(String? written) =>
      (written ?? '').trim() == _passwordController.text.trim()
          ? null
          : getTranslated('confirm_password_not_matched', context);

  bool _isFilled = false;

  /// What the shop keeps of the customer goes into the fields once. A redraw, of the look or of a picture that was chosen, leaves what is
  /// being typed alone.
  void _fill(ProfileModel user) {
    if (_isFilled) return;
    _isFilled = true;
    _firstNameController.text = user.fName ?? '';
    _lastNameController.text = user.lName ?? '';
    _emailController.text = user.email ?? '';
    _phoneController.text = user.phone ?? '';
  }

  void _askForCode(ConfigModel config, SignUpModel to, String way) =>
      Provider.of<AuthController>(context, listen: false).sendVerificationCode(
          config, to,
          type: way, fromPage: FromPage.profile);

  @override
  Widget build(BuildContext context) {
    final config = context.read<SplashController>().configModel;
    final profile = context.watch<ProfileController>();
    final user = profile.userInfoModel;
    if (user != null) _fill(user);

    return PopScope(
      canPop: Navigator.canPop(context),
      onPopInvokedWithResult: (didPop, result) async {
        if (widget.formVerification) {
          RouterHelper.getDashboardRoute(
              action: RouteAction.pushNamedAndRemoveUntil);
        }
      },
      child: LavkooPage(
        screen: 'shop-account',
        title: getTranslated('profile', context)!,
        onBack: () {
          if (Navigator.of(context).canPop()) {
            Navigator.of(context).pop();
          } else {
            RouterHelper.getDashboardRoute(
                action: RouteAction.pushNamedAndRemoveUntil);
          }
        },
        bottom: user == null
            ? null
            : LavkooActionBar(
                child: CustomButton(
                    isLoading: profile.isLoading,
                    onTap: profile.isLoading ? null : _updateUserAccount,
                    buttonText: getTranslated('update_profile', context))),
        slivers: [
          SliverToBoxAdapter(
            child: user == null
                ? const LavkooIfReached(child: ProfileBones())
                : Form(
                    key: _form,
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          ProfilePortrait(
                              user: user, chosen: file, onChange: _choose),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 20),
                            child: _fields(user, config),
                          ),
                          const OwnDataCopyRow(),
                          LavkooRow(
                            icon: Icons.person_remove_outlined,
                            title: getTranslated('delete_account', context)!,
                            isDanger: true,
                            onTap: () => showModalBottomSheet(
                              isScrollControlled: true,
                              backgroundColor: Colors.transparent,
                              context: context,
                              builder: (_) => DeleteAccountBottomSheet(
                                  customerId: profile.userID),
                            ),
                          ),
                        ]),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _fields(ProfileModel user, ConfigModel? config) {
    final asksForMail = config?.customerVerification?.email != 0;
    final asksForPhone = config?.customerVerification?.phone != 0;
    final hasMail = user.emailVerifiedAt != null;
    final hasPhone = user.isPhoneVerified != 0;

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      LavkooFieldGroup(getTranslated('who_you_are', context)!, children: [
        CustomTextFieldWidget(
          labelText: getTranslated('first_name', context),
          inputType: TextInputType.name,
          focusNode: _fNameFocus,
          nextFocus: _lNameFocus,
          controller: _firstNameController,
          validator: (written) => ValidateCheck.validateEmptyText(
              written, 'first_name_is_required'),
        ),
        CustomTextFieldWidget(
          labelText: getTranslated('last_name', context),
          inputType: TextInputType.name,
          focusNode: _lNameFocus,
          nextFocus: _emailFocus,
          controller: _lastNameController,
          validator: (written) =>
              ValidateCheck.validateEmptyText(written, 'last_name_is_required'),
        ),
      ]),
      LavkooFieldGroup(getTranslated('how_we_reach_you', context)!, children: [
        CustomTextFieldWidget(
          isEnabled: !asksForMail || !hasMail,
          labelText: getTranslated('email', context),
          inputType: TextInputType.emailAddress,
          focusNode: _emailFocus,
          nextFocus: _phoneFocus,
          controller: _emailController,
          validator: (written) =>
              ValidateCheck.validateEmptyText(written, 'email_is_required'),
          suffix: isMailChanged || !asksForMail
              ? null
              : ProfileProof(
                  isProved: hasMail,
                  whenNot: 'email_not_verified',
                  onProve: () => _askForCode(
                      config!,
                      SignUpModel(email: _emailController.text.trim()),
                      'email'),
                ),
          onChanged: (value) =>
              setState(() => isMailChanged = user.email != value),
        ),
        CustomTextFieldWidget(
          isEnabled: !asksForPhone || !hasPhone,
          labelText: getTranslated('phone', context),
          inputType: TextInputType.phone,
          focusNode: _phoneFocus,
          nextFocus: _passwordFocus,
          controller: _phoneController,
          validator: (written) => ValidateCheck.validateEmptyText(
              written, 'phone_must_be_required'),
          suffix: isPhoneChanged || !asksForPhone
              ? null
              : ProfileProof(
                  isProved: hasPhone,
                  whenNot: 'phone_number_not_verified',
                  onProve: () => _askForCode(
                      config!,
                      SignUpModel(phone: _phoneController.text.trim()),
                      'phone'),
                ),
          onChanged: (value) =>
              setState(() => isPhoneChanged = user.phone != value),
        ),
      ]),
      LavkooFieldGroup(getTranslated('new_password', context)!,
          note: getTranslated('only_to_change_the_password', context),
          children: [
            CustomTextFieldWidget(
              isPassword: true,
              labelText: getTranslated('password', context),
              hintText: getTranslated('minimum_password_length', context),
              controller: _passwordController,
              focusNode: _passwordFocus,
              nextFocus: _confirmPasswordFocus,
              validator: _faultOfPassword,
            ),
            CustomTextFieldWidget(
              labelText: getTranslated('confirm_password', context),
              isPassword: true,
              controller: _confirmPasswordController,
              focusNode: _confirmPasswordFocus,
              inputAction: TextInputAction.done,
              validator: _faultOfRepeat,
            ),
          ]),
      if (_whyThePresentPassword != null)
        LavkooFieldGroup(getTranslated('present_password', context)!,
            note: _whyThePresentPassword,
            children: [
              CustomTextFieldWidget(
                isPassword: true,
                labelText: getTranslated('present_password', context),
                controller: _presentPasswordController,
                focusNode: _presentPasswordFocus,
                inputAction: TextInputAction.done,
              ),
            ]),
      // What the shop asks about marketing, and nothing when it asks nothing.
      MarketingConsentBoxes(
        block: config?.marketingConsent,
        ticked: _marketingChoice ?? user.marketingConsentHeld,
        onChanged: (Set<String> ticked) =>
            setState(() => _marketingChoice = ticked),
      ),
      const SizedBox(height: 6),
    ]);
  }
}
