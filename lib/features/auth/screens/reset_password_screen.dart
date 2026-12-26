import 'package:flutter/material.dart';
import 'package:syriapharmacy/features/auth/widgets/door.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/features/auth/controllers/auth_controller.dart';
import 'package:syriapharmacy/common/basewidget/custom_button_widget.dart';
import 'package:syriapharmacy/common/basewidget/custom_textfield_widget.dart';
import 'package:syriapharmacy/common/basewidget/show_custom_snakbar_widget.dart';
import 'package:provider/provider.dart';

class ResetPasswordScreen extends StatefulWidget {
  final String mobileNumber;
  final String otp;
  const ResetPasswordScreen(
      {super.key, required this.mobileNumber, required this.otp});

  @override
  ResetPasswordScreenState createState() => ResetPasswordScreenState();
}

class ResetPasswordScreenState extends State<ResetPasswordScreen> {
  TextEditingController? _passwordController;
  TextEditingController? _confirmPasswordController;
  final FocusNode _newPasswordNode = FocusNode();
  final FocusNode _confirmPasswordNode = FocusNode();
  GlobalKey<FormState>? _formKeyReset;

  @override
  void initState() {
    _passwordController = TextEditingController();
    _confirmPasswordController = TextEditingController();
    super.initState();
  }

  void resetPassword() async {
    String password = _passwordController!.text.trim();
    String confirmPassword = _confirmPasswordController!.text.trim();

    if (password.isEmpty) {
      showCustomSnackBarWidget(
          getTranslated('password_must_be_required', context), context,
          snackBarType: SnackBarType.warning);
    } else if (confirmPassword.isEmpty) {
      showCustomSnackBarWidget(
          getTranslated('confirm_password_must_be_required', context), context,
          snackBarType: SnackBarType.warning);
    } else if (password != confirmPassword) {
      showCustomSnackBarWidget(
          getTranslated('password_did_not_match', context), context,
          snackBarType: SnackBarType.warning);
    } else {
      Provider.of<AuthController>(context, listen: false).resetPassword(
          widget.mobileNumber, widget.otp, password, confirmPassword);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Door(
      title: getTranslated('password_reset', context)!,
      onBack:
          Navigator.canPop(context) ? () => Navigator.maybePop(context) : null,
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
              showLabelText: false),
          const SizedBox(height: 16),
          CustomTextFieldWidget(
              isPassword: true,
              labelText: getTranslated('confirm_password', context),
              inputAction: TextInputAction.done,
              focusNode: _confirmPasswordNode,
              controller: _confirmPasswordController,
              showLabelText: false),
          const SizedBox(height: 24),
          CustomButton(
              isLoading: Provider.of<AuthController>(context).isLoading,
              onTap: Provider.of<AuthController>(context).isLoading
                  ? null
                  : resetPassword,
              buttonText: getTranslated('reset_password', context)),
        ]),
      ),
    );
  }
}
