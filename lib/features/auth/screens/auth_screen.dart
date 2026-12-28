import 'package:flutter/material.dart';
import 'package:syriapharmacy/features/auth/widgets/door.dart';
import 'package:syriapharmacy/helper/route_healper.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/features/auth/widgets/sign_up_widget.dart';

class AuthScreen extends StatefulWidget {
  final bool fromLogout;
  final String? fromPage;
  final VoidCallback? onLoginSuccess;
  final String? referCode;
  const AuthScreen(
      {super.key,
      this.fromLogout = false,
      this.fromPage,
      this.onLoginSuccess,
      this.referCode});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final ValueNotifier<SignUpWritten> _howFar =
      ValueNotifier((name: '', share: 0));

  @override
  void dispose() {
    _howFar.dispose();
    super.dispose();
  }

  void _leave() {
    if (widget.referCode != null) {
      RouterHelper.getDashboardRoute(
          action: RouteAction.pushNamedAndRemoveUntil);
    } else {
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        _leave();
      },
      child: ValueListenableBuilder(
        valueListenable: _howFar,
        builder: (context, written, form) => Door(
          title: getTranslated('sign_up', context)!,
          note: written.name.isEmpty
              ? getTranslated('what_an_account_is_for', context)
              : '${getTranslated('hello', context)} ${written.name}',
          opening: written.share,
          onBack: _leave,
          child: form!,
        ),
        child: SignUpWidget(
            fromLogout: widget.fromLogout,
            fromPage: widget.fromPage,
            onLoginSuccess: widget.onLoginSuccess,
            referCode: widget.referCode,
            howFar: _howFar),
      ),
    );
  }
}
