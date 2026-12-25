import 'package:syriapharmacy/theme/custom_theme_colors.dart';
import 'package:syriapharmacy/features/splash/controllers/splash_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:syriapharmacy/di_container.dart' as di;
import 'package:syriapharmacy/features/marketing_consent/marketing_consent_answer.dart';
import 'package:syriapharmacy/features/marketing_consent/marketing_consent_store.dart';
import 'package:syriapharmacy/features/storefront/controllers/storefront_controller.dart';
import 'package:syriapharmacy/push_notification/storefront_topic_subscriber.dart';
import 'package:syriapharmacy/features/marketing/widgets/marketing_consent_boxes_widget.dart';
import 'package:syriapharmacy/features/marketing/domain/models/marketing_consent_block.dart';
import 'dart:io';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/basewidget/custom_image_widget.dart';
import 'package:syriapharmacy/features/profile/controllers/profile_contrroller.dart';
import 'package:syriapharmacy/features/profile/domain/models/profile_model.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/features/auth/controllers/auth_controller.dart';
import 'package:syriapharmacy/main.dart';
import 'package:syriapharmacy/theme/controllers/theme_controller.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';
import 'package:syriapharmacy/utill/dimensions.dart';
import 'package:syriapharmacy/utill/images.dart';
import 'package:syriapharmacy/common/basewidget/custom_button_widget.dart';
import 'package:syriapharmacy/common/basewidget/custom_textfield_widget.dart';
import 'package:syriapharmacy/features/profile/widgets/delete_account_bottom_sheet_widget.dart';
import 'package:syriapharmacy/common/basewidget/show_custom_snakbar_widget.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});
  @override
  ProfileScreenState createState() => ProfileScreenState();
}

class ProfileScreenState extends State<ProfileScreen> {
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

  File? file;
  final picker = ImagePicker();

  /// The marketing channels this customer HOLDS, as the profile answer says, and then whatever they tick here (A2-13).
  ///
  /// Null until the answer has been read once, so a save before it arrives sends nothing rather than sending "none ticked" and
  /// withdrawing a grant the customer never touched -- on this screen an unticked box is a WITHDRAWAL, which is exactly why it must not
  /// be guessed.
  Set<String>? _marketingChoice;
  final GlobalKey<ScaffoldMessengerState> _scaffoldKey =
      GlobalKey<ScaffoldMessengerState>();

  /// The channels to show ticked: what the customer has just ticked here, or -- until they touch a box -- what the profile answer says
  /// they HOLD.
  Set<String> _marketingChoiceOf(ProfileController profile) =>
      _marketingChoice ??
      profile.userInfoModel?.marketingConsentHeld ??
      const <String>{};

  /// The fields to post, or nothing at all.
  ///
  /// Nothing when the shop asks nothing, and nothing until the customer has touched a box: on this screen an unticked box is a
  /// WITHDRAWAL, so posting "none ticked" before they have decided would withdraw a grant they never touched.
  Map<String, String> _marketingAnswer() {
    final Set<String>? ticked = _marketingChoice;
    final MarketingConsentBlock? asked =
        Provider.of<SplashController>(context, listen: false)
            .configModel
            ?.marketingConsent;

    return ticked == null || asked == null
        ? const <String, String>{}
        : asked.answer(ticked);
  }

  /// Files the choice this screen just saved in the device's own append-only store, and re-applies the topics if the push answer moved.
  ///
  /// Keyed by CHANNEL rather than by the server's field name, because the device's store is keyed by channel and the two vocabularies
  /// meet here: `MarketingConsentBlock` knows which field the server named for each channel, and nothing else in the app has to.
  Future<void> _recordTheAnswerOnThisDeviceToo() async {
    final Set<String>? ticked = _marketingChoice;
    final MarketingConsentBlock? asked =
        Provider.of<SplashController>(context, listen: false)
            .configModel
            ?.marketingConsent;

    if (ticked == null || asked == null) {
      return;
    }

    // Everything that needs the context is read BEFORE the first await: the store is reached through an async call, and a widget's
    // context is not safe to use once one has run.
    final String market =
        Provider.of<StorefrontController>(context, listen: false).current.code;
    final StorefrontTopicSubscriber topics =
        di.sl<StorefrontTopicSubscriber>();

    await MarketingConsentAnswer.recordAll(
      store: MarketingConsentStore(await SharedPreferences.getInstance()),
      topics: topics,
      market: market,
      byChannel: <String, bool>{
        for (final String channel in asked.channels)
          channel: ticked.contains(channel),
      },
    );
  }

  void _choose() async {
    final pickedFile = await picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 50,
        maxHeight: 500,
        maxWidth: 500);
    setState(() {
      if (pickedFile != null) {
        file = File(pickedFile.path);
      }
    });
  }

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
        file == null &&
        _passwordController.text.isEmpty &&
        _confirmPasswordController.text.isEmpty) {
      showCustomSnackBarWidget(
          getTranslated('change_something_to_update', context), context,
          snackBarType: SnackBarType.warning);
    } else if (firstName.isEmpty) {
      showCustomSnackBar(
          getTranslated('first_name_is_required', context), context);
    } else if (lastName.isEmpty) {
      showCustomSnackBar(
          getTranslated('last_name_is_required', context), context);
    } else if (email.isEmpty) {
      showCustomSnackBar(getTranslated('email_is_required', context), context);
    } else if (phoneNumber.isEmpty) {
      showCustomSnackBar(
          getTranslated('phone_must_be_required', context), context);
    } else if ((password.isNotEmpty && password.length < 8) ||
        (confirmPassword.isNotEmpty && confirmPassword.length < 8)) {
      showCustomSnackBar(
          getTranslated('minimum_password_is_8_character', context), context);
    } else if (password != confirmPassword) {
      showCustomSnackBar(
          getTranslated('confirm_password_not_matched', context), context);
    } else {
      ProfileModel updateUserInfoModel =
          Provider.of<ProfileController>(context, listen: false).userInfoModel!;
      updateUserInfoModel.method = 'put';
      updateUserInfoModel.fName = _firstNameController.text;
      updateUserInfoModel.lName = _lastNameController.text;
      updateUserInfoModel.phone = _phoneController.text;
      String pass = _passwordController.text;

      await Provider.of<ProfileController>(context, listen: false)
          .updateUserInfo(
        updateUserInfoModel,
        pass,
        file,
        Provider.of<AuthController>(context, listen: false).getUserToken(),
        // The fields the SERVER named, and nothing at all when the shop asks nothing or the answer has not been read yet: sending
        // "none ticked" then would withdraw a grant the customer never touched.
        marketingConsent: _marketingAnswer(),
      )
          .then((response) async {
        if (response.isSuccess) {
          // The device's OWN record of the same answer, through the one writer the consent sheet uses. The device store is what decides
          // whether this device is on a market's marketing topic (`StorefrontTopicSubscriber` reads it), so a push grant given here that
          // reached only the server would be a grant the device never acted on -- the person says yes and no push arrives.
          await _recordTheAnswerOnThisDeviceToo();

          if (context.mounted) {
            Provider.of<ProfileController>(Get.context!, listen: false)
                .getUserInfo(Get.context!);
            showCustomSnackBar(
                getTranslated(
                    'profile_info_updated_successfully', Get.context!),
                Get.context!,
                isError: false);
          }

          _passwordController.clear();
          _confirmPasswordController.clear();
          setState(() {});
        } else {
          showCustomSnackBar(response.message ?? '', Get.context!,
              isError: true);
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: _scaffoldKey,
      body: Consumer<ProfileController>(
        builder: (context, profile, child) {
          _firstNameController.text = profile.userInfoModel?.fName ?? '';
          _lastNameController.text = profile.userInfoModel?.lName ?? '';
          _emailController.text = profile.userInfoModel?.email ?? '';
          _phoneController.text = profile.userInfoModel?.phone ?? '';

          return Stack(clipBehavior: Clip.none, children: [
            Container(
                width: MediaQuery.of(context).size.width,
                height: MediaQuery.of(context).size.width,
                color: Provider.of<ThemeController>(context, listen: false)
                        .darkTheme
                    ? Theme.of(context).cardColor
                    : Theme.of(context).primaryColor),
            Container(
                transform: Matrix4.translationValues(-10, 0, 0),
                child: Padding(
                    padding: const EdgeInsets.only(top: 50.0),
                    child: SizedBox(
                        width: 110,
                        child: Image.asset(Images.shadow,
                            opacity: const AlwaysStoppedAnimation(0.75))))),
            Positioned(
                right: -70,
                top: 150,
                child: Container(
                  width: 200,
                  height: 200,
                  decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(100),
                      border: Border.all(
                          color: Theme.of(context)
                              .cardColor
                              .withValues(alpha: .05),
                          width: 25)),
                )),
            Container(
                padding: const EdgeInsets.only(top: 35, left: 15),
                child: Row(children: [
                  CupertinoNavigationBarBackButton(
                    onPressed: () => Navigator.of(context).pop(),
                    color: BrandColors.onPrimary,
                  ),
                  const SizedBox(width: 10),
                  Text(getTranslated('profile', context) ?? "",
                      style: textRegular.copyWith(
                          fontSize: 20, color: BrandColors.onPrimary),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis),
                  const Spacer(),
                ])),
            Container(
              padding: const EdgeInsets.only(top: 55),
              child: Column(children: [
                Column(children: [
                  Container(
                    margin: const EdgeInsets.only(
                        top: Dimensions.marginSizeExtraLarge),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: Theme.of(context).cardColor,
                      border: Border.all(color: Colors.white, width: 3),
                      shape: BoxShape.circle,
                    ),
                    child: Stack(clipBehavior: Clip.none, children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(50),
                        child: file == null
                            ? CustomImageWidget(
                                image:
                                    "${profile.userInfoModel!.imageFullUrl?.path}",
                                height: Dimensions.profileImageSize,
                                fit: BoxFit.cover,
                                width: Dimensions.profileImageSize,
                              )
                            : Image.file(file!,
                                width: Dimensions.profileImageSize,
                                height: Dimensions.profileImageSize,
                                fit: BoxFit.fill),
                      ),
                      Positioned(
                        bottom: 0,
                        right: -10,
                        child: CircleAvatar(
                          backgroundColor: Theme.of(context).primaryColor,
                          radius: 14,
                          child: IconButton(
                            onPressed: _choose,
                            padding: const EdgeInsets.all(0),
                            icon: Icon(Icons.camera_alt_sharp,
                                color: Theme.of(context)
                                    .colorScheme
                                    .secondaryContainer,
                                size: 18),
                          ),
                        ),
                      )
                    ]),
                  ),
                  Text(
                    '${profile.userInfoModel!.fName} ${profile.userInfoModel!.lName ?? ''}',
                    style: textBold.copyWith(
                        color: Theme.of(context).colorScheme.secondaryContainer,
                        fontSize: Dimensions.fontSizeLarge),
                  ),
                ]),
                const SizedBox(height: Dimensions.paddingSizeLarge),

                Expanded(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: Dimensions.paddingSizeDefault),
                    decoration: BoxDecoration(
                      color: Theme.of(context).highlightColor,
                      borderRadius: const BorderRadius.only(
                        topLeft: Radius.circular(Dimensions.marginSizeDefault),
                        topRight: Radius.circular(Dimensions.marginSizeDefault),
                      ),
                    ),
                    child: ListView(
                      physics: const BouncingScrollPhysics(),
                      children: [
                        CustomTextFieldWidget(
                          labelText: getTranslated('first_name', context),
                          inputType: TextInputType.name,
                          focusNode: _fNameFocus,
                          nextFocus: _lNameFocus,
                          hintText: profile.userInfoModel!.fName ?? '',
                          controller: _firstNameController,
                        ),
                        const SizedBox(height: Dimensions.paddingSizeLarge),
                        CustomTextFieldWidget(
                          labelText: getTranslated('last_name', context),
                          inputType: TextInputType.name,
                          focusNode: _lNameFocus,
                          nextFocus: _emailFocus,
                          hintText: profile.userInfoModel!.lName,
                          controller: _lastNameController,
                        ),
                        const SizedBox(height: Dimensions.paddingSizeLarge),
                        CustomTextFieldWidget(
                          isEnabled: false,
                          labelText: getTranslated('email', context),
                          inputType: TextInputType.emailAddress,
                          focusNode: _emailFocus,
                          readOnly: true,
                          nextFocus: _phoneFocus,
                          hintText: profile.userInfoModel!.email ?? '',
                          controller: _emailController,
                        ),
                        const SizedBox(height: Dimensions.paddingSizeLarge),
                        CustomTextFieldWidget(
                          isEnabled: profile.userInfoModel?.phone == null,
                          labelText: getTranslated('phone', context),
                          inputType: TextInputType.phone,
                          focusNode: _phoneFocus,
                          hintText: profile.userInfoModel!.phone ?? "",
                          nextFocus: _addressFocus,
                          controller: _phoneController,
                          isAmount: true,
                        ),
                        const SizedBox(height: Dimensions.paddingSizeLarge),
                        CustomTextFieldWidget(
                          isPassword: true,
                          labelText: getTranslated('password', context),
                          hintText:
                              getTranslated('enter_7_plus_character', context),
                          controller: _passwordController,
                          focusNode: _passwordFocus,
                          nextFocus: _confirmPasswordFocus,
                          inputAction: TextInputAction.next,
                        ),
                        const SizedBox(height: Dimensions.paddingSizeLarge),
                        CustomTextFieldWidget(
                          labelText: getTranslated('confirm_password', context),
                          hintText:
                              getTranslated('enter_7_plus_character', context),
                          isPassword: true,
                          controller: _confirmPasswordController,
                          focusNode: _confirmPasswordFocus,
                          inputAction: TextInputAction.done,
                        ),
                        const SizedBox(height: Dimensions.paddingSizeLarge),
                      ],
                    ),
                  ),
                ),

                // What the shop asks about marketing, ticked from what this customer HOLDS, and NOTHING when the shop asks nothing --
                // which is every shop today, so this screen is unchanged until an operator switches the question on (A2-13).
                MarketingConsentBoxes(
                  block: Provider.of<SplashController>(context, listen: false)
                      .configModel
                      ?.marketingConsent,
                  ticked: _marketingChoiceOf(profile),
                  onChanged: (Set<String> ticked) =>
                      setState(() => _marketingChoice = ticked),
                ),

                Container(
                  margin: const EdgeInsets.symmetric(
                    horizontal: Dimensions.marginSizeLarge,
                    vertical: Dimensions.marginSizeSmall,
                  ),
                  child: !profile.isLoading
                      ? CustomButton(
                          onTap: _updateUserAccount,
                          buttonText: getTranslated('update_profile', context))
                      : Center(
                          child: CircularProgressIndicator(
                          valueColor: AlwaysStoppedAnimation<Color>(
                              Theme.of(context).primaryColor),
                        )),
                ),

                // Delete Account Button moved to the bottom
                Padding(
                  padding: const EdgeInsets.symmetric(
                      horizontal: Dimensions.marginSizeLarge, vertical: 8),
                  child: InkWell(
                    onTap: () => showModalBottomSheet(
                      backgroundColor: Colors.transparent,
                      context: context,
                      builder: (_) =>
                          DeleteAccountBottomSheet(customerId: profile.userID),
                    ),
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      decoration: BoxDecoration(
                        color: Theme.of(context)
                            .colorScheme
                            .error
                            .withOpacity(0.1),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                            color: Theme.of(context)
                                .colorScheme
                                .error
                                .withOpacity(0.3)),
                      ),
                      alignment: Alignment.center,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.delete_outline_rounded,
                              color: Theme.of(context).colorScheme.error),
                          const SizedBox(width: 8),
                          Text(
                            getTranslated('delete_account', context) ??
                                'Delete Account',
                            style: textBold.copyWith(
                              color: Theme.of(context).colorScheme.error,
                              fontSize: 16,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
              ]),
            ),
          ]);
        },
      ),
    );
  }
}
