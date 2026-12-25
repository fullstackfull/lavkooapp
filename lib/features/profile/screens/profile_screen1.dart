import 'dart:io';
import 'package:flutter/material.dart';
import 'package:syriapharmacy/features/media_guidance/media_guidance_widget.dart';
import 'package:syriapharmacy/common/page/lavkoo_page.dart';
import 'package:syriapharmacy/common/page/lavkoo_parts.dart';
import 'package:syriapharmacy/common/page/lavkoo_skeleton.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/common/basewidget/custom_button_widget.dart';
import 'package:syriapharmacy/common/basewidget/custom_image_widget.dart';
import 'package:syriapharmacy/common/basewidget/custom_textfield_widget.dart';
import 'package:syriapharmacy/common/basewidget/show_custom_snakbar_widget.dart';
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
import 'package:syriapharmacy/features/splash/controllers/splash_controller.dart';
import 'package:syriapharmacy/features/storefront/controllers/storefront_controller.dart';
import 'package:syriapharmacy/helper/image_size_checker.dart';
import 'package:syriapharmacy/helper/route_healper.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/main.dart';
import 'package:syriapharmacy/push_notification/storefront_topic_subscriber.dart';
import 'package:syriapharmacy/utill/images.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:provider/provider.dart';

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
  final FocusNode _addressFocus = FocusNode();
  final FocusNode _passwordFocus = FocusNode();
  final FocusNode _confirmPasswordFocus = FocusNode();

  final TextEditingController _firstNameController = TextEditingController();
  final TextEditingController _lastNameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _confirmPasswordController =
      TextEditingController();

  bool isMailChanged = false;
  bool isPhoneChanged = false;

  File? file;
  final picker = ImagePicker();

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
      setState(() {
        file = File(pickedFile.path);
      });
    }
  }

  final phoneToolTipKey = GlobalKey<State<Tooltip>>();
  final emailToolTipKey = GlobalKey<State<Tooltip>>();

  Future<void> _updateUserAccount() async {
    String firstName = _firstNameController.text.trim();
    String lastName = _lastNameController.text.trim();
    String email = _emailController.text.trim();
    String phoneNumber = _phoneController.text.trim();
    String password = _passwordController.text.trim();
    String confirmPassword = _confirmPasswordController.text.trim();

    if (Provider.of<ProfileController>(context, listen: false)
                .userInfoModel!
                .fName ==
            _firstNameController.text &&
        Provider.of<ProfileController>(context, listen: false)
                .userInfoModel!
                .lName ==
            _lastNameController.text &&
        Provider.of<ProfileController>(context, listen: false)
                .userInfoModel!
                .phone ==
            _phoneController.text &&
        Provider.of<ProfileController>(context, listen: false)
                .userInfoModel!
                .email ==
            _emailController.text &&
        file == null &&
        _marketingChoice == null &&
        _passwordController.text.isEmpty &&
        _confirmPasswordController.text.isEmpty) {
      showCustomSnackBarWidget(
          getTranslated('change_something_to_update', context), context,
          snackBarType: SnackBarType.warning);
    } else if (firstName.isEmpty) {
      showCustomSnackBarWidget(
          getTranslated('first_name_is_required', context), context,
          snackBarType: SnackBarType.warning);
    } else if (lastName.isEmpty) {
      showCustomSnackBarWidget(
          getTranslated('last_name_is_required', context), context,
          snackBarType: SnackBarType.warning);
    } else if (email.isEmpty) {
      showCustomSnackBarWidget(
          getTranslated('email_is_required', context), context,
          snackBarType: SnackBarType.warning);
    } else if (phoneNumber.isEmpty) {
      showCustomSnackBarWidget(
          getTranslated('phone_must_be_required', context), context,
          snackBarType: SnackBarType.warning);
    } else if ((password.isNotEmpty && password.length < 8) ||
        (confirmPassword.isNotEmpty && confirmPassword.length < 8)) {
      showCustomSnackBarWidget(
          getTranslated('minimum_password_is_8_character', context), context,
          snackBarType: SnackBarType.warning);
    } else if (password != confirmPassword) {
      showCustomSnackBarWidget(
          getTranslated('confirm_password_not_matched', context), context,
          snackBarType: SnackBarType.warning);
    } else {
      ProfileModel updateUserInfoModel =
          Provider.of<ProfileController>(context, listen: false).userInfoModel!;
      updateUserInfoModel.method = 'put';
      updateUserInfoModel.fName = _firstNameController.text;
      updateUserInfoModel.lName = _lastNameController.text;
      updateUserInfoModel.phone = _phoneController.text;
      updateUserInfoModel.email = _emailController.text;
      String pass = _passwordController.text;

      await Provider.of<ProfileController>(context, listen: false)
          .updateUserInfo(
        updateUserInfoModel,
        pass,
        file,
        Provider.of<AuthController>(context, listen: false).getUserToken(),
        marketingConsent: _marketingAnswer(),
      )
          .then((response) async {
        if (response.isSuccess) {
          await _recordTheAnswerOnThisDeviceToo();
          Provider.of<ProfileController>(Get.context!, listen: false)
              .getUserInfo(Get.context!);
          showCustomSnackBarWidget(
              getTranslated('profile_info_updated_successfully', Get.context!),
              Get.context!,
              snackBarType: SnackBarType.success);
          if (!mounted) {
            return;
          }
          _passwordController.clear();
          _confirmPasswordController.clear();
          setState(() {});
        } else {
          showCustomSnackBarWidget(response.message ?? '', Get.context!,
              snackBarType: SnackBarType.error);
        }
      });
    }
  }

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

  @override
  Widget build(BuildContext context) {
    final config = context.read<SplashController>().configModel;
    final authController = context.watch<AuthController>();
    final profile = context.watch<ProfileController>();
    final look = LavkooLook.of(context);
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
        subtitle: user?.email,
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
          if (user == null)
            const SliverToBoxAdapter(child: LavkooSkeleton(count: 3))
          else
            SliverList.list(children: [
              Center(child: _picture(look, user)),
              const Padding(
                padding: EdgeInsets.fromLTRB(24, 10, 24, 0),
                child: MediaGuidanceWidget(
                    of: 'person', textAlign: TextAlign.center),
              ),
              const SizedBox(height: 22),
              LavkooPanel(
                title: getTranslated('personal_info', context),
                icon: Icons.badge_outlined,
                child: Column(children: [
                  CustomTextFieldWidget(
                                      labelText:
                                          getTranslated('first_name', context),
                                      inputType: TextInputType.name,
                                      focusNode: _fNameFocus,
                                      nextFocus: _lNameFocus,
                                      hintText:
                                          profile.userInfoModel?.fName ?? '',
                                      controller: _firstNameController,
                                    ),
 const SizedBox(height: 16),
CustomTextFieldWidget(
                                      labelText:
                                          getTranslated('last_name', context),
                                      inputType: TextInputType.name,
                                      focusNode: _lNameFocus,
                                      nextFocus: _emailFocus,
                                      hintText: profile.userInfoModel?.lName,
                                      controller: _lastNameController,
                                    ),
 const SizedBox(height: 16),
CustomTextFieldWidget(
                                      isEnabled:
                                          config?.customerVerification?.email ==
                                                  0 ||
                                              profile.userInfoModel
                                                      ?.emailVerifiedAt ==
                                                  null,
                                      labelText:
                                          getTranslated('email', context),
                                      inputType: TextInputType.emailAddress,
                                      focusNode: _emailFocus,
                                      nextFocus: _phoneFocus,
                                      hintText:
                                          profile.userInfoModel?.email ?? '',
                                      controller: _emailController,
                                      isToolTipSuffix: (isMailChanged ||
                                              (config?.customerVerification
                                                      ?.email ==
                                                  0))
                                          ? false
                                          : true,
                                      suffixIcon: (isMailChanged ||
                                              (config?.customerVerification
                                                      ?.email ==
                                                  0))
                                          ? null
                                          : (config?.customerVerification
                                                          ?.email ==
                                                      1 &&
                                                  profile.userInfoModel
                                                          ?.emailVerifiedAt ==
                                                      null)
                                              ? Images.notVerifiedSvg
                                              : Images.verifiedSvg,
                                      toolTipMessage: (config
                                                      ?.customerVerification
                                                      ?.email ==
                                                  1 &&
                                              profile.userInfoModel
                                                      ?.emailVerifiedAt ==
                                                  null)
                                          ? getTranslated(
                                              'email_not_verified', context)!
                                          : '',
                                      toolTipKey: emailToolTipKey,
                                      suffixOnTap: () {
                                        if (profile.userInfoModel
                                                ?.emailVerifiedAt ==
                                            null) {
                                          SignUpModel signUpModel = SignUpModel(
                                            email: _emailController.text.trim(),
                                          );
                                          authController.sendVerificationCode(
                                              config!, signUpModel,
                                              type: 'email',
                                              fromPage: FromPage.profile);
                                        }
                                      },
                                      onChanged: (value) {
                                        if (profile.userInfoModel?.email !=
                                            value) {
                                          setState(() => isMailChanged = true);
                                        } else if (isMailChanged &&
                                            profile.userInfoModel?.email ==
                                                value) {
                                          setState(() => isMailChanged = false);
                                        }
                                      },
                                    ),
 const SizedBox(height: 16),
CustomTextFieldWidget(
                                      isEnabled:
                                          config?.customerVerification?.phone ==
                                                  0 ||
                                              profile.userInfoModel
                                                      ?.isPhoneVerified ==
                                                  0,
                                      labelText:
                                          getTranslated('phone', context),
                                      inputType: TextInputType.phone,
                                      focusNode: _phoneFocus,
                                      hintText:
                                          profile.userInfoModel?.phone ?? "",
                                      nextFocus: _addressFocus,
                                      controller: _phoneController,
                                      toolTipKey: phoneToolTipKey,
                                      isToolTipSuffix: (isPhoneChanged ||
                                              (config?.customerVerification
                                                      ?.phone ==
                                                  0))
                                          ? false
                                          : true,
                                      toolTipMessage: (profile.userInfoModel
                                                      ?.isPhoneVerified ==
                                                  0 &&
                                              config?.customerVerification
                                                      ?.phone ==
                                                  1)
                                          ? getTranslated(
                                              'phone_number_not_verified',
                                              context)!
                                          : '',
                                      suffixIcon: (isPhoneChanged ||
                                              (config?.customerVerification
                                                      ?.phone ==
                                                  0))
                                          ? null
                                          : config?.customerVerification
                                                          ?.phone ==
                                                      1 &&
                                                  profile.userInfoModel
                                                          ?.isPhoneVerified ==
                                                      0
                                              ? Images.notVerifiedSvg
                                              : Images.verifiedSvg,
                                      suffixOnTap: () {
                                        if (profile.userInfoModel
                                                ?.isPhoneVerified ==
                                            0) {
                                          final configModel =
                                              Provider.of<SplashController>(
                                                      context,
                                                      listen: false)
                                                  .configModel;
                                          SignUpModel signUpModel = SignUpModel(
                                            phone: _phoneController.text.trim(),
                                          );
                                          authController.sendVerificationCode(
                                              configModel!, signUpModel,
                                              type: 'phone',
                                              fromPage: FromPage.profile);
                                        }
                                      },
                                      isAmount: true,
                                      onChanged: (value) {
                                        if (profile.userInfoModel?.phone !=
                                            value) {
                                          setState(() => isPhoneChanged = true);
                                        } else if (isPhoneChanged &&
                                            profile.userInfoModel?.phone ==
                                                value) {
                                          setState(
                                              () => isPhoneChanged = false);
                                        }
                                      },
                                    ),
                ]),
              ),
              LavkooPanel(
                title: getTranslated('password', context),
                icon: Icons.lock_outline_rounded,
                child: Column(children: [
                  CustomTextFieldWidget(
                                        isPassword: true,
                                        labelText:
                                            getTranslated('password', context),
                                        hintText: getTranslated(
                                            'enter_7_plus_character', context),
                                        controller: _passwordController,
                                        focusNode: _passwordFocus,
                                        nextFocus: _confirmPasswordFocus,
                                        inputAction: TextInputAction.next),
 const SizedBox(height: 16),
CustomTextFieldWidget(
                                        labelText: getTranslated(
                                            'confirm_password', context),
                                        hintText: getTranslated(
                                            'enter_7_plus_character', context),
                                        isPassword: true,
                                        controller: _confirmPasswordController,
                                        focusNode: _confirmPasswordFocus,
                                        inputAction: TextInputAction.done),
                ]),
              ),
              // What the shop asks about marketing, and nothing when it asks nothing.
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: MarketingConsentBoxes(
                  block: config?.marketingConsent,
                  ticked: _marketingChoice ?? user.marketingConsentHeld,
                  onChanged: (Set<String> ticked) =>
                      setState(() => _marketingChoice = ticked),
                ),
              ),
              LavkooRows(children: [
                LavkooRow(
                  icon: Icons.delete_outline_rounded,
                  title: getTranslated('delete_account', context)!,
                  isDanger: true,
                  onTap: () => showModalBottomSheet(
                    backgroundColor: Colors.transparent,
                    context: context,
                    builder: (_) =>
                        DeleteAccountBottomSheet(customerId: profile.userID),
                  ),
                ),
              ]),
            ]),
        ],
      ),
    );
  }

  Widget _picture(LavkooLook look, ProfileModel user) {
    const size = 112.0;
    final palette = look.palette;

    return Semantics(
      button: true,
      label: getTranslated('choose_from_gallery', context) ??
          getTranslated('profile', context),
      excludeSemantics: true,
      child: GestureDetector(
        onTap: _choose,
        child: Stack(clipBehavior: Clip.none, children: [
          Container(
            width: size,
            height: size,
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
                color: palette.surface,
                shape: BoxShape.circle,
                border: Border.all(color: palette.accent, width: 2)),
            child: ClipOval(
              child: file == null
                  ? CustomImageWidget(
                      image: user.imageFullUrl?.path ?? '',
                      fit: BoxFit.cover,
                      placeholder: Images.guestProfile)
                  : Image.file(file!, fit: BoxFit.cover),
            ),
          ),
          PositionedDirectional(
            end: -2,
            bottom: 0,
            child: Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                  color: palette.primary,
                  shape: BoxShape.circle,
                  border: Border.all(color: palette.background, width: 3)),
              child: Icon(Icons.photo_camera_outlined,
                  size: 17, color: palette.onPrimary),
            ),
          ),
        ]),
      ),
    );
  }
}
