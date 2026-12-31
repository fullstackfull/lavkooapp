import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/common/basewidget/lavkoo_button.dart';
import 'package:syriapharmacy/common/basewidget/not_logged_in_bottom_sheet_widget.dart';
import 'package:syriapharmacy/di_container.dart';
import 'package:syriapharmacy/features/auth/controllers/auth_controller.dart';
import 'package:syriapharmacy/features/identities/domain/identity_shop.dart';
import 'package:syriapharmacy/features/identities/domain/models/identity.dart';
import 'package:syriapharmacy/helper/route_healper.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// How many follow somebody, and the button with which a customer does so or stops. Whoever is not signed in is asked for it first.
class FollowThem extends StatefulWidget {
  const FollowThem(this.page, {super.key});

  final IdentityPage page;

  @override
  State<FollowThem> createState() => _FollowThemState();
}

class _FollowThemState extends State<FollowThem> {
  late bool? _isFollowed = widget.page.isFollowed;
  late int? _followers = widget.page.identity.followers;
  ButtonStage _stage = ButtonStage.ready;

  @override
  void didUpdateWidget(FollowThem old) {
    super.didUpdateWidget(old);
    if (identical(old.page, widget.page)) return;
    _isFollowed = widget.page.isFollowed;
    _followers = widget.page.identity.followers;
  }

  Future<void> _turn() async {
    final identity = widget.page.identity;
    if (!context.read<AuthController>().isLoggedIn()) {
      await showModalBottomSheet<void>(
        context: context,
        backgroundColor: Colors.transparent,
        isScrollControlled: true,
        builder: (_) => NotLoggedInBottomSheetWidget(
          onLoginSuccess: () => RouterHelper.getIdentityRoute(
              action: RouteAction.pushReplacement,
              slug: identity.slug,
              name: identity.name),
        ),
      );
      return;
    }
    setState(() => _stage = ButtonStage.working);
    final answer = await sl<IdentityShop>()
        .follow(identity.slug, follows: !(_isFollowed ?? false));
    if (!mounted) return;
    setState(() {
      _stage = answer == null ? ButtonStage.failed : ButtonStage.ready;
      if (answer != null) {
        _isFollowed = answer.follows;
        _followers = answer.followers;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final isFollowed = _isFollowed;
    final followers = _followers ?? 0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (followers > 0)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Text('${getTranslated('followers', context)}: $followers',
                textAlign: TextAlign.center,
                style: textRegular.copyWith(
                    fontSize: 15, color: look.palette.mutedText)),
          ),
        if (isFollowed != null)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: LavkooButton(
              look: look,
              stage: _stage,
              isQuiet: isFollowed,
              icon: Icon(isFollowed ? Icons.check_rounded : Icons.add_rounded,
                  size: 20),
              label: getTranslated(
                  isFollowed ? 'you_follow_them' : 'follow_them', context)!,
              stageLabel: _stage == ButtonStage.failed
                  ? getTranslated('RETRY', context)
                  : null,
              onTap: _stage == ButtonStage.working ? null : _turn,
            ),
          ),
      ],
    );
  }
}
