import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/common/basewidget/custom_button_widget.dart';
import 'package:syriapharmacy/common/basewidget/custom_textfield_widget.dart';
import 'package:syriapharmacy/common/page/lavkoo_fills.dart';
import 'package:syriapharmacy/features/auth/controllers/auth_controller.dart';
import 'package:syriapharmacy/features/auth/widgets/door.dart';
import 'package:syriapharmacy/helper/velidate_check.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_scene.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

class ResetPasswordScreen extends StatefulWidget {
  final String mobileNumber;
  final String otp;
  const ResetPasswordScreen(
      {super.key, required this.mobileNumber, required this.otp});

  @override
  ResetPasswordScreenState createState() => ResetPasswordScreenState();
}

class ResetPasswordScreenState extends State<ResetPasswordScreen> {
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _confirmPasswordController =
      TextEditingController();
  final FocusNode _newPasswordNode = FocusNode();
  final FocusNode _confirmPasswordNode = FocusNode();
  final GlobalKey<FormState> _formKeyReset = GlobalKey<FormState>();

  @override
  void dispose() {
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    _newPasswordNode.dispose();
    _confirmPasswordNode.dispose();
    super.dispose();
  }

  void resetPassword() {
    if (!(_formKeyReset.currentState?.validate() ?? false)) return;
    Provider.of<AuthController>(context, listen: false).resetPassword(
        widget.mobileNumber,
        widget.otp,
        _passwordController.text.trim(),
        _confirmPasswordController.text.trim());
  }

  String? _faultOfFirst(String? written) => ValidateCheck.validateEmptyText(
      written, 'password_must_be_required');

  String? _faultOfSecond(String? written) {
    final again = (written ?? '').trim();
    if (again.isEmpty) {
      return getTranslated('confirm_password_must_be_required', context);
    }
    return again == _passwordController.text.trim()
        ? null
        : getTranslated('password_did_not_match', context);
  }

  @override
  Widget build(BuildContext context) {
    final isWorking = Provider.of<AuthController>(context).isLoading;

    return ListenableBuilder(
      listenable:
          Listenable.merge([_passwordController, _confirmPasswordController]),
      builder: (context, form) {
        final first = _passwordController.text.trim();
        final isLong = first.length >= 8;
        final isSame =
            first.isNotEmpty && first == _confirmPasswordController.text.trim();

        return Door(
          title: getTranslated('password_reset', context)!,
          object: LavkooScene.lock,
          opening: ((isLong ? 1 : 0) + (isSame ? 1 : 0)) / 2,
          onBack: Navigator.canPop(context)
              ? () => Navigator.maybePop(context)
              : null,
          child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                form!,
                const SizedBox(height: 14),
                _Met(getTranslated('password_hint', context)!, isMet: isLong),
                _Met(getTranslated('both_are_the_same', context)!,
                    isMet: isSame),
                const SizedBox(height: 18),
                CustomButton(
                    isLoading: isWorking,
                    onTap: isWorking ? null : resetPassword,
                    buttonText: getTranslated('reset_password', context)),
              ]),
        );
      },
      child: Form(
        key: _formKeyReset,
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          CustomTextFieldWidget(
              labelText: getTranslated('new_password', context),
              focusNode: _newPasswordNode,
              nextFocus: _confirmPasswordNode,
              isPassword: true,
              controller: _passwordController,
              validator: _faultOfFirst),
          const SizedBox(height: 12),
          CustomTextFieldWidget(
              isPassword: true,
              labelText: getTranslated('confirm_password', context),
              inputAction: TextInputAction.done,
              focusNode: _confirmPasswordNode,
              controller: _confirmPasswordController,
              validator: _faultOfSecond),
        ]),
      ),
    );
  }
}

/// What a good password has, lit once it has it.
class _Met extends StatelessWidget {
  const _Met(this.words, {required this.isMet});

  final String words;
  final bool isMet;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);

    return Semantics(
      checked: isMet,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 5, horizontal: 4),
        child: Row(children: [
          LavkooFilled(isMet ? LavkooFill.done : LavkooFill.dots,
              size: const Size.square(20)),
          const SizedBox(width: 10),
          Expanded(
            child: Text(words,
                style: textMedium.copyWith(
                    fontSize: 15,
                    color:
                        isMet ? look.palette.text : look.palette.mutedText)),
          ),
        ]),
      ),
    );
  }
}
